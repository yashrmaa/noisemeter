import SwiftUI
import Foundation

struct HealthImpactDetailView: View {
    let dbLevel: Float
    let exposureMinutes: Int
    let healthImpact: HealthImpact
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header Section
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "stethoscope")
                                .font(.largeTitle)
                                .foregroundColor(.blue)
                            
                            VStack(alignment: .leading) {
                                Text("Health Impact Analysis")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                
                                Text("\(Int(dbLevel))dB for \(exposureMinutes) minutes")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                        }
                        
                        OverallRiskIndicator(stressLevel: healthImpact.stressLevel, dbLevel: dbLevel)
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(16)
                    
                    // Detailed Health Metrics
                    VStack(spacing: 16) {
                        // Hearing Loss Detail
                        HealthDetailCard(
                            icon: "ear.fill",
                            title: "Hearing Damage Risk",
                            currentValue: String(format: "%.1f%% risk", healthImpact.hearingLossPercent),
                            explanation: getHearingExplanation(healthImpact.hearingLossPercent, dbLevel: dbLevel),
                            calculation: getHearingCalculation(dbLevel: dbLevel, exposureMinutes: exposureMinutes),
                            color: getHearingColor(healthImpact.hearingLossPercent),
                            recommendations: getHearingRecommendations(healthImpact.hearingLossPercent)
                        )
                        
                        // Cardiovascular Risk Detail
                        HealthDetailCard(
                            icon: "heart.fill",
                            title: "Cardiovascular Risk",
                            currentValue: String(format: "+%.0f%% increased risk", healthImpact.cardiovascularRiskIncrease),
                            explanation: getCardiovascularExplanation(healthImpact.cardiovascularRiskIncrease, dbLevel: dbLevel),
                            calculation: getCardiovascularCalculation(dbLevel: dbLevel),
                            color: getCardiovascularColor(healthImpact.cardiovascularRiskIncrease),
                            recommendations: getCardiovascularRecommendations(healthImpact.cardiovascularRiskIncrease)
                        )
                        
                        // Life Expectancy Detail
                        HealthDetailCard(
                            icon: "clock.fill",
                            title: "Life Expectancy Impact",
                            currentValue: String(format: "%.1f years potential loss", healthImpact.lifeYearsLost),
                            explanation: getLifeExpectancyExplanation(healthImpact.lifeYearsLost, dbLevel: dbLevel),
                            calculation: getLifeExpectancyCalculation(dbLevel: dbLevel),
                            color: getLifeImpactColor(healthImpact.lifeYearsLost),
                            recommendations: getLifeExpectancyRecommendations(healthImpact.lifeYearsLost)
                        )
                        
                        // Cognitive Impact (if applicable)
                        if let cognitiveImpact = healthImpact.cognitiveImpact {
                            HealthDetailCard(
                                icon: "brain.head.profile",
                                title: "Cognitive & Learning Impact",
                                currentValue: String(format: "%.0f%% performance reduction", cognitiveImpact),
                                explanation: getCognitiveExplanation(cognitiveImpact, dbLevel: dbLevel),
                                calculation: getCognitiveCalculation(dbLevel: dbLevel),
                                color: getCognitiveColor(cognitiveImpact),
                                recommendations: getCognitiveRecommendations(cognitiveImpact)
                            )
                        }
                    }
                    
                    // Scientific Sources Section
                    ScientificSourcesView()
                    
                    // Safe Exposure Guidelines
                    SafeExposureGuidelinesView(safeTimeRemaining: healthImpact.safeExposureTimeRemaining)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(trailing: Button("Done") {
                presentationMode.wrappedValue.dismiss()
            })
        }
    }
    
    // MARK: - Health Explanations
    
    private func getHearingExplanation(_ percent: Float, dbLevel: Float) -> String {
        let riskLevel = percent < 1 ? "minimal" : percent < 5 ? "low" : percent < 15 ? "moderate" : "high"
        
        return """
        At \(Int(dbLevel))dB, your hearing has a \(riskLevel) risk of damage. 
        
        Hearing damage occurs when sound waves are intense enough to damage the delicate hair cells in your inner ear. These cells don't regenerate, making hearing loss permanent.
        
        The risk increases exponentially with both volume and duration - every 3dB increase doubles the damage potential.
        """
    }
    
    private func getHearingCalculation(dbLevel: Float, exposureMinutes: Int) -> String {
        let safeTime = 480 * pow(2, (85 - dbLevel) / 3) // NIOSH formula
        return """
        **NIOSH Calculation:**
        • Safe exposure at 85dB: 8 hours
        • Safe exposure at \(Int(dbLevel))dB: \(String(format: "%.1f", safeTime)) minutes
        • Your exposure: \(exposureMinutes) minutes
        • Risk factor: \(exposureMinutes > Int(safeTime) ? String(format: "%.1fx", Float(exposureMinutes) / safeTime) : "Within safe limits")
        """
    }
    
    private func getHearingRecommendations(_ percent: Float) -> [String] {
        var recommendations = ["Move to a quieter area if possible", "Limit exposure time"]
        
        if percent > 1 {
            recommendations.append("Use hearing protection (earplugs/headphones)")
        }
        if percent > 5 {
            recommendations.append("Consider audiologist consultation")
        }
        if percent > 15 {
            recommendations.append("Seek immediate quieter environment")
        }
        
        return recommendations
    }
    
    private func getCardiovascularExplanation(_ percent: Float, dbLevel: Float) -> String {
        return """
        Chronic noise exposure at \(Int(dbLevel))dB increases your cardiovascular risk by \(String(format: "%.0f", percent))%.
        
        Noise triggers stress hormones (cortisol, adrenaline) that:
        • Raise blood pressure
        • Increase heart rate
        • Elevate stress hormone levels
        • Promote inflammation
        
        This chronic stress response damages blood vessels and increases risk of heart attack, stroke, and hypertension.
        """
    }
    
    private func getCardiovascularCalculation(dbLevel: Float) -> String {
        let baseRisk = dbLevel > 55 ? "WHO studies show measurable cardiovascular effects start at 55dB" : ""
        let riskIncrease = dbLevel > 75 ? "1.5% increased risk per dB above 75dB" : dbLevel > 65 ? "1.2% increased risk per dB above 65dB" : "0.8% increased risk per dB above 55dB"
        
        return """
        **WHO/EEA Research:**
        • \(baseRisk)
        • Current level: \(riskIncrease)
        • Age and existing conditions multiply this base risk
        """
    }
    
    private func getCardiovascularRecommendations(_ percent: Float) -> [String] {
        var recommendations = ["Practice stress-reduction techniques", "Monitor blood pressure regularly"]
        
        if percent > 10 {
            recommendations.append("Consider cardiovascular health checkup")
        }
        if percent > 25 {
            recommendations.append("Consult with cardiologist about noise exposure")
        }
        if percent > 50 {
            recommendations.append("Prioritize immediate noise reduction")
        }
        
        return recommendations
    }
    
    private func getLifeExpectancyExplanation(_ years: Float, dbLevel: Float) -> String {
        return """
        Chronic exposure to \(Int(dbLevel))dB noise may reduce life expectancy by \(String(format: "%.1f", years)) years.
        
        This occurs through:
        • Cardiovascular disease (heart attacks, strokes)
        • Chronic stress-related illnesses
        • Sleep disruption and immune system weakening
        • Mental health impacts (anxiety, depression)
        
        The calculation is based on epidemiological studies tracking populations exposed to chronic noise pollution.
        """
    }
    
    private func getLifeExpectancyCalculation(dbLevel: Float) -> String {
        return """
        **Research-Based Formula:**
        • 65-75dB: 0.1 years lost per dB above 65dB
        • 75-85dB: 1 + 0.15 years per dB above 75dB
        • 85dB+: 2.5 + 0.2 years per dB above 85dB
        • Occupational exposure multiplies by 1.5x
        """
    }
    
    private func getLifeExpectancyRecommendations(_ years: Float) -> [String] {
        var recommendations = ["Reduce overall noise exposure in daily life"]
        
        if years > 0.5 {
            recommendations.append("Consider relocation if in consistently noisy area")
        }
        if years > 1.5 {
            recommendations.append("Use noise-canceling technology regularly")
        }
        if years > 3 {
            recommendations.append("Consult healthcare provider about noise exposure impacts")
        }
        
        return recommendations
    }
    
    private func getCognitiveExplanation(_ percent: Float, dbLevel: Float) -> String {
        return """
        At \(Int(dbLevel))dB, learning and cognitive performance may be reduced by \(String(format: "%.0f", percent))%.
        
        Noise affects children's development by:
        • Impairing speech perception and language development
        • Reducing reading comprehension and memory
        • Disrupting concentration and attention
        • Increasing stress and fatigue
        
        Children are especially vulnerable as their nervous systems are still developing.
        """
    }
    
    private func getCognitiveCalculation(dbLevel: Float) -> String {
        return """
        **Child Development Research:**
        • Threshold: 55dB for measurable cognitive impacts
        • Impact rate: 1.5% performance reduction per dB above 55dB
        • Peak learning hours most affected (morning/afternoon)
        """
    }
    
    private func getCognitiveRecommendations(_ percent: Float) -> [String] {
        var recommendations = ["Ensure quiet study/homework environment", "Use white noise or soft music to mask disruptive sounds"]
        
        if percent > 10 {
            recommendations.append("Consider soundproofing child's bedroom/study area")
        }
        if percent > 25 {
            recommendations.append("Discuss with teachers about classroom noise levels")
        }
        if percent > 50 {
            recommendations.append("Consult pediatrician about developmental impacts")
        }
        
        return recommendations
    }
    
    // MARK: - Color Helpers (matching main view)
    
    private func getHearingColor(_ percent: Float) -> Color {
        switch percent {
        case 0..<1: return .green
        case 1..<5: return .yellow
        case 5..<15: return .orange
        default: return .red
        }
    }
    
    private func getCardiovascularColor(_ percent: Float) -> Color {
        switch percent {
        case 0..<10: return .green
        case 10..<25: return .yellow
        case 25..<50: return .orange
        default: return .red
        }
    }
    
    private func getLifeImpactColor(_ years: Float) -> Color {
        switch years {
        case 0..<0.5: return .green
        case 0.5..<1.5: return .yellow
        case 1.5..<3: return .orange
        default: return .red
        }
    }
    
    private func getCognitiveColor(_ percent: Float) -> Color {
        switch percent {
        case 0..<10: return .green
        case 10..<25: return .yellow
        case 25..<50: return .orange
        default: return .red
        }
    }
}

