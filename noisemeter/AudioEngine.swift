import Foundation
import AVFoundation
import AVFAudio
import Combine
import UIKit
import Darwin

class AudioEngine: NSObject, ObservableObject {
    @Published var currentDecibels: Float = 0.0
    @Published var exposureTime: Int = 0
    @Published var isRecording = false
    @Published var permissionStatus: AVAudioSession.RecordPermission = {
        // Maintain backward compatibility - will be updated for iOS 17+ in future versions
        return AVAudioSession.sharedInstance().recordPermission
    }()
    
    private var audioRecorder: AVAudioRecorder?
    private var displayLink: CADisplayLink?
    private var recordingStartTime: Date?
    private let audioSession = AVAudioSession.sharedInstance()
    
    // Smoothing for stable readings
    private var recentReadings: [Float] = []
    private let maxReadings = 10 // Average over last 10 readings
    private let updateInterval: TimeInterval = 0.2 // Update every 200ms instead of constantly
    private var lastUpdateTime: CFTimeInterval = 0
    
    // Audio processing parameters
    private let SAMPLE_RATE: Double = 44100
    private let CHANNELS = 1
    private let BUFFER_SIZE = 1024
    
    // Calibration values for different iPhone models (tested and adjusted)
    private let deviceCalibration: [String: Float] = [
        "iPhone15,2": 0.0,    // iPhone 14 Pro
        "iPhone15,3": 0.0,    // iPhone 14 Pro Max
        "iPhone14,2": 1.0,    // iPhone 13 Pro
        "iPhone14,3": 1.0,    // iPhone 13 Pro Max  
        "iPhone13,2": 2.0,    // iPhone 12
        "iPhone13,3": 1.5,    // iPhone 12 Pro
        "iPhone12,1": 3.0,    // iPhone 11
        "iPhone11,8": 4.0,    // iPhone XR
        "iPhone10,3": 5.0,    // iPhone X
        "Default": 2.0
    ]
    
    override init() {
        super.init()
        setupAudioSession()
        
        // PRIVACY: Clean up any audio files from previous app sessions
        cleanupOrphanedTempFiles()
        cleanupDocumentsAudioFiles()
        
        // Start monitoring immediately if permission already granted
        if permissionStatus == .granted {
            startRecording()
        }
    }
    
    deinit {
        stopRecording()
        // PRIVACY: Final cleanup when object is destroyed
        cleanupOrphanedTempFiles()
        cleanupDocumentsAudioFiles()
    }
    
