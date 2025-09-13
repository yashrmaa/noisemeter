import Foundation
import Combine
import Darwin

class HealthCalculator: ObservableObject {
    @Published var currentImpact = HealthImpact(
        hearingLossPercent: 0,
        cardiovascularRiskIncrease: 0,
        lifeYearsLost: 0,
        cognitiveImpact: nil,
        stressLevel: .minimal,
        safeExposureTimeRemaining: 28800 // 8 hours in seconds
    )
    
    private var userProfile = UserHealthProfile(age: 30) // Default profile
    
    // NIOSH and WHO constants
    private let SAFE_LEVEL_DB: Float = 85.0
    private let SAFE_EXPOSURE_8H_DB: Float = 85.0
    private let EXCHANGE_RATE: Float = 3.0 // Every 3dB doubles/halves exposure
    
    func updateUserProfile(_ profile: UserHealthProfile) {
        self.userProfile = profile
    }
    
    func calculateImpact(dbLevel: Float, exposureMinutes: Int) {
        let impact = calculateHealthImpact(
            dbLevel: dbLevel,
            exposureMinutes: exposureMinutes,
            userProfile: userProfile
        )
        
        DispatchQueue.main.async { [weak self] in
            self?.currentImpact = impact
        }
    }
    
    private func calculateHealthImpact(dbLevel: Float, exposureMinutes: Int, userProfile: UserHealthProfile) -> HealthImpact {
        
        // 1. Hearing Loss Calculation (NIOSH Formula)
        let hearingLoss = calculateHearingLoss(dbLevel: dbLevel, exposureMinutes: exposureMinutes, userProfile: userProfile)
        
        // 2. Cardiovascular Risk (WHO/European Environmental Agency)
        let cardiovascularRisk = calculateCardiovascularRisk(dbLevel: dbLevel, userProfile: userProfile)
        
        // 3. Life Expectancy Impact
        let lifeYearsLost = calculateLifeExpectancyImpact(dbLevel: dbLevel, userProfile: userProfile)
        
        // 4. Cognitive Impact (for children)
        let cognitiveImpact = userProfile.isChild ? calculateCognitiveImpact(dbLevel: dbLevel) : nil
        
        // 5. Stress Level Assessment
        let stressLevel = calculateStressLevel(dbLevel: dbLevel)
        
        // 6. Safe Exposure Time Remaining
        let safeTimeRemaining = calculateSafeExposureTimeRemaining(dbLevel: dbLevel, exposureMinutes: exposureMinutes)
        
        return HealthImpact(
            hearingLossPercent: hearingLoss,
            cardiovascularRiskIncrease: cardiovascularRisk,
            lifeYearsLost: lifeYearsLost,
            cognitiveImpact: cognitiveImpact,
            stressLevel: stressLevel,
            safeExposureTimeRemaining: safeTimeRemaining
        )
    }
    
    // MARK: - Individual Health Calculations
    
    private func calculateHearingLoss(dbLevel: Float, exposureMinutes: Int, userProfile: UserHealthProfile) -> Float {
        guard dbLevel > 70 else { return 0 }
        
        // NIOSH formula: Safe exposure time = 8 hours at 85dB, halved for every 3dB increase
        let safeExposureMinutes: Float = 480 * pow(2, (SAFE_EXPOSURE_8H_DB - dbLevel) / EXCHANGE_RATE)
        let actualExposureMinutes = Float(exposureMinutes)
        
        var damagePercent: Float = 0
        if actualExposureMinutes > safeExposureMinutes {
            let overexposureRatio = actualExposureMinutes / safeExposureMinutes
            damagePercent = min(100, overexposureRatio * 0.5) // 0.5% per unit of overexposure
        }
        
        // Age factor - hearing becomes more vulnerable with age
        let ageFactor: Float = userProfile.age > 40 ? 1.5 : 1.0
        
        // Existing condition factor
        let conditionFactor: Float = userProfile.hasExistingHearingLoss ? 2.0 : 1.0
        
        return min(100, damagePercent * ageFactor * conditionFactor)
    }
    