// MARK: - Supporting Views

struct OverallRiskIndicator: View {
    let stressLevel: HealthImpact.StressLevel
    let dbLevel: Float
    
    var body: some View {
        HStack {
            RiskLevelBadge(level: stressLevel)
            
            Spacer()
            
            VStack(alignment: .trailing) {
                Text("Current Exposure")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("\(Int(dbLevel)) dB")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(getRiskColor(stressLevel))
            }
        }
    }
    
    private func getRiskColor(_ level: HealthImpact.StressLevel) -> Color {
        switch level {
        case .minimal: return .green
        case .moderate: return .yellow
        case .high: return .orange
        case .severe: return .red
        case .critical: return .purple
        }
    }
}

struct RiskLevelBadge: View {
    let level: HealthImpact.StressLevel
    
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(getRiskColor(level))
                .frame(width: 12, height: 12)
            
            Text(getRiskText(level))
                .font(.headline)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(getRiskColor(level).opacity(0.15))
        .cornerRadius(20)
    }
    
    private func getRiskColor(_ level: HealthImpact.StressLevel) -> Color {
        switch level {
        case .minimal: return .green
        case .moderate: return .yellow
        case .high: return .orange
        case .severe: return .red
        case .critical: return .purple
        }
    }
    
    private func getRiskText(_ level: HealthImpact.StressLevel) -> String {
        switch level {
        case .minimal: return "Safe"
        case .moderate: return "Moderate Risk"
        case .high: return "High Risk"
        case .severe: return "Dangerous"
        case .critical: return "CRITICAL"
        }
    }
}