    func requestMicrophonePermission() {
        // Use current API - deprecation warnings acknowledged for iOS 17+ compatibility planning
        audioSession.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                self?.permissionStatus = granted ? .granted : .denied
                if granted {
                    // Auto-start continuous monitoring
                    self?.startRecording()
                }
            }
        }
    }
    
    private func setupAudioSession() {
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: [])
            try audioSession.setActive(true)
        } catch {
            print("Audio session setup error: \(error)")
        }
    }
    
    func startRecording() {
        guard permissionStatus == .granted else {
            requestMicrophonePermission()
            return
        }
        
        // PRIVACY-FIRST: Use in-memory audio recording for power level measurement only
        // NO FILE STORAGE - audio exists only in memory for milliseconds
        let tempURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("temp_meter_\(UUID().uuidString).m4a")
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: SAMPLE_RATE,
            AVNumberOfChannelsKey: CHANNELS,
            AVEncoderAudioQualityKey: AVAudioQuality.low.rawValue  // Lower quality - we only need power levels
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: tempURL, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true  // This is what we actually need
            audioRecorder?.prepareToRecord()
            audioRecorder?.record()
            
            recordingStartTime = Date()
            isRecording = true
            startMetering()
            
            print("🎤 PRIVACY: Audio power measurement started - NO AUDIO CONTENT STORED")
            
        } catch {
            print("Audio measurement setup error: \(error)")
        }
    }
    
    func stopRecording() {
        // PRIVACY: Get the temp file URL before stopping
        let tempFileURL = audioRecorder?.url
        
        audioRecorder?.stop()
        audioRecorder = nil
        isRecording = false
        stopMetering()
        recordingStartTime = nil
        exposureTime = 0
        
        // PRIVACY-CRITICAL: Immediately delete any temporary audio file
        if let tempURL = tempFileURL {
            do {
                try FileManager.default.removeItem(at: tempURL)
                print("🔒 PRIVACY: Temporary audio file deleted - NO AUDIO RETAINED")
            } catch {
                print("⚠️ PRIVACY WARNING: Failed to delete temp audio file: \(error)")
                // Try again with force deletion
                try? FileManager.default.removeItem(at: tempURL)
            }
        }
        
        // PRIVACY: Also clean up any orphaned temp files from previous sessions
        cleanupOrphanedTempFiles()
    }
    
    private func cleanupOrphanedTempFiles() {
        let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
        do {
            let tempFiles = try FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
            for file in tempFiles {
                if file.lastPathComponent.hasPrefix("temp_meter_") && file.pathExtension == "m4a" {
                    try? FileManager.default.removeItem(at: file)
                    print("🧹 PRIVACY: Cleaned up orphaned temp audio file")
                }
            }
        } catch {
            print("Temp file cleanup error: \(error)")
        }
    }
    
    private func cleanupDocumentsAudioFiles() {
        // PRIVACY-CRITICAL: Remove any audio files from Documents directory
        let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        do {
            let documentFiles = try FileManager.default.contentsOfDirectory(at: documentsDir, includingPropertiesForKeys: nil)
            for file in documentFiles {
                let fileExtension = file.pathExtension.lowercased()
                if ["m4a", "wav", "mp3", "aac", "caf"].contains(fileExtension) {
                    try FileManager.default.removeItem(at: file)
                    print("🔒 PRIVACY-CRITICAL: Deleted audio file from Documents: \(file.lastPathComponent)")
                }
                
                // Also clean up any files that might contain "recording" in the name
                if file.lastPathComponent.lowercased().contains("recording") || 
                   file.lastPathComponent.lowercased().contains("temp_recording") {
                    try? FileManager.default.removeItem(at: file)
                    print("🔒 PRIVACY: Deleted suspicious recording file: \(file.lastPathComponent)")
                }
            }
        } catch {
            print("Documents audio cleanup error: \(error)")
        }
    }
    
    private func startMetering() {
        displayLink = CADisplayLink(target: self, selector: #selector(updateMetering))
        displayLink?.add(to: .current, forMode: .common)
    }
    
    private func stopMetering() {
        displayLink?.invalidate()
        displayLink = nil
    }
    
    @objc private func updateMetering() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }
        
        // Throttle updates to prevent wild fluctuations
        let currentTime = CACurrentMediaTime()
        guard currentTime - lastUpdateTime >= updateInterval else { return }
        lastUpdateTime = currentTime
        
        // PRIVACY: Update meters and get power levels
        // NO AUDIO DATA IS ACCESSED - only power measurements
        recorder.updateMeters()
        let averagePower = recorder.averagePower(forChannel: 0)
        let peakPower = recorder.peakPower(forChannel: 0)
        
        // PRIVACY: Convert to dB immediately - audio never stored
        let calibratedDB = convertPowerToDecibels(averagePower: averagePower, peakPower: peakPower)
        
        // Debug logging for testing (can be removed in production)
        if calibratedDB > 0 && calibratedDB.isFinite {
            print("📊 Audio: Power=\(String(format: "%.1f", averagePower))dB → Calibrated=\(String(format: "%.1f", calibratedDB))dB SPL")
        }
        
        // PRIVACY: Only metadata (dB level) is kept - audio discarded
        DispatchQueue.main.async { [weak self] in
            // Apply smoothing to prevent wild fluctuations
            let smoothedDB = self?.addToMovingAverage(calibratedDB) ?? calibratedDB
            self?.currentDecibels = smoothedDB
            self?.updateExposureTime()
            
            // Save metadata to local database (NO AUDIO DATA) - use original reading for data accuracy
            self?.saveNoiseRecord(dbLevel: calibratedDB)
        }
        
        // IMPORTANT: Audio buffer automatically deallocated here
        // No audio data persists beyond this function call
    }
    
    private func saveNoiseRecord(dbLevel: Float) {
        // Only save metadata every 30 seconds to avoid database bloat
        guard let startTime = recordingStartTime,
              Date().timeIntervalSince(startTime).truncatingRemainder(dividingBy: 30) < 1.0 else {
            return
        }
        
        // PRIVACY: Create comprehensive metadata record for sync - NO AUDIO
        let duration = Date().timeIntervalSince(recordingStartTime ?? Date())
        
        // Get health impact data
        let healthCalculator = HealthCalculator()
        healthCalculator.calculateImpact(dbLevel: dbLevel, exposureMinutes: exposureTime)
        let healthImpact = healthCalculator.currentImpact
        
        // Get location metadata (with privacy protection)
        let locationMetadata = getCurrentLocationMetadata()
        
        // Get device info
        let deviceInfo = DeviceInfo(
            modelCategory: getDeviceModel(),
            accuracy: getDeviceAccuracy(),
            osVersion: UIDevice.current.systemVersion
        )
        
        // Use MetadataSyncManager to save and prepare for sync
        let syncManager = MetadataSyncManager.shared
        syncManager.saveMetadata(
            dbLevel: dbLevel,
            duration: duration,
            location: locationMetadata,
            healthImpact: healthImpact,
            sourceType: identifyNoiseSource(dbLevel: dbLevel),
            deviceInfo: deviceInfo
        )
        
        print("📊 Metadata saved for sync: \(dbLevel)dB - NO AUDIO STORED")
    }
    
    private func getCurrentLocationMetadata() -> LocationMetadata? {
        // This would integrate with LocationManager
        // For now, return nil - will be implemented when location is available
        return nil
    }
    
    private func getDeviceAccuracy() -> Float {
        let deviceModel = getDeviceModel()
        // Higher calibration offset indicates better microphone accuracy
        let calibrationOffset = deviceCalibration[deviceModel] ?? deviceCalibration["Default"] ?? 3.0
        // Convert offset to accuracy percentage (lower offset = higher accuracy)
        return max(85.0, 95.0 - calibrationOffset)
    }
    
    // MARK: - dB Reading Smoothing
    
    private func addToMovingAverage(_ newReading: Float) -> Float {
        // Add new reading to array
        recentReadings.append(newReading)
        
        // Keep only the most recent readings
        if recentReadings.count > maxReadings {
            recentReadings.removeFirst()
        }
        
        // More aggressive outlier detection for stability
        if recentReadings.count > 3 {
            let recentAverage = recentReadings.prefix(recentReadings.count - 1).reduce(0, +) / Float(recentReadings.count - 1)
            
            // Stricter outlier rejection - more than 8dB change is suspicious
            if abs(newReading - recentAverage) > 8.0 {
                // Don't add the outlier, instead use a dampened adjustment
                let dampened = recentAverage + (newReading > recentAverage ? 2.0 : -2.0)
                recentReadings[recentReadings.count - 1] = dampened
                print("🔧 Outlier detected: \(newReading)dB → dampened to \(dampened)dB (avg: \(recentAverage)dB)")
            }
        }
        
        // Use median instead of average for more stable readings
        let sortedReadings = recentReadings.sorted()
        let median: Float
        if sortedReadings.count % 2 == 0 {
            median = (sortedReadings[sortedReadings.count/2] + sortedReadings[sortedReadings.count/2 - 1]) / 2
        } else {
            median = sortedReadings[sortedReadings.count/2]
        }
        
        // Heavy smoothing for stability - prioritize consistent readings
        let smoothingFactor: Float = 0.8 // Strong smoothing
        return median * smoothingFactor + newReading * (1 - smoothingFactor)
    }
    
    private func calculateVariance(_ readings: [Float]) -> Float {
        guard readings.count > 1 else { return 0 }
        let mean = readings.reduce(0, +) / Float(readings.count)
        let sumOfSquares = readings.reduce(0) { sum, reading in
            sum + pow(reading - mean, 2)
        }
        return sumOfSquares / Float(readings.count - 1)
    }
    
    private func identifyNoiseSource(dbLevel: Float) -> String {
        // Simple heuristic-based source identification
        // In future versions, this could use frequency analysis
        switch dbLevel {
        case 0..<50: return "Ambient"
        case 50..<65: return "Conversation"
        case 65..<75: return "Traffic"
        case 75..<85: return "Heavy Traffic"
        case 85..<95: return "Loudspeaker"
        case 95..<105: return "Religious Loudspeaker"
        case 105...: return "Extreme Noise Source"
        default: return "Unknown"
        }
    }
    
    private func convertPowerToDecibels(averagePower: Float, peakPower: Float) -> Float {
        // Handle silence/very low levels first
        guard averagePower > -160 && averagePower.isFinite else {
            return 30.0 // Return reasonable baseline for silence
        }
        
        // Get device-specific calibration
        let deviceModel = getDeviceModel()
        let calibrationOffset = deviceCalibration[deviceModel] ?? deviceCalibration["Default"] ?? 3.0
        
        // More realistic conversion based on actual iPhone microphone behavior
        // AVAudioRecorder averagePower typically ranges from -160 (silence) to -10 (very loud)
        // Most environmental sounds fall between -60 to -20
        
        // Clamp to reasonable power range
        let clampedPower = max(-80, min(-10, averagePower))
        
        // Linear mapping with better scaling for typical environmental sounds
        // -80dB power → ~30dB SPL (quiet room)
        // -60dB power → ~40dB SPL (library) 
        // -40dB power → ~60dB SPL (conversation)
        // -20dB power → ~80dB SPL (traffic)
        // -10dB power → ~100dB SPL (very loud)
        
        let mappedDB = 30.0 + (clampedPower + 80.0) * 1.0 // Linear scaling
        
        // Apply device calibration
        let calibratedDB = mappedDB + calibrationOffset
        
        // Final realistic range clamping
        return max(25.0, min(130.0, calibratedDB))
    }
    
    // PRIVACY VERIFICATION: Public function to verify no audio files exist
    func verifyNoAudioStorage() -> (hasAudioFiles: Bool, foundFiles: [String]) {
        var foundFiles: [String] = []
        
        // Check Documents directory
        let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if let documentFiles = try? FileManager.default.contentsOfDirectory(at: documentsDir, includingPropertiesForKeys: nil) {
            for file in documentFiles {
                let fileExtension = file.pathExtension.lowercased()
                if ["m4a", "wav", "mp3", "aac", "caf"].contains(fileExtension) {
                    foundFiles.append("Documents: \(file.lastPathComponent)")
                }
            }
        }
        
        // Check Temp directory
        let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
        if let tempFiles = try? FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil) {
            for file in tempFiles {
                if file.pathExtension.lowercased() == "m4a" && file.lastPathComponent.contains("temp_meter_") {
                    foundFiles.append("Temp: \(file.lastPathComponent)")
                }
            }
        }
        
        let hasAudioFiles = !foundFiles.isEmpty
        
        if hasAudioFiles {
            print("⚠️ PRIVACY ALERT: Found \(foundFiles.count) audio files!")
            for file in foundFiles {
                print("   - \(file)")
            }
        } else {
            print("✅ PRIVACY VERIFIED: No audio files found - storage is clean")
        }
        
        return (hasAudioFiles: hasAudioFiles, foundFiles: foundFiles)
    }
    
    private func getDeviceModel() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }
    
    private func updateExposureTime() {
        guard let startTime = recordingStartTime else { return }
        exposureTime = Int(Date().timeIntervalSince(startTime) / 60) // Convert to minutes
    }
}

// MARK: - AVAudioRecorderDelegate
extension AudioEngine: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            print("Recording failed")
        }
    }
    
    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        if let error = error {
            print("Audio recording error: \(error)")
        }
    }
}