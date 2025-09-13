import Foundation
import CoreData
import Combine
import Network

class MetadataSyncManager: ObservableObject {
    static let shared = MetadataSyncManager()
    
    @Published var syncStatus: SyncStatus = .idle
    @Published var pendingSyncCount: Int = 0
    @Published var lastSyncDate: Date?
    @Published var isOnline: Bool = false
    
    private let persistenceController: PersistenceController
    private let networkMonitor = NWPathMonitor()
    private let syncQueue = DispatchQueue(label: "metadata-sync", qos: .utility)
    private var cancellables = Set<AnyCancellable>()
    
    // Sync configuration
    private let BATCH_SIZE = 50
    private let MAX_RETRY_ATTEMPTS = 3
    private let SYNC_INTERVAL: TimeInterval = 300 // 5 minutes
    private let SERVER_ENDPOINT = "https://api.noisemeter.health/v1/metadata"
    
    enum SyncStatus: Equatable {
        case idle
        case syncing
        case success(count: Int)
        case error(String)
        case offline
    }
    
    init(persistenceController: PersistenceController = PersistenceController.shared) {
        self.persistenceController = persistenceController
        
        // Load last sync date
        self.lastSyncDate = UserDefaults.standard.object(forKey: "LastSyncDate") as? Date
        
        // Start network monitoring
        startNetworkMonitoring()
        
        // Set up automatic sync timer
        setupAutomaticSync()
        
        // Update pending count on init
        updatePendingSyncCount()
    }
    
    // MARK: - Network Monitoring
    
    private func startNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isOnline = path.status == .satisfied
                
