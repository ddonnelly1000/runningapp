import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var heartRateManager: HeartRateManager
    @EnvironmentObject var healthKitManager: HealthKitManager

    var body: some View {
        NavigationStack {
            Form {
                // Distance unit
                Section("Display Units") {
                    Picker("Distance", selection: $appSettings.distanceUnit) {
                        ForEach(DistanceUnit.allCases, id: \.self) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // Default split distance
                Section("Default Split Distance") {
                    HStack {
                        Text("Split every")
                        Spacer()
                        Stepper(
                            "\(appSettings.splitDistanceDisplay, specifier: "%.1f") \(appSettings.distanceUnit.abbreviation)",
                            value: Binding(
                                get: { appSettings.splitDistanceDisplay },
                                set: { appSettings.splitDistanceDisplay = $0 }
                            ),
                            in: 0.1...10.0,
                            step: 0.1
                        )
                    }
                    Text("This default is used when starting a run. You can override it per-run.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Polar H10 pairing
                Section("Heart Rate Monitor") {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Polar H10")
                                .font(.subheadline)
                            Text(heartRateManager.connectionState.displayName)
                                .font(.caption)
                                .foregroundStyle(
                                    heartRateManager.connectionState.isConnected ? .green : .secondary
                                )
                        }
                        Spacer()
                        if heartRateManager.connectionState.isConnected {
                            Image(systemName: "heart.fill")
                                .foregroundStyle(.red)
                        }
                    }

                    Button {
                        heartRateManager.startScanning()
                    } label: {
                        Label("Scan for Device", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    .disabled(heartRateManager.isScanning)

                    Button(role: .destructive) {
                        heartRateManager.forgetDevice()
                    } label: {
                        Label("Forget Device", systemImage: "trash")
                    }
                }

                // HealthKit
                Section("Apple Health") {
                    HStack {
                        Text("HealthKit")
                        Spacer()
                        Text(healthKitManager.isAuthorized ? "Authorized" : "Not authorized")
                            .font(.caption)
                            .foregroundStyle(healthKitManager.isAuthorized ? .green : .secondary)
                    }
                    if !healthKitManager.isAuthorized {
                        Button {
                            healthKitManager.requestAuthorization()
                        } label: {
                            Label("Grant Access", systemImage: "heart.text.square")
                        }
                    }
                }

                // About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
