import SwiftUI
import SwiftData

struct HomeView: View {
    @EnvironmentObject var runSession: RunSession
    @EnvironmentObject var heartRateManager: HeartRateManager
    @State private var showRunSetup = false
    @State private var showDriftSetup = false

    @Query(sort: \RunRecord.startDate, order: .reverse) private var recentRuns: [RunRecord]

    var body: some View {
        NavigationStack {
            List {
                // HR Monitor status
                Section {
                    HRDeviceStatusView()
                }

                // Action buttons
                Section {
                    Button {
                        showRunSetup = true
                    } label: {
                        Label("Start Run", systemImage: "figure.run")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        showDriftSetup = true
                    } label: {
                        Label("HR Drift Test", systemImage: "waveform.path.ecg")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Recent runs
                if !recentRuns.isEmpty {
                    Section("Recent Runs") {
                        ForEach(recentRuns.prefix(5)) { run in
                            NavigationLink(destination: RunDetailView(run: run)) {
                                RunRowView(run: run)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Running")
            .sheet(isPresented: $showRunSetup) {
                RunSetupSheet(runType: .normal)
            }
            .sheet(isPresented: $showDriftSetup) {
                DriftTestSetupView()
            }
        }
    }
}

// MARK: - HRDeviceStatusView

struct HRDeviceStatusView: View {
    @EnvironmentObject var heartRateManager: HeartRateManager

    var body: some View {
        HStack {
            Image(systemName: "heart.fill")
                .foregroundStyle(heartRateManager.connectionState.isConnected ? .red : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("Polar H10")
                    .font(.subheadline)
                Text(heartRateManager.connectionState.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if heartRateManager.connectionState.isConnected {
                Text("\(heartRateManager.heartRate) bpm")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - RunRowView

struct RunRowView: View {
    @EnvironmentObject var appSettings: AppSettings
    let run: RunRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(run.runType == .hrDriftTest ? "HR Drift Test" : "Run")
                    .font(.headline)
                Spacer()
                Text(Formatters.runDate(run.startDate))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 16) {
                Label(Formatters.distance(run.totalDistance, unit: appSettings.distanceUnit)
                      + " \(appSettings.distanceUnit.abbreviation)",
                      systemImage: "location")
                Label(Formatters.duration(run.totalDuration), systemImage: "clock")
                if let hr = run.avgHeartRate {
                    Label("\(Int(hr)) bpm", systemImage: "heart")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - RunSetupSheet

struct RunSetupSheet: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var runSession: RunSession
    @Environment(\.dismiss) private var dismiss

    let runType: RunType
    @State private var splitDisplayValue: Double = 1.0

    var body: some View {
        NavigationStack {
            Form {
                Section("Split Interval") {
                    HStack {
                        Text("Every")
                        Spacer()
                        Stepper(
                            "\(splitDisplayValue, specifier: "%.1f") \(appSettings.distanceUnit.abbreviation)",
                            value: $splitDisplayValue,
                            in: 0.1...10.0,
                            step: 0.1
                        )
                    }
                    Text("Auto-splits will fire every \(splitDisplayValue, specifier: "%.1f") \(appSettings.distanceUnit.abbreviation).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Distance Unit") {
                    Picker("Unit", selection: $appSettings.distanceUnit) {
                        ForEach(DistanceUnit.allCases, id: \.self) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Start Run")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        appSettings.splitDistance = splitDisplayValue * appSettings.distanceUnit.metersPerUnit
                        runSession.startRun(type: runType)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                splitDisplayValue = appSettings.splitDistanceDisplay
            }
        }
    }
}