    private func calculateCardiovascularRisk(dbLevel: Float, userProfile: UserHealthProfile) -> Float {
        guard dbLevel > 55 else { return 0 }
        
        var riskIncrease: Float = 0
        
        // WHO/European Environmental Agency research
        switch dbLevel {
        case 55..<65:
            riskIncrease = (dbLevel - 55) * 0.8 // 8% increase per 10dB
        case 65..<75:
            riskIncrease = 8 + (dbLevel - 65) * 1.2 // 12% increase per 10dB above 65
        case 75...:
            riskIncrease = 20 + (dbLevel - 75) * 1.5 // Even higher risk above 75dB
        default:
            riskIncrease = 0
        }
        
        // Age factor - cardiovascular risk increases with age
        let ageFactor: Float = userProfile.age > 50 ? 1.8 : (userProfile.age > 30 ? 1.3 : 1.0)
        
        // Existing cardiovascular conditions
        let conditionFactor: Float = userProfile.hasCardiovascularConditions ? 2.5 : 1.0
        
        return min(200, riskIncrease * ageFactor * conditionFactor)
    }
    
    private func calculateLifeExpectancyImpact(dbLevel: Float, userProfile: UserHealthProfile) -> Float {
        guard dbLevel > 65 else { return 0 }
        
        // Research shows chronic noise exposure can reduce life expectancy
        var yearsLost: Float = 0
        
        switch dbLevel {
        case 65..<75:
            yearsLost = (dbLevel - 65) * 0.1 // Up to 1 year lost
        case 75..<85:
            yearsLost = 1.0 + (dbLevel - 75) * 0.15 // 1-2.5 years lost
        case 85...:
            yearsLost = 2.5 + (dbLevel - 85) * 0.2 // 2.5+ years lost
        default:
            yearsLost = 0
        }
        
        // Lifestyle factors
        if userProfile.occupationalNoiseExposure {
            yearsLost *= 1.5 // Compound effect
        }
        
        return min(10, yearsLost) // Cap at 10 years
    }
    
    private func calculateCognitiveImpact(dbLevel: Float) -> Float {
        guard dbLevel > 55 else { return 0 }
        
        // Children's learning and cognitive development impact
        let baseImpact = (dbLevel - 55) * 1.5 // 15% reduction per 10dB above 55dB
        return min(80, baseImpact)
    }
    
    private func calculateStressLevel(dbLevel: Float) -> HealthImpact.StressLevel {
        switch dbLevel {
        case 0..<65: return .minimal
        case 65..<75: return .moderate
        case 75..<85: return .high
        case 85..<100: return .severe
        default: return .critical
        }
    }
    
    private func calculateSafeExposureTimeRemaining(dbLevel: Float, exposureMinutes: Int) -> TimeInterval {
        guard dbLevel > 85 else { return TimeInterval.greatestFiniteMagnitude }
        
        // NIOSH safe exposure time at given dB level
        let safeExposureMinutes: Float = 480 * pow(2, (85 - dbLevel) / 3) // 8 hours at 85dB
        let remainingMinutes = max(0, safeExposureMinutes - Float(exposureMinutes))
        
        return TimeInterval(remainingMinutes * 60) // Convert to seconds
    }
    
    // MARK: - Utility Functions
    
    func formatSafeExposureTime(_ timeInterval: TimeInterval) -> String {
        if timeInterval == TimeInterval.greatestFiniteMagnitude {
            return "Safe for extended exposure"
        }
        
        let hours = Int(timeInterval) / 3600
        let minutes = (Int(timeInterval) % 3600) / 60
        let seconds = Int(timeInterval) % 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m safe remaining"
        } else if minutes > 0 {
            return "\(minutes)m \(seconds)s safe remaining"
        } else {
            return "\(seconds)s safe remaining"
        }
    }
    
    func getHealthMessage(for impact: HealthImpact, dbLevel: Float) -> String {
        switch impact.stressLevel {
        case .minimal:
            return "Safe noise levels - no immediate health concerns"
        case .moderate:
            return "Moderate noise - consider moving to quieter area"
        case .high:
            return "High noise levels - hearing protection recommended"
        case .severe:
            return "Dangerous levels - immediate hearing damage risk"
        case .critical:
            return "CRITICAL: Immediate evacuation recommended"
        }
    }
}