struct HealthDetailCard: View {
    let icon: String
    let title: String
    let currentValue: String
    let explanation: String
    let calculation: String
    let color: Color
    let recommendations: [String]
    
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.title2)
                
                VStack(alignment: .leading) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text(currentValue)
                        .font(.subheadline)
                        .foregroundColor(color)
                        .fontWeight(.medium)
                }
                
                Spacer()
                
                Button(action: { withAnimation(.spring()) { isExpanded.toggle() }}) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary)
                }
            }
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 16) {
                    // Explanation
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How This Affects You")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Text(explanation)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(nil)
                    }
                    
                    // Calculation
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Calculation Method")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Text(calculation)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(nil)
                    }
                    
                    // Recommendations
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Recommendations")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        ForEach(recommendations, id: \.self) { recommendation in
                            HStack(alignment: .top) {
                                Text("•")
                                    .foregroundColor(color)
                                Text(recommendation)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .transition(.opacity.combined(with: .scale))
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct ScientificSourcesView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Scientific Sources")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(alignment: .leading, spacing: 8) {
                SourceItem(organization: "WHO", description: "World Health Organization - Environmental Noise Guidelines")
                SourceItem(organization: "NIOSH", description: "National Institute for Occupational Safety and Health")
                SourceItem(organization: "EEA", description: "European Environment Agency - Noise Pollution Reports")
                SourceItem(organization: "EPA", description: "Environmental Protection Agency - Noise Control Guidelines")
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct SourceItem: View {
    let organization: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top) {
            Text(organization)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.blue)
                .frame(width: 50, alignment: .leading)
            
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
    }
}

