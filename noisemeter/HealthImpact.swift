import Foundation

struct HealthImpact {
    let hearingLossPercent: Float
    let cardiovascularRiskIncrease: Float
    let lifeYearsLost: Float
    let cognitiveImpact: Float?
    let stressLevel: StressLevel
    let safeExposureTimeRemaining: TimeInterval // in seconds
    
    enum StressLevel: String, CaseIterable, Equatable {
        case minimal = "Minimal"
        case moderate = "Moderate" 
        case high = "High"
        case severe = "Severe"
        case critical = "Critical"
        
        var color: String {
            switch self {
            case .minimal: return "green"
            case .moderate: return "yellow"
            case .high: return "orange"
            case .severe: return "red"
            case .critical: return "darkred"
            }
        }
    }
}

enum SensitiveAreaType: String, CaseIterable, Codable {
    case religiousPlace = "Religious Place"
    case educational = "School/Educational"
    case medical = "Hospital/Medical"
    case residential = "Residential Area"
    
    var recommendedMaxDb: Float {
        switch self {
        case .religiousPlace: return 65 // During non-prayer times
        case .educational: return 55   // For learning environments
        case .medical: return 45       // Hospital zones need quiet
        case .residential: return 55   // Residential areas during day
        }
    }
    
    var icon: String {
        switch self {
        case .religiousPlace: return "building.2.crop.circle"
        case .educational: return "graduationcap"
        case .medical: return "cross.case"
        case .residential: return "house"
        }
    }
}

struct UserHealthProfile {
    let age: Int
    let hasExistingHearingLoss: Bool
    let hasCardiovascularConditions: Bool
    let isChild: Bool
    let occupationalNoiseExposure: Bool
    
    init(age: Int, hasExistingHearingLoss: Bool = false, hasCardiovascularConditions: Bool = false, occupationalNoiseExposure: Bool = false) {
        self.age = age
        self.hasExistingHearingLoss = hasExistingHearingLoss
        self.hasCardiovascularConditions = hasCardiovascularConditions
        self.isChild = age < 18
        self.occupationalNoiseExposure = occupationalNoiseExposure
    }
}

enum NoiseSource: String, CaseIterable {
    case traffic = "Traffic"
    case construction = "Construction"
    case loudspeaker = "Loudspeaker/Temple"
    case music = "Music/Concert"
    case machinery = "Industrial Machinery"
    case aircraft = "Aircraft"
    case unknown = "Unknown"
    
    var typicalFrequency: String {
        switch self {
        case .traffic: return "Low frequency (100-500 Hz)"
        case .construction: return "Broadband (500-4000 Hz)"
        case .loudspeaker: return "Mid-high frequency (1000-8000 Hz)"
        case .music: return "Full spectrum (20-20000 Hz)"
        case .machinery: return "Low-mid frequency (100-2000 Hz)"
        case .aircraft: return "Low frequency (50-500 Hz)"
        case .unknown: return "Unknown spectrum"
        }
    }
}

struct DailyExposure {
    let totalMinutesAbove70: Int
    let totalMinutesAbove85: Int
    let peakDecibels: Float
    let averageDecibels: Float
    let cumulativeHearingDamage: Float
    let healthScore: Int // 0-100, where 100 is perfect health
}