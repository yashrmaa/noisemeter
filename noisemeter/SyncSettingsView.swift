import SwiftUI
import Foundation

struct SyncSettingsView: View {
    @StateObject private var syncManager = MetadataSyncManager.shared
    @State private var syncConsent = UserDefaults.standard.bool(forKey: "MetadataSyncConsent")
    @State private var showSyncDetails = false
    
    var body: some View {
        NavigationView {
            List {
                // Sync Status Section
                Section {
                    HStack {
                        syncStatusIcon
                        VStack(alignment: .leading, spacing: 4) {
                            Text(syncStatusText)
                                .font(.headline)
                            Text(syncStatusDescription)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if syncManager.syncStatus == .syncing {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Sync Status")
                }
                
                // Community Contribution Section
                Section {
                    Toggle("Contribute to Community Map", isOn: $syncConsent)
                        .onChange(of: syncConsent) { _, newValue in
                            syncManager.setUserSyncConsent(newValue)
                            UserDefaults.standard.set(newValue, forKey: "MetadataSyncConsent")
                        }
                    
                    if syncConsent {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Help build India's first noise pollution map")
                                .font(.subheadline)
                                .foregroundColor(.primary)
                            
                            Text("• Anonymous noise level data only\n• GPS rounded to ~100m accuracy\n• No audio or personal information\n• Helps identify dangerous noise zones")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("Community Data")
                } footer: {
                    if syncConsent {
                        Text("Your contribution helps create safer, quieter communities for everyone.")
                    } else {
                        Text("Enable to help build community noise maps while protecting your privacy.")
                    }
                }
                
                // Sync Statistics Section
                Section {
                    let stats = syncManager.getSyncStats()
                    
                    HStack {
                        Label("Total Records", systemImage: "doc.text")
                        Spacer()
                        Text("\(stats.totalRecords)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("Synced", systemImage: "checkmark.circle")
                        Spacer()
                        Text("\(stats.syncedRecords)")
                            .foregroundColor(.green)
                    }
                    
                    HStack {
                        Label("Pending Sync", systemImage: "clock")
                        Spacer()
                        Text("\(stats.pendingSync)")
                            .foregroundColor(stats.pendingSync > 0 ? .orange : .secondary)
                    }
                    
                    HStack {
                        Label("Success Rate", systemImage: "chart.line.uptrend.xyaxis")
                        Spacer()
                        Text(String(format: "%.1f%%", stats.syncSuccessRate * 100))
                            .foregroundColor(.secondary)
                    }
                    
                    if let lastSync = stats.lastSyncDate {
                        HStack {
                            Label("Last Sync", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            Text(formatDate(lastSync))
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("Statistics")
                }
                
                // Manual Sync Section
                Section {
                    Button(action: {
                        syncManager.forceSyncNow()
                    }) {
                        HStack {
                            Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            if syncManager.isOnline {
                                Image(systemName: "wifi")
                                    .foregroundColor(.green)
                            } else {
                                Image(systemName: "wifi.slash")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    .disabled(!syncManager.isOnline || !syncConsent || syncManager.syncStatus == .syncing)
                    
                    Button("Show Sync Details", action: {
                        showSyncDetails = true
                    })
                    
                } header: {
                    Text("Manual Control")
                } footer: {
                    if !syncManager.isOnline {
                        Text("Offline - sync will resume when internet is available")
                    } else if !syncConsent {
                        Text("Enable community contribution to sync data")
                    }
                }
                
                // Privacy Section
                Section {
                    NavigationLink("What Data is Shared?") {
                        DataPrivacyView()
                    }
                    
                    NavigationLink("How Privacy is Protected") {
                        PrivacyProtectionView()
                    }
                    
                    Button("Verify No Audio Storage", action: verifyPrivacy)
                        .foregroundColor(.blue)
                    
                } header: {
                    Text("Privacy & Security")
                }
                
                // Data Management Section  
                Section {
                    Button("Clean Up Old Data (30+ days)", action: {
                        syncManager.clearSyncedData(olderThan: 30)
                    })
                    .foregroundColor(.orange)
                    
                    Button("Export My Data", action: exportData)
                        .foregroundColor(.blue)
                        
                } header: {
                    Text("Data Management")
                } footer: {
                    Text("Old synced records are automatically cleaned up to save storage space.")
                }
            }
            .navigationTitle("Data Sync")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showSyncDetails) {
                SyncDetailsView()
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var syncStatusIcon: some View {
        Group {
            switch syncManager.syncStatus {
            case .idle:
                Image(systemName: "pause.circle")
                    .foregroundColor(.secondary)
            case .syncing:
                Image(systemName: "arrow.triangle.2.circlepath")
                    .foregroundColor(.blue)
            case .success:
                Image(systemName: "checkmark.circle")
                    .foregroundColor(.green)
            case .error:
                Image(systemName: "exclamationmark.triangle")
                    .foregroundColor(.red)
            case .offline:
                Image(systemName: "wifi.slash")
                    .foregroundColor(.orange)
            }
        }
        .font(.title2)
    }
    
    private var syncStatusText: String {
        switch syncManager.syncStatus {
        case .idle:
            return "Ready to Sync"
        case .syncing:
            return "Syncing..."
        case .success(let count):
            return "Sync Complete"
        case .error:
            return "Sync Error"
        case .offline:
            return "Offline"
        }
    }
    
    private var syncStatusDescription: String {
        switch syncManager.syncStatus {
        case .idle:
            return syncConsent ? "Waiting for data to sync" : "Community contribution disabled"
        case .syncing:
            return "Uploading anonymous metadata"
        case .success(let count):
            return "\(count) records synced successfully"
        case .error(let message):
            return message
        case .offline:
            return "No internet connection"
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    private func verifyPrivacy() {
        // This would call the privacy verification from AudioEngine
        print("Verifying no audio storage...")
    }
    
    private func exportData() {
        // Export user's data in JSON format
        print("Exporting user data...")
    }
}

// MARK: - Supporting Views

struct SyncDetailsView: View {
    @StateObject private var syncManager = MetadataSyncManager.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                
                Text("Sync Process")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    syncStep("1. Collect Metadata", "Sound levels, health impacts, location", .green)
                    syncStep("2. Privacy Protection", "Add noise, round GPS, remove identifiers", .blue)  
                    syncStep("3. Anonymous Upload", "Send to secure servers with encryption", .orange)
                    syncStep("4. Community Benefit", "Build noise maps, help policy makers", .purple)
                }
                
                Divider()
                
                Text("What Gets Synced")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 4) {
                    dataItem("✅ Sound levels (dB)", .green)
                    dataItem("✅ Health impact calculations", .green)
                    dataItem("✅ Approximate location (~100m)", .green)
                    dataItem("✅ Noise source type", .green)
                    dataItem("✅ Device accuracy info", .green)
                    
                    dataItem("❌ Audio recordings", .red)
                    dataItem("❌ Exact GPS coordinates", .red)
                    dataItem("❌ Personal information", .red)
                    dataItem("❌ User identification", .red)
                }
                
                Spacer()
                
                Text("All data is anonymous and helps create India's first comprehensive noise pollution map.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                
            }
            .padding()
            .navigationTitle("Sync Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
    
    private func syncStep(_ title: String, _ description: String, _ color: Color) -> some View {
        HStack(alignment: .top) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private func dataItem(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.caption)
            .foregroundColor(color)
    }
}

struct DataPrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("What Data is Shared?")
                    .font(.title2)
                    .fontWeight(.bold)
                
                privacySectionView(
                    title: "Noise Measurements",
                    items: [
                        "Sound level in decibels (dB)",
                        "Duration of measurement",
                        "Estimated noise source (traffic, loudspeaker, etc.)",
                        "Device accuracy information"
                    ],
                    color: .blue
                )
                
                privacySectionView(
                    title: "Health Impact Data", 
                    items: [
                        "Hearing damage risk percentage",
                        "Cardiovascular risk increase", 
                        "Life expectancy impact",
                        "Stress level category"
                    ],
                    color: .red
                )
                
                privacySectionView(
                    title: "Location Information",
                    items: [
                        "GPS coordinates (rounded to ~100m accuracy)",
                        "General area type (residential, commercial, etc.)",
                        "City name only",
                        "Sensitive area type (school, hospital, etc.)"
                    ],
                    color: .orange
                )
                
                privacySectionView(
                    title: "Device Context",
                    items: [
                        "iPhone model category (not exact model)",
                        "iOS version category",
                        "App version",
                        "Calibration accuracy level"
                    ],
                    color: .green
                )
                
                Text("NEVER Shared")
                    .font(.headline)
                    .foregroundColor(.red)
                
                privacySectionView(
                    title: "Complete Privacy Protection",
                    items: [
                        "❌ Audio recordings or voice data",
                        "❌ Exact GPS coordinates or addresses", 
                        "❌ Personal information or user ID",
                        "❌ Conversations or private sounds",
                        "❌ Any identifiable information"
                    ],
                    color: .red
                )
                
            }
            .padding()
        }
        .navigationTitle("Data Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func privacySectionView(title: String, items: [String], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(color)
            
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top) {
                    Text("•")
                        .foregroundColor(color)
                    Text(item)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
            }
        }
    }
}

struct PrivacyProtectionView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("How Privacy is Protected")
                    .font(.title2)
                    .fontWeight(.bold)
                
                protectionFeature(
                    icon: "shield.checkered",
                    title: "Differential Privacy",
                    description: "Mathematical noise is added to location data to prevent individual identification while preserving overall patterns.",
                    color: .blue
                )
                
                protectionFeature(
                    icon: "location.slash",
                    title: "Location Rounding", 
                    description: "GPS coordinates are rounded to minimum 100m accuracy. Your exact address is never transmitted.",
                    color: .orange
                )
                
                protectionFeature(
                    icon: "clock",
                    title: "Automatic Deletion",
                    description: "Community data expires after 30 days. Local data can be deleted by you anytime.",
                    color: .green
                )
                
                protectionFeature(
                    icon: "person.slash",
                    title: "No User Tracking",
                    description: "No user IDs, account linking, or cross-session tracking. Each data point is completely anonymous.",
                    color: .purple
                )
                
                protectionFeature(
                    icon: "lock.shield",
                    title: "Encryption in Transit",
                    description: "All data sent to servers uses end-to-end encryption and secure HTTPS connections.",
                    color: .red
                )
                
                protectionFeature(
                    icon: "hand.raised",
                    title: "Your Control",
                    description: "Disable syncing anytime. Export your data. Delete everything. You have complete control.",
                    color: .indigo
                )
                
                Text("Technical Verification")
                    .font(.headline)
                    .padding(.top)
                
                Text("The app's privacy-first design can be independently verified through code audits and by checking your device storage - you'll find zero audio files anywhere.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
        .navigationTitle("Privacy Protection")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func protectionFeature(icon: String, title: String, description: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct SyncSettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SyncSettingsView()
    }
}