                if path.status == .satisfied {
                    // Network available - trigger sync if we have pending data
                    self?.syncIfNeeded()
                } else {
                    self?.syncStatus = .offline
                }
            }
        }
        
        let queue = DispatchQueue(label: "NetworkMonitor")
        networkMonitor.start(queue: queue)
    }
    
    // MARK: - Automatic Sync
    
    private func setupAutomaticSync() {
        Timer.publish(every: SYNC_INTERVAL, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.syncIfNeeded()
            }
            .store(in: &cancellables)
    }
    
    private func syncIfNeeded() {
        guard isOnline,
              syncStatus != .syncing,
              pendingSyncCount > 0 else {
            return
        }
        
        // Auto-sync if we have data and it's been more than sync interval since last sync
        if let lastSync = lastSyncDate {
            let timeSinceLastSync = Date().timeIntervalSince(lastSync)
            if timeSinceLastSync > SYNC_INTERVAL {
                syncPendingMetadata()
            }
        } else {
            // Never synced before
            syncPendingMetadata()
        }
    }
    
    // MARK: - Metadata Collection
    
    func saveMetadata(
        dbLevel: Float,
        duration: TimeInterval,
        location: LocationMetadata?,
        healthImpact: HealthImpact,
        sourceType: String?,
        deviceInfo: DeviceInfo
    ) {
        let context = persistenceController.container.viewContext
        
        // Create local record
        let record = NoiseRecord(context: context)
        record.id = UUID()
        record.timestamp = Date()
        record.dbLevel = dbLevel
        record.durationSeconds = Int32(duration)
        
        // Location data (with privacy protection)
        if let loc = location {
            record.latitude = loc.latitude
            record.longitude = loc.longitude
            record.locationAccuracy = Float(loc.accuracy)
            record.locationName = loc.areaName
            record.sensitiveAreaType = loc.sensitiveAreaType?.rawValue
        }
        
        // Health impact data
        record.hearingDamage = healthImpact.hearingLossPercent
        record.cardiovascularRisk = healthImpact.cardiovascularRiskIncrease
        record.lifeYearsLost = healthImpact.lifeYearsLost
        record.cognitiveImpact = healthImpact.cognitiveImpact ?? 0
        record.stressLevel = healthImpact.stressLevel.rawValue
        
        // Context data
        record.sourceType = sourceType
        record.deviceModel = deviceInfo.modelCategory // Not exact model for privacy
        record.calibrationAccuracy = deviceInfo.accuracy
        
        // Sync metadata
        record.isSynced = false
        record.syncAttempts = 0
        record.dataVersion = "1.0"
        
        // User consent tracking
        record.userConsentGranted = getUserSyncConsent()
        
        do {
            try context.save()
            print("📊 Metadata saved locally - ready for sync")
            
            DispatchQueue.main.async { [weak self] in
                self?.updatePendingSyncCount()
                self?.syncIfNeeded()
            }
        } catch {
            print("❌ Failed to save metadata: \(error)")
        }
    }
    
    // MARK: - Sync Operations
    
    func syncPendingMetadata() {
        guard isOnline else {
            syncStatus = .offline
            return
        }
        
        guard syncStatus != .syncing else {
            print("⏳ Sync already in progress")
            return
        }
        
        syncStatus = .syncing
        
        syncQueue.async { [weak self] in
            self?.performSync()
        }
    }
    
    private func performSync() {
        let context = persistenceController.container.newBackgroundContext()
        
        // Fetch unsynced records
        let fetchRequest: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "isSynced == FALSE AND userConsentGranted == TRUE AND syncAttempts < %d", MAX_RETRY_ATTEMPTS)
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \NoiseRecord.timestamp, ascending: true)]
        fetchRequest.fetchLimit = BATCH_SIZE
        
        do {
            let unsyncedRecords = try context.fetch(fetchRequest)
            
            if unsyncedRecords.isEmpty {
                DispatchQueue.main.async { [weak self] in
                    self?.syncStatus = .success(count: 0)
                    self?.updatePendingSyncCount()
                }
                return
            }
            
            // Convert to anonymous metadata
            let metadataPayload = createAnonymousPayload(from: unsyncedRecords)
            
            // Send to server
            sendMetadataToServer(metadataPayload) { [weak self] success, error in
                if success {
                    // Mark records as synced
                    self?.markRecordsAsSynced(unsyncedRecords, in: context)
                    
                    DispatchQueue.main.async {
                        self?.syncStatus = .success(count: unsyncedRecords.count)
                        self?.lastSyncDate = Date()
                        UserDefaults.standard.set(Date(), forKey: "LastSyncDate")
                        self?.updatePendingSyncCount()
                    }
                } else {
                    // Increment retry attempts
                    self?.incrementSyncAttempts(for: unsyncedRecords, in: context)
                    
                    DispatchQueue.main.async {
                        self?.syncStatus = .error(error ?? "Unknown sync error")
                        self?.updatePendingSyncCount()
                    }
                }
            }
            
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.syncStatus = .error("Database error: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Anonymous Payload Creation
    
    private func createAnonymousPayload(from records: [NoiseRecord]) -> AnonymousMetadataBatch {
        let dataPoints = records.compactMap { record -> AnonymousDataPoint? in
            guard let timestamp = record.timestamp else { return nil }
            
            return AnonymousDataPoint(
                timestamp: timestamp,
                location: AnonymousLocation(
                    lat: addDifferentialPrivacyNoise(to: record.latitude),
                    lng: addDifferentialPrivacyNoise(to: record.longitude),
                    accuracy: max(100, record.locationAccuracy), // Minimum 100m accuracy
                    areaType: categorizeArea(from: record.locationName),
                    city: extractCity(from: record.locationName),
                    sensitiveAreaType: record.sensitiveAreaType
                ),
                noise: NoiseMetadata(
                    dbLevel: record.dbLevel,
                    duration: TimeInterval(record.durationSeconds),
                    sourceType: record.sourceType ?? "Unknown",
                    calibrationAccuracy: record.calibrationAccuracy
                ),
                healthImpact: AnonymousHealthImpact(
                    hearingDamage: record.hearingDamage,
                    cardiovascularRisk: record.cardiovascularRisk,
                    lifeYearsLost: record.lifeYearsLost,
                    stressLevel: record.stressLevel ?? "Unknown"
                ),
                deviceContext: AnonymousDeviceContext(
                    modelCategory: categorizeDevice(record.deviceModel),
                    osVersion: "iOS", // General category only
                    appVersion: getAppVersion()
                ),
                privacy: PrivacyMetadata(
                    dataVersion: record.dataVersion ?? "1.0",
                    differentialPrivacyApplied: true,
                    retentionDays: 30,
                    userId: nil // Never transmitted
                )
            )
        }
        
        return AnonymousMetadataBatch(
            batchId: UUID(),
            timestamp: Date(),
            dataPoints: dataPoints,
            batchSize: dataPoints.count,
            privacyLevel: "high"
        )
    }
    
    // MARK: - Privacy Protection Functions
    
    private func addDifferentialPrivacyNoise(to coordinate: Double) -> Double {
        // Add Laplacian noise for differential privacy
        let epsilon = 0.1 // Privacy budget
        let scale = 1.0 / epsilon
        let noise = laplacianNoise(scale: scale)
        return coordinate + noise
    }
    
    private func laplacianNoise(scale: Double) -> Double {
        let u = Double.random(in: -0.5...0.5)
        return -scale * (u > 0 ? 1 : -1) * log(1 - 2 * abs(u))
    }
    
    private func categorizeArea(from locationName: String?) -> String {
        guard let name = locationName?.lowercased() else { return "unknown" }
        
        if name.contains("residential") { return "residential" }
        if name.contains("commercial") || name.contains("market") { return "commercial" }
        if name.contains("industrial") { return "industrial" }
        if name.contains("school") || name.contains("college") { return "educational" }
        if name.contains("hospital") || name.contains("clinic") { return "medical" }
        if name.contains("temple") || name.contains("mosque") || name.contains("church") { return "religious" }
        
        return "mixed"
    }
    
    private func extractCity(from locationName: String?) -> String {
        // Extract city from location name (simplified)
        guard let name = locationName else { return "unknown" }
        
        let indianCities = ["delhi", "mumbai", "bangalore", "chennai", "kolkata", "hyderabad", "pune", "ahmedabad", "jaipur", "lucknow"]
        
        for city in indianCities {
            if name.lowercased().contains(city) {
                return city
            }
        }
        
        return "other"
    }
    
    private func categorizeDevice(_ deviceModel: String?) -> String {
        guard let model = deviceModel else { return "unknown_ios" }
        
        if model.contains("iPhone15") { return "iphone_15_series" }
        if model.contains("iPhone14") { return "iphone_14_series" }
        if model.contains("iPhone13") { return "iphone_13_series" }
        if model.contains("iPhone12") { return "iphone_12_series" }
        if model.contains("iPhone11") { return "iphone_11_series" }
        
        return "iphone_older"
    }
    
    // MARK: - Server Communication
    
    private func sendMetadataToServer(_ payload: AnonymousMetadataBatch, completion: @escaping (Bool, String?) -> Void) {
        guard let url = URL(string: SERVER_ENDPOINT) else {
            completion(false, "Invalid server URL")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("NoiseMeter-iOS/1.0", forHTTPHeaderField: "User-Agent")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "X-Request-ID")
        
        do {
            let jsonData = try JSONEncoder().encode(payload)
            request.httpBody = jsonData
            
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completion(false, "Network error: \(error.localizedDescription)")
                    return
                }
                
                if let httpResponse = response as? HTTPURLResponse {
                    switch httpResponse.statusCode {
                    case 200...299:
                        print("✅ Metadata sync successful")
                        completion(true, nil)
                    case 400...499:
                        completion(false, "Client error: \(httpResponse.statusCode)")
                    case 500...599:
                        completion(false, "Server error: \(httpResponse.statusCode)")
                    default:
                        completion(false, "Unexpected response: \(httpResponse.statusCode)")
                    }
                } else {
                    completion(false, "Invalid response")
                }
                
            }.resume()
            
        } catch {
            completion(false, "JSON encoding error: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Database Operations
    
    private func markRecordsAsSynced(_ records: [NoiseRecord], in context: NSManagedObjectContext) {
        for record in records {
            record.isSynced = true
            record.syncDate = Date()
        }
        
        do {
            try context.save()
            print("📤 \(records.count) records marked as synced")
        } catch {
            print("❌ Failed to mark records as synced: \(error)")
        }
    }
    
    private func incrementSyncAttempts(for records: [NoiseRecord], in context: NSManagedObjectContext) {
        for record in records {
            record.syncAttempts += 1
        }
        
        do {
            try context.save()
            print("🔄 Incremented sync attempts for \(records.count) records")
        } catch {
            print("❌ Failed to increment sync attempts: \(error)")
        }
    }
    
    private func updatePendingSyncCount() {
        let context = persistenceController.container.viewContext
        let fetchRequest: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "isSynced == FALSE AND userConsentGranted == TRUE AND syncAttempts < %d", MAX_RETRY_ATTEMPTS)
        
        do {
            let count = try context.count(for: fetchRequest)
            DispatchQueue.main.async { [weak self] in
                self?.pendingSyncCount = count
            }
        } catch {
            print("❌ Failed to count pending records: \(error)")
        }
    }
    
    // MARK: - User Consent Management
    
    private func getUserSyncConsent() -> Bool {
        return UserDefaults.standard.bool(forKey: "MetadataSyncConsent")
    }
    
    func setUserSyncConsent(_ granted: Bool) {
        UserDefaults.standard.set(granted, forKey: "MetadataSyncConsent")
        
        // If consent withdrawn, mark all unsynced records as consent revoked
        if !granted {
            revokeConsentForUnsyncedRecords()
        }
    }
    
    private func revokeConsentForUnsyncedRecords() {
        let context = persistenceController.container.viewContext
        let fetchRequest: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "isSynced == FALSE")
        
        do {
            let unsyncedRecords = try context.fetch(fetchRequest)
            for record in unsyncedRecords {
                record.userConsentGranted = false
            }
            try context.save()
            
            updatePendingSyncCount()
            print("🔒 Consent revoked for \(unsyncedRecords.count) unsynced records")
        } catch {
            print("❌ Failed to revoke consent: \(error)")
        }
    }
    
    // MARK: - Utility Functions
    
    private func getAppVersion() -> String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    
    func getSyncStats() -> SyncStats {
        let context = persistenceController.container.viewContext
        
        let totalRequest: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        let syncedRequest: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        syncedRequest.predicate = NSPredicate(format: "isSynced == TRUE")
        
        do {
            let totalCount = try context.count(for: totalRequest)
            let syncedCount = try context.count(for: syncedRequest)
            
            return SyncStats(
                totalRecords: totalCount,
                syncedRecords: syncedCount,
                pendingSync: pendingSyncCount,
                lastSyncDate: lastSyncDate,
                syncSuccessRate: totalCount > 0 ? Float(syncedCount) / Float(totalCount) : 0
            )
        } catch {
            print("❌ Failed to get sync stats: \(error)")
            return SyncStats(totalRecords: 0, syncedRecords: 0, pendingSync: 0, lastSyncDate: nil, syncSuccessRate: 0)
        }
    }
    
    func forceSyncNow() {
        guard isOnline else {
            syncStatus = .offline
            return
        }
        
        syncPendingMetadata()
    }
    
    func clearSyncedData(olderThan days: Int = 30) {
        let context = persistenceController.container.viewContext
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        
        let fetchRequest: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "isSynced == TRUE AND syncDate < %@", cutoffDate as NSDate)
        
        do {
            let oldRecords = try context.fetch(fetchRequest)
            for record in oldRecords {
                context.delete(record)
            }
            try context.save()
            
            print("🧹 Cleaned up \(oldRecords.count) old synced records")
            updatePendingSyncCount()
        } catch {
            print("❌ Failed to clean up old records: \(error)")
        }
    }
}

