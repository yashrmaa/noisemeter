import Foundation
import UserNotifications
import Combine

class NotificationManager: NSObject, ObservableObject {
    @Published var notificationPermissionStatus: UNAuthorizationStatus = .notDetermined
    
    private let notificationCenter = UNUserNotificationCenter.current()
    
    // Thresholds for notifications
    private let IMMEDIATE_DANGER_DB: Float = 85.0
    private let WARNING_DB: Float = 80.0
    private let PROLONGED_EXPOSURE_MINUTES: Int = 15
    
    // Tracking exposure time
    private var exposureStartTime: Date?
    private var lastNotificationTime: Date?
    private let MINIMUM_NOTIFICATION_INTERVAL: TimeInterval = 300 // 5 minutes between notifications
    
    override init() {
        super.init()
        notificationCenter.delegate = self
        requestNotificationPermission()
    }
    
    func requestNotificationPermission() {
        let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
        
        notificationCenter.requestAuthorization(options: authOptions) { [weak self] granted, error in
            DispatchQueue.main.async {
                if granted {
                    self?.notificationPermissionStatus = .authorized
                } else {
                    self?.notificationPermissionStatus = .denied
                    if let error = error {
                        print("Notification permission error: \(error)")
                    }
                }
            }
        }
        
        // Check current authorization status
        notificationCenter.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.notificationPermissionStatus = settings.authorizationStatus
            }
        }
    }
    
    func checkNoiseLevel(_ dbLevel: Float, exposureMinutes: Int, healthImpact: HealthImpact) {
        guard notificationPermissionStatus == .authorized else { return }
        
        // Immediate danger notification (>85 dB)
        if dbLevel >= IMMEDIATE_DANGER_DB {
            sendImmediateDangerNotification(dbLevel: dbLevel, healthImpact: healthImpact)
        }
        // Warning notification for prolonged exposure (>80 dB for 15+ minutes)
        else if dbLevel >= WARNING_DB && exposureMinutes >= PROLONGED_EXPOSURE_MINUTES {
            sendProlongedExposureWarning(dbLevel: dbLevel, exposureMinutes: exposureMinutes, healthImpact: healthImpact)
        }
        
        // Safe exposure time warnings
        if healthImpact.safeExposureTimeRemaining < 300 && healthImpact.safeExposureTimeRemaining > 0 { // Less than 5 minutes
            sendSafeExposureTimeWarning(timeRemaining: healthImpact.safeExposureTimeRemaining)
        }
        
        // Critical health threshold notifications
        if healthImpact.hearingLossPercent > 10 {
            sendHealthThresholdWarning(type: .hearing, value: healthImpact.hearingLossPercent)
        }
        
        if healthImpact.cardiovascularRiskIncrease > 25 {
            sendHealthThresholdWarning(type: .cardiovascular, value: healthImpact.cardiovascularRiskIncrease)
        }
    }
    
    // MARK: - Notification Types
    
    private func sendImmediateDangerNotification(dbLevel: Float, healthImpact: HealthImpact) {
        guard canSendNotification() else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "🚨 IMMEDIATE DANGER"
        content.body = "\(Int(dbLevel)) dB detected! Hearing damage occurring NOW. Move to safer area immediately."
        content.sound = .defaultCritical
        content.categoryIdentifier = "IMMEDIATE_DANGER"
        content.userInfo = [
            "dbLevel": dbLevel,
            "hearingDamage": healthImpact.hearingLossPercent,
            "notificationType": "immediate_danger"
        ]
        
        // Add action buttons
        let moveAwayAction = UNNotificationAction(
            identifier: "MOVE_AWAY",
            title: "Moving to Safe Area",
            options: []
        )
        let useProtectionAction = UNNotificationAction(
            identifier: "USE_PROTECTION",
            title: "Using Ear Protection",
            options: []
        )
        let categoryOptions: UNNotificationCategoryOptions
        if #available(iOS 15.0, *) {
            categoryOptions = [.allowInCarPlay]  // Use available option for urgent notifications
        } else {
            categoryOptions = []
        }
        
        let category = UNNotificationCategory(
            identifier: "IMMEDIATE_DANGER",
            actions: [moveAwayAction, useProtectionAction],
            intentIdentifiers: [],
            options: categoryOptions
        )
        notificationCenter.setNotificationCategories([category])
        
        let request = UNNotificationRequest(
            identifier: "immediate_danger_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to send immediate danger notification: \(error)")
            }
        }
        
        updateLastNotificationTime()
    }
    
    private func sendProlongedExposureWarning(dbLevel: Float, exposureMinutes: Int, healthImpact: HealthImpact) {
        guard canSendNotification() else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "⚠️ Prolonged Noise Exposure"
        content.body = "You've been exposed to \(Int(dbLevel)) dB for \(exposureMinutes) minutes. Current hearing damage: \(String(format: "%.1f", healthImpact.hearingLossPercent))%"
        content.sound = .default
        content.categoryIdentifier = "PROLONGED_EXPOSURE"
        content.userInfo = [
            "dbLevel": dbLevel,
            "exposureMinutes": exposureMinutes,
            "hearingDamage": healthImpact.hearingLossPercent,
            "notificationType": "prolonged_exposure"
        ]
        
        let request = UNNotificationRequest(
            identifier: "prolonged_exposure_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to send prolonged exposure notification: \(error)")
            }
        }
        
        updateLastNotificationTime()
    }
    
    private func sendSafeExposureTimeWarning(timeRemaining: TimeInterval) {
        guard canSendNotification() else { return }
        
        let minutes = Int(timeRemaining / 60)
        let seconds = Int(timeRemaining.truncatingRemainder(dividingBy: 60))
        
        let content = UNMutableNotificationContent()
        content.title = "⏱ Safe Exposure Time Warning"
        content.body = "Only \(minutes)m \(seconds)s of safe exposure remaining at current noise level"
        content.sound = .default
        content.userInfo = [
            "timeRemaining": timeRemaining,
            "notificationType": "safe_time_warning"
        ]
        
        let request = UNNotificationRequest(
            identifier: "safe_time_warning_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to send safe time warning: \(error)")
            }
        }
        
        updateLastNotificationTime()
    }
    
    private func sendHealthThresholdWarning(type: HealthThresholdType, value: Float) {
        guard canSendNotification() else { return }
        
        let content = UNMutableNotificationContent()
        
        switch type {
        case .hearing:
            content.title = "👂 Hearing Damage Alert"
            content.body = "Hearing damage has reached \(String(format: "%.1f", value))%. Consider using hearing protection."
        case .cardiovascular:
            content.title = "❤️ Cardiovascular Risk Alert"
            content.body = "Heart disease risk increased by \(String(format: "%.0f", value))% due to noise exposure."
        }
        
        content.sound = .default
        content.userInfo = [
            "thresholdType": type.rawValue,
            "value": value,
            "notificationType": "health_threshold"
        ]
        
        let request = UNNotificationRequest(
            identifier: "health_threshold_\(type.rawValue)_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to send health threshold notification: \(error)")
            }
        }
        
        updateLastNotificationTime()
    }
    
    // MARK: - Daily Summary Notifications
    
    func scheduleDailySummaryNotification(for exposure: DailyExposure) {
        let content = UNMutableNotificationContent()
        content.title = "📊 Daily Noise Exposure Summary"
        
        var summaryParts: [String] = []
        
        if exposure.totalMinutesAbove70 > 0 {
            summaryParts.append("\(exposure.totalMinutesAbove70) min above 70dB")
        }
        
        if exposure.totalMinutesAbove85 > 0 {
            summaryParts.append("\(exposure.totalMinutesAbove85) min above 85dB")
        }
        
        if exposure.peakDecibels > 85 {
            summaryParts.append("Peak: \(Int(exposure.peakDecibels))dB")
        }
        
        content.body = summaryParts.isEmpty ? "Good day! Stayed within safe noise levels." : summaryParts.joined(separator: " • ")
        content.body += "\nHealth Score: \(exposure.healthScore)/100"
        
        content.sound = .default
        content.userInfo = [
            "notificationType": "daily_summary",
            "healthScore": exposure.healthScore
        ]
        
        // Schedule for 8 PM
        var dateComponents = DateComponents()
        dateComponents.hour = 20
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "daily_summary_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule daily summary notification: \(error)")
            }
        }
    }
    
    // MARK: - Location-Based Notifications
    
    func sendSensitiveAreaNotification(areaType: SensitiveAreaType, currentDb: Float) {
        guard canSendNotification() else { return }
        guard currentDb > areaType.recommendedMaxDb else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "📍 Sensitive Area Alert"
        content.body = "You're in a \(areaType.rawValue) where noise should be under \(Int(areaType.recommendedMaxDb))dB. Current level: \(Int(currentDb))dB"
        content.sound = .default
        content.userInfo = [
            "areaType": areaType.rawValue,
            "recommendedMaxDb": areaType.recommendedMaxDb,
            "currentDb": currentDb,
            "notificationType": "sensitive_area"
        ]
        
        let request = UNNotificationRequest(
            identifier: "sensitive_area_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to send sensitive area notification: \(error)")
            }
        }
        
        updateLastNotificationTime()
    }
    
    // MARK: - Utility Functions
    
    private func canSendNotification() -> Bool {
        guard notificationPermissionStatus == .authorized else { return false }
        
        // Rate limiting: Don't send notifications too frequently
        if let lastTime = lastNotificationTime,
           Date().timeIntervalSince(lastTime) < MINIMUM_NOTIFICATION_INTERVAL {
            return false
        }
        
        return true
    }
    
    private func updateLastNotificationTime() {
        lastNotificationTime = Date()
    }
    
    func clearAllNotifications() {
        notificationCenter.removeAllPendingNotificationRequests()
        notificationCenter.removeAllDeliveredNotifications()
    }
    
    func getNotificationHistory(completion: @escaping ([UNNotification]) -> Void) {
        notificationCenter.getDeliveredNotifications { notifications in
            completion(notifications)
        }
    }
}

