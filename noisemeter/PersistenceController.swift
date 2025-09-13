import CoreData
import Foundation

struct PersistenceController {
    static let shared = PersistenceController()
    
    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // Create sample data for previews
        let sampleRecord = NoiseRecord(context: viewContext)
        sampleRecord.timestamp = Date()
        sampleRecord.dbLevel = 85.5
        sampleRecord.latitude = 12.9716
        sampleRecord.longitude = 77.5946
        sampleRecord.sourceType = "Loudspeaker"
        sampleRecord.durationSeconds = 300
        sampleRecord.hearingDamage = 5.2
        sampleRecord.cardiovascularRisk = 15.8
        sampleRecord.lifeYearsLost = 0.8
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            print("Core Data preview error \(nsError), \(nsError.userInfo)")
            // Return empty container for preview failures
        }
        return result
    }()
    
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "NoiseDataModel")
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                print("Core Data load error \(error), \(error.userInfo)")
                // Handle error gracefully rather than crashing
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    func save() {
        let context = container.viewContext
        
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                print("Core Data save error \(nsError), \(nsError.userInfo)")
                // Handle error gracefully rather than crashing app
            }
        }
    }
}

// MARK: - Core Data Extensions
extension PersistenceController {
    
    func createNoiseRecord(
        dbLevel: Float,
        latitude: Double?,
        longitude: Double?,
        sourceType: String?,
        durationSeconds: Int,
        healthImpact: HealthImpact
    ) -> NoiseRecord {
        let context = container.viewContext
        let record = NoiseRecord(context: context)
        
        record.id = UUID()
        record.timestamp = Date()
        record.dbLevel = dbLevel
        record.latitude = latitude ?? 0
        record.longitude = longitude ?? 0
        record.sourceType = sourceType
        record.durationSeconds = Int32(durationSeconds)
        record.hearingDamage = healthImpact.hearingLossPercent
        record.cardiovascularRisk = healthImpact.cardiovascularRiskIncrease
        record.lifeYearsLost = healthImpact.lifeYearsLost
        record.cognitiveImpact = healthImpact.cognitiveImpact ?? 0
        record.stressLevel = healthImpact.stressLevel.rawValue
        
        save()
        return record
    }
    
    func fetchRecentRecords(limit: Int = 50) -> [NoiseRecord] {
        let context = container.viewContext
        let request: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \NoiseRecord.timestamp, ascending: false)]
        request.fetchLimit = limit
        
        do {
            return try context.fetch(request)
        } catch {
            print("Error fetching recent records: \(error)")
            return []
        }
    }
    
    func fetchRecords(for date: Date) -> [NoiseRecord] {
        let context = container.viewContext
        let request: NSFetchRequest<NoiseRecord> = NoiseRecord.fetchRequest()
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            return []
        }
        
        request.predicate = NSPredicate(format: "timestamp >= %@ AND timestamp < %@", startOfDay as NSDate, endOfDay as NSDate)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \NoiseRecord.timestamp, ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Error fetching records for date: \(error)")
            return []
        }
    }
    
    func calculateDailyExposure(for date: Date) -> DailyExposure {
        let records = fetchRecords(for: date)
        
        var totalMinutesAbove70: Int = 0
        var totalMinutesAbove85: Int = 0
        var peakDecibels: Float = 0
        var totalDecibels: Float = 0
        var totalDuration: Int = 0
        var cumulativeDamage: Float = 0
        
        for record in records {
            let duration = Int(record.durationSeconds) / 60 // Convert to minutes
            totalDuration += duration
            
            if record.dbLevel >= 70 {
                totalMinutesAbove70 += duration
            }
            if record.dbLevel >= 85 {
                totalMinutesAbove85 += duration
            }
            
            peakDecibels = max(peakDecibels, record.dbLevel)
            totalDecibels += record.dbLevel * Float(duration)
            cumulativeDamage += record.hearingDamage
        }
        
        let averageDecibels = totalDuration > 0 ? totalDecibels / Float(totalDuration) : 0
        let healthScore = calculateHealthScore(
            minutesAbove70: totalMinutesAbove70,
            minutesAbove85: totalMinutesAbove85,
            peakDb: peakDecibels,
            cumulativeDamage: cumulativeDamage
        )
        
        return DailyExposure(
            totalMinutesAbove70: totalMinutesAbove70,
            totalMinutesAbove85: totalMinutesAbove85,
            peakDecibels: peakDecibels,
            averageDecibels: averageDecibels,
            cumulativeHearingDamage: cumulativeDamage,
            healthScore: healthScore
        )
    }
    
    private func calculateHealthScore(minutesAbove70: Int, minutesAbove85: Int, peakDb: Float, cumulativeDamage: Float) -> Int {
        var score = 100
        
        // Penalize time above safe levels
        score -= min(50, minutesAbove70 / 10) // -5 points per hour above 70dB
        score -= min(30, minutesAbove85 * 2) // -2 points per minute above 85dB
        
        // Penalize peak exposure
        if peakDb > 100 {
            score -= 20
        } else if peakDb > 85 {
            score -= 10
        }
        
        // Penalize cumulative damage
        score -= min(20, Int(cumulativeDamage))
        
        return max(0, score)
    }
}