struct SafeExposureGuidelinesView: View {
    let safeTimeRemaining: TimeInterval
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Safe Exposure Guidelines (NIOSH)")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 8) {
                GuidelineRow(level: "85 dB", time: "8 hours", description: "Maximum safe workplace exposure")
                GuidelineRow(level: "88 dB", time: "4 hours", description: "Heavy traffic level")
                GuidelineRow(level: "91 dB", time: "2 hours", description: "Subway train level")
                GuidelineRow(level: "94 dB", time: "1 hour", description: "Motorcycle level")
                GuidelineRow(level: "97 dB", time: "30 min", description: "Power lawn mower")
                GuidelineRow(level: "100 dB", time: "15 min", description: "Rock concert level")
            }
            
            if safeTimeRemaining != TimeInterval.greatestFiniteMagnitude {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    
                    Text("Your safe time remaining: \(formatTime(safeTimeRemaining))")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                }
                .padding(.top, 8)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let hours = Int(timeInterval) / 3600
        let minutes = (Int(timeInterval) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}

struct GuidelineRow: View {
    let level: String
    let time: String
    let description: String
    
    var body: some View {
        HStack {
            Text(level)
                .font(.caption)
                .fontWeight(.bold)
                .frame(width: 50, alignment: .leading)
            
            Text(time)
                .font(.caption)
                .fontWeight(.medium)
                .frame(width: 60, alignment: .leading)
            
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
    }
}

struct HealthImpactDetailView_Previews: PreviewProvider {
    static var previews: some View {
        HealthImpactDetailView(
            dbLevel: 95,
            exposureMinutes: 15,
            healthImpact: HealthImpact(
                hearingLossPercent: 8.5,
                cardiovascularRiskIncrease: 35,
                lifeYearsLost: 2.1,
                cognitiveImpact: 45,
                stressLevel: .severe,
                safeExposureTimeRemaining: 900
            )
        )
    }
}