// MARK: - UNUserNotificationCenterDelegate
extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        
        let userInfo = response.notification.request.content.userInfo
        let actionIdentifier = response.actionIdentifier
        
        switch actionIdentifier {
        case "MOVE_AWAY":
            // User acknowledged they're moving away
            print("User is moving to a safer area")
        case "USE_PROTECTION":
            // User acknowledged they're using hearing protection
            print("User is using hearing protection")
        case UNNotificationDefaultActionIdentifier:
            // User tapped the notification
            handleNotificationTap(userInfo: userInfo)
        default:
            break
        }
        
        completionHandler()
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // Show notifications even when app is in foreground
        completionHandler([.banner, .badge, .sound])
    }
    
    private func handleNotificationTap(userInfo: [AnyHashable: Any]) {
        guard let notificationType = userInfo["notificationType"] as? String else { return }
        
        // Handle different notification types
        switch notificationType {
        case "immediate_danger":
            // Navigate to main screen with emergency mode
            break
        case "prolonged_exposure":
            // Navigate to exposure history
            break
        case "daily_summary":
            // Navigate to daily report
            break
        default:
            break
        }
    }
}

// MARK: - Supporting Types
enum HealthThresholdType: String, CaseIterable {
    case hearing = "hearing"
    case cardiovascular = "cardiovascular"
}