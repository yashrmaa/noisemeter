import SwiftUI
import Foundation
import UIKit

struct ContentView: View {
    @StateObject private var audioEngine = AudioEngine()
    @StateObject private var healthCalculator = HealthCalculator()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var reportGenerator = ReportGenerator()
    @StateObject private var notificationManager = NotificationManager()
    
    // Advanced dB display smoothing
    @State private var displayedDecibels: Float = 0
    @State private var stableReadings: [Float] = []
    @State private var isStable = false
    
    var body: some View {
        NavigationView {
            GeometryReader { geometry in
                VStack(spacing: 0) {
                    // Scrollable content area that takes available space minus button area
                    ScrollView {
                        VStack(spacing: 20) {
                            // Top spacing to avoid navigation overlap
                            Spacer().frame(height: 20)
                            
                            // Main dB Display
                            VStack {
                                HStack {
                                    if audioEngine.permissionStatus == .granted {
                                        Text(formatDbReading(displayedDecibels))
                                            .font(.system(size: 72, weight: .bold))
                                            .foregroundColor(getDecibelColor(displayedDecibels))
                                            .animation(.easeInOut(duration: 0.6), value: displayedDecibels)
                                        
                                        // Stability indicator
                                        if isStable {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(.green)
                                                .font(.title3)
                                        } else {
                                            Image(systemName: "arrow.up.arrow.down.circle")
                                                .foregroundColor(.orange)
                                                .font(.title3)
                                                .opacity(0.6)
                                        }
                                    } else {
                                        Text("--")
                                            .font(.system(size: 72, weight: .bold))
                                            .foregroundColor(.secondary)
                                        
                                        Image(systemName: "mic.slash")
                                            .foregroundColor(.secondary)
                                            .font(.title2)
                                    }
                                }
                                
                                Text("dB SPL")
                                    .font(.title2)
                                    .foregroundColor(.secondary)
                                
                                Text(audioEngine.permissionStatus == .granted ? getNoiseStatus(displayedDecibels) : "MICROPHONE ACCESS NEEDED")
                                    .font(.headline)
                                    .foregroundColor(audioEngine.permissionStatus == .granted ? getDecibelColor(displayedDecibels) : .secondary)
                                    .textCase(.uppercase)
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(getDecibelColor(displayedDecibels).opacity(0.1))
                                    .stroke(getDecibelColor(displayedDecibels), lineWidth: 2)
                            )
                            
                            // Real-world Comparison
                            Text(audioEngine.permissionStatus == .granted ? getNoiseComparison(displayedDecibels) : "Grant microphone access to see noise level comparisons and health impacts")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            
                            // Health Impact Display - Use original reading for accurate health calculations
                            HealthImpactView(
                                dbLevel: audioEngine.currentDecibels,
                                exposureMinutes: audioEngine.exposureTime,
                                healthCalculator: healthCalculator
                            )
                            
                            // Extra bottom padding to ensure content doesn't get hidden behind buttons
                            Spacer().frame(height: 140)
                        }
                        .padding(.horizontal)
                    }
                    
                    // Spacer to push buttons to bottom
                    Spacer()
                    
                    // Fixed bottom control buttons with safe area respect
                    VStack(spacing: 12) {
                        HStack(spacing: 30) {
                    Button(action: shareReport) {
                        VStack {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 45))
                                .foregroundColor(.blue)
                            Text("Share")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .disabled(audioEngine.permissionStatus != .granted || audioEngine.currentDecibels < 40)
                    
                    Button(action: verifyPrivacy) {
                        VStack {
                            Image(systemName: "shield.checkered")
                                .font(.system(size: 45))
                                .foregroundColor(.green)
                            Text("Privacy")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    NavigationLink(destination: SyncSettingsView()) {
                        VStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 45))
                                .foregroundColor(.purple)
                            Text("Sync")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        
                        // Safe area bottom padding
                        Spacer().frame(height: max(geometry.safeAreaInsets.bottom, 20))
                    }
                    .background(Color(UIColor.systemBackground))
                    .cornerRadius(20, corners: [.topLeft, .topRight])
                    .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: -2)
                }
            }
        }
        .navigationTitle("NoiseMeter")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 4) {
                    if audioEngine.permissionStatus == .granted && audioEngine.isRecording {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                            .scaleEffect(1.0)
                            .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: audioEngine.isRecording)
                        
                        Text("LIVE")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                    }
                }
            }
        }
        .onAppear {
            audioEngine.requestMicrophonePermission()
            locationManager.requestLocationPermission()
            notificationManager.requestNotificationPermission()
        }
        .onChange(of: audioEngine.currentDecibels) { _, newValue in
            // Update health calculations when dB changes (use precise values)
            healthCalculator.calculateImpact(dbLevel: newValue, exposureMinutes: audioEngine.exposureTime)
            
            // Check for notification triggers
            notificationManager.checkNoiseLevel(newValue, exposureMinutes: audioEngine.exposureTime, healthImpact: healthCalculator.currentImpact)
            
            // Apply advanced display smoothing
            updateDisplayedDecibels(newValue)
        }
    }
    
    // MARK: - Advanced dB Display Logic
    
    private func updateDisplayedDecibels(_ newValue: Float) {
        // Add to stability tracking
        stableReadings.append(newValue)
        if stableReadings.count > 8 { // Track last 8 readings for stability
            stableReadings.removeFirst()
        }
        
        // Check if readings are stable (within 2dB range for more precision)
        if stableReadings.count >= 6 {
            let maxReading = stableReadings.max() ?? 0
            let minReading = stableReadings.min() ?? 0
            isStable = (maxReading - minReading) <= 2.0 // Tighter stability range
        }
        
        // Apply different smoothing based on stability
        if isStable {
            // When stable, show averaged and rounded value to nearest 1dB
            let average = stableReadings.reduce(0, +) / Float(stableReadings.count)
            let roundedValue = round(average) // Round to nearest 1dB
            
            withAnimation(.easeOut(duration: 1.0)) {
                displayedDecibels = roundedValue
            }
        } else {
            // When unstable, apply heavy smoothing but still show single values
            let exponentialWeight: Float = 0.1 // Even slower response for display
            let smoothedValue = displayedDecibels * (1 - exponentialWeight) + newValue * exponentialWeight
            
            withAnimation(.easeInOut(duration: 0.5)) {
                displayedDecibels = smoothedValue
            }
        }
    }
    
    private func formatDbReading(_ db: Float) -> String {
        // Always show single integer value - no ranges
        return "\(Int(round(db)))"
    }
    
    private func getDecibelColor(_ db: Float) -> Color {
        switch db {
        case 0..<60: return .green
        case 60..<75: return .yellow
        case 75..<90: return .orange
        case 90..<105: return .red
        default: return Color.purple
        }
    }
    
    private func getNoiseStatus(_ db: Float) -> String {
        if !isStable {
            return "Stabilizing..."
        }
        
        switch db {
        case 0..<50: return "Very Quiet"
        case 50..<60: return "Quiet"
        case 60..<70: return "Moderate"
        case 70..<80: return "Loud" 
        case 80..<90: return "Very Loud"
        case 90..<100: return "Dangerous"
        default: return "Extreme"
        }
    }
    
    private func getNoiseComparison(_ db: Float) -> String {
        switch db {
        case 0..<40: return "Quiet as a library"
        case 40..<50: return "Normal conversation"
        case 50..<60: return "Office environment"
        case 60..<70: return "Busy restaurant"
        case 70..<80: return "Heavy traffic"
        case 80..<90: return "City bus interior"
        case 90..<100: return "Louder than chainsaw"
        case 100..<110: return "Rock concert level"
        default: return "Jet engine at takeoff"
        }
    }
    
    
    private func shareReport() {
        guard let image = reportGenerator.generateShareableImage(
            dbLevel: audioEngine.currentDecibels,
            healthImpact: healthCalculator.currentImpact,
            location: getLocationString(),
            duration: TimeInterval(audioEngine.exposureTime * 60)
        ) else {
            print("Failed to generate report image")
            return
        }
        
        let activityVC = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        
        // Find the root view controller to present from
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController?.present(activityVC, animated: true)
        }
    }
    
    private func getLocationString() -> String {
        guard let location = locationManager.currentLocation else {
            return "Unknown Location"
        }
        
        // This would normally use reverse geocoding, but for now return a simple string
        return "Lat: \(String(format: "%.4f", location.coordinate.latitude)), Lng: \(String(format: "%.4f", location.coordinate.longitude))"
    }
    
    private func verifyPrivacy() {
        let verification = audioEngine.verifyNoAudioStorage()
        
        if verification.hasAudioFiles {
            // Show alert with found files
            let alertMessage = "⚠️ PRIVACY ISSUE: Found \(verification.foundFiles.count) audio files!\n\n" + verification.foundFiles.joined(separator: "\n")
            showPrivacyAlert(title: "Privacy Alert", message: alertMessage, isSuccess: false)
        } else {
            // Show success message
            showPrivacyAlert(title: "Privacy Verified ✅", message: "No audio files found on device. Your privacy is protected.", isSuccess: true)
        }
    }
    
    private func showPrivacyAlert(title: String, message: String, isSuccess: Bool) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController?.present(alert, animated: true)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

// Extension for corner radius on specific corners
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}