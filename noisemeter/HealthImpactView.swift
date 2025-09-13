import SwiftUI
import Foundation
import UIKit

struct HealthImpactView: View {
    let dbLevel: Float
    let exposureMinutes: Int
    @ObservedObject var healthCalculator: HealthCalculator
    @State private var showingDetailView = false
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Health Impact")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button(action: { showingDetailView = true }) {
                    HStack(spacing: 4) {
                        Text("Details")
                            .font(.caption)
                        Image(systemName: "info.circle")
                            .font(.caption)
                    }
                    .foregroundColor(.blue)
                }
            }
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                
                // Hearing Loss Card
                HealthMetricCard(
                    icon: "ear",
                    title: "Hearing",
                    value: String(format: "%.1f%%", healthCalculator.currentImpact.hearingLossPercent),
                    subtitle: "Damage Risk",
                    color: getHearingColor(healthCalculator.currentImpact.hearingLossPercent),
                    description: getHearingDescription(healthCalculator.currentImpact.hearingLossPercent)
                )
                .onTapGesture {
                    showingDetailView = true
                }
                
                // Cardiovascular Risk Card
                HealthMetricCard(
                    icon: "heart.fill",
                    title: "Heart Risk",
                    value: String(format: "+%.0f%%", healthCalculator.currentImpact.cardiovascularRiskIncrease),
                    subtitle: "Increased Risk",
                    color: getCardiovascularColor(healthCalculator.currentImpact.cardiovascularRiskIncrease),
                    description: "Stroke & heart disease risk increase"
                )
                .onTapGesture {
                    showingDetailView = true
                }
                
                // Life Years Lost Card
                HealthMetricCard(
                    icon: "clock",
                    title: "Life Impact",
                    value: String(format: "%.1f years", healthCalculator.currentImpact.lifeYearsLost),
                    subtitle: "Potential Loss",
                    color: getLifeImpactColor(healthCalculator.currentImpact.lifeYearsLost),
                    description: "Chronic exposure life expectancy reduction"
                )
                .onTapGesture {
                    showingDetailView = true
                }
                
                // Cognitive Impact Card (for children)
                if let cognitiveImpact = healthCalculator.currentImpact.cognitiveImpact {
                    HealthMetricCard(
                        icon: "brain.head.profile",
                        title: "Learning",
                        value: String(format: "%.0f%%", cognitiveImpact),
                        subtitle: "Impairment",
                        color: getCognitiveColor(cognitiveImpact),
                        description: "Academic performance reduction"
                    )
                    .onTapGesture {
                        showingDetailView = true
                    }
                }
            }
            
            // Safe Exposure Time Remaining
            if healthCalculator.currentImpact.safeExposureTimeRemaining != TimeInterval.greatestFiniteMagnitude {
                VStack(spacing: 4) {
                    Text("⏱ Safe Exposure Time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(healthCalculator.formatSafeExposureTime(healthCalculator.currentImpact.safeExposureTimeRemaining))
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            }
            
            // Health Message
            Text(healthCalculator.getHealthMessage(for: healthCalculator.currentImpact, dbLevel: dbLevel))
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .onChange(of: dbLevel) { _, newValue in
            healthCalculator.calculateImpact(dbLevel: newValue, exposureMinutes: exposureMinutes)
        }
        .onChange(of: exposureMinutes) { _, newValue in
            healthCalculator.calculateImpact(dbLevel: dbLevel, exposureMinutes: newValue)
        }
        .sheet(isPresented: $showingDetailView) {
            HealthImpactDetailView(
                dbLevel: dbLevel,
                exposureMinutes: exposureMinutes,
                healthImpact: healthCalculator.currentImpact
            )
        }
    }
    
    // MARK: - Color Helpers
    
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
    
    private func getHearingDescription(_ percent: Float) -> String {
        switch percent {
        case 0..<1: return "Minimal risk"
        case 1..<5: return "Low risk"
        case 5..<15: return "Moderate damage"
        case 15..<30: return "Significant damage"
        default: return "Severe damage risk"
        }
    }
}

struct HealthMetricCard: View {
    let icon: String
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let description: String
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.title3)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(color)
                
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
        }
        .frame(minHeight: 80)
        .padding(12)
        .background(color.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
}

struct HealthImpactView_Previews: PreviewProvider {
    static var previews: some View {
        HealthImpactView(
            dbLevel: 95,
            exposureMinutes: 15,
            healthCalculator: HealthCalculator()
        )
        .padding()
    }
}