// MARK: - Supporting Types

struct LocationMetadata: Codable {
    let latitude: Double
    let longitude: Double
    let accuracy: Double
    let areaName: String?
    let sensitiveAreaType: SensitiveAreaType?
}

struct DeviceInfo: Codable {
    let modelCategory: String
    let accuracy: Float
    let osVersion: String
}

struct SyncStats {
    let totalRecords: Int
    let syncedRecords: Int
    let pendingSync: Int
    let lastSyncDate: Date?
    let syncSuccessRate: Float
}

// Anonymous data structures for server transmission
struct AnonymousMetadataBatch: Codable {
    let batchId: UUID
    let timestamp: Date
    let dataPoints: [AnonymousDataPoint]
    let batchSize: Int
    let privacyLevel: String
}

struct AnonymousDataPoint: Codable {
    let timestamp: Date
    let location: AnonymousLocation
    let noise: NoiseMetadata
    let healthImpact: AnonymousHealthImpact
    let deviceContext: AnonymousDeviceContext
    let privacy: PrivacyMetadata
}

struct AnonymousLocation: Codable {
    let lat: Double
    let lng: Double
    let accuracy: Float
    let areaType: String
    let city: String
    let sensitiveAreaType: String?
}

struct NoiseMetadata: Codable {
    let dbLevel: Float
    let duration: TimeInterval
    let sourceType: String
    let calibrationAccuracy: Float
}

struct AnonymousHealthImpact: Codable {
    let hearingDamage: Float
    let cardiovascularRisk: Float
    let lifeYearsLost: Float
    let stressLevel: String
}

struct AnonymousDeviceContext: Codable {
    let modelCategory: String
    let osVersion: String
    let appVersion: String
}

struct PrivacyMetadata: Codable {
    let dataVersion: String
    let differentialPrivacyApplied: Bool
    let retentionDays: Int
    let userId: String? // Always nil
}