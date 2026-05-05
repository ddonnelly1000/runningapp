import SwiftUI
import CoreLocation

struct RunSummaryView: View {
    let run: RunRecord
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var healthKitManager: HealthKitManager
    @EnvironmentObject var appSettings: AppSettings
    @State private var saved = false

    private var routeLocations: [CLLocation] {
        run.locationPoints.map {
            CLLocation(coordinate: .init(latitude: $0.latitude, longitude: $0.longitude),
                       altitude: $0.altitude,
                       horizontalAccuracy: 10,
                       verticalAccuracy: 5,
                       course: 0,
                       speed: $0.speed,
                       timestamp: $0.timestamp)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Route map
                    RunMapView(locationPoints: routeLocations)
                        .frame(height: 220)
                        .cornerRadius(14)
                        .padding(.horizontal)

                    // Top-line stats
                    SummaryStatsGrid(run: run)
                        .padding(.horizontal)

                    // Splits table
                    if !run.splits.isEmpty {
                        SplitTableView(splits: run.splits, title: "Splits")
                            .padding(.horizontal)
                    }

                    // Laps table
                    if !run.laps.isEmpty {
                        LapTableView(laps: run.laps)
                            .padding(.horizontal)
                    }

                    // HR Drift result (drift test only)
                    if let drift = run.hrDriftResult {
                        HRDriftResultCard(result: drift)
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle(run.runType == .hrDriftTest ? "Drift Test" : "Run Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard") { dismiss() }
                        .foregroundStyle(.red)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveRun()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(saved)
                }
            }
        }
        .onAppear { saveRun() }   // auto-save when summary appears
    }

    private func saveRun() {
        guard !saved else { return }
        saved = true
        Task { @MainActor in
            try? dataStore.save(run)
            healthKitManager.saveRun(run,
                                     hrReadings: run.heartRateReadings,
                                     routeLocations: routeLocations)
        }
    }
}

// MARK: - SummaryStatsGrid

struct SummaryStatsGrid: View {
    @EnvironmentObject var appSettings: AppSettings
    let run: RunRecord

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
            spacing: 10
        ) {
            StatCell(label: "Distance",
                     value: Formatters.distance(run.totalDistance, unit: appSettings.distanceUnit),
                     unit: appSettings.distanceUnit.abbreviation)
            StatCell(label: "Time",
                     value: Formatters.duration(run.totalDuration),
                     unit: "")
            if let pace = run.avgPace {
                StatCell(label: "Avg Pace",
                         value: Formatters.pace(secPerMile: pace, unit: appSettings.distanceUnit),
                         unit: "/\(appSettings.distanceUnit.abbreviation)")
            }
            if let hr = run.avgHeartRate {
                StatCell(label: "Avg HR", value: "\(Int(hr))", unit: "bpm")
            }
            if let cad = run.avgCadence {
                StatCell(label: "Avg Cadence", value: "\(Int(cad))", unit: "spm")
            }
            StatCell(label: "Splits", value: "\(run.splits.count)", unit: "")
            if !run.laps.isEmpty {
                StatCell(label: "Laps", value: "\(run.laps.count)", unit: "")
            }
        }
    }
}

struct StatCell: View {
    let label: String
    let value: String
    let unit: String

    var body: some View {
        VStack(spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary).textCase(.uppercase)
            Text(value).font(.title3.monospacedDigit()).fontWeight(.semibold)
            if !unit.isEmpty {
                Text(unit).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
    }
}

// MARK: - SplitTableView

struct SplitTableView: View {
    @EnvironmentObject var appSettings: AppSettings
    let splits: [SplitRecord]
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ForEach(splits) { split in
                HStack {
                    Text("\(split.splitNumber)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 24, alignment: .leading)
                    Image(systemName: split.triggerType == .auto ? "bolt" : "hand.tap")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(Formatters.duration(split.duration))
                        .font(.caption.monospacedDigit())
                    Text(Formatters.pace(secPerMile: split.avgPace, unit: appSettings.distanceUnit))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.blue)
                        .frame(width: 44, alignment: .trailing)
                    if let hr = split.avgHeartRate {
                        Text("\(Int(hr))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.red)
                            .frame(width: 32, alignment: .trailing)
                    }
                }
                .padding(.vertical, 4)
                Divider()
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - LapTableView

struct LapTableView: View {
    @EnvironmentObject var appSettings: AppSettings
    let laps: [LapRecord]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Laps").font(.headline)
            ForEach(laps) { lap in
                HStack {
                    Text("Lap \(lap.lapNumber)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 50, alignment: .leading)
                    Spacer()
                    Text(Formatters.distance(lap.distance, unit: appSettings.distanceUnit)
                         + " \(appSettings.distanceUnit.abbreviation)")
                        .font(.caption.monospacedDigit())
                    Text(Formatters.duration(lap.duration))
                        .font(.caption.monospacedDigit())
                        .frame(width: 50, alignment: .trailing)
                    Text(Formatters.pace(secPerMile: lap.avgPace, unit: appSettings.distanceUnit))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.blue)
                        .frame(width: 44, alignment: .trailing)
                    if let hr = lap.avgHeartRate {
                        Text("\(Int(hr))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.red)
                            .frame(width: 32, alignment: .trailing)
                    }
                }
                .padding(.vertical, 4)
                Divider()
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - HRDriftResultCard (shared by summary + detail view)

struct HRDriftResultCard: View {
    let result: HRDriftResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HR Drift Analysis").font(.headline)

            HStack(spacing: 0) {
                VStack {
                    Text("First Half").font(.caption).foregroundStyle(.secondary)
                    Text("\(Int(result.firstHalfAvgHR)) bpm")
                        .font(.title3.monospacedDigit()).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                VStack {
                    Text("Second Half").font(.caption).foregroundStyle(.secondary)
                    Text("\(Int(result.secondHalfAvgHR)) bpm")
                        .font(.title3.monospacedDigit()).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
            }

            HStack {
                Label(
                    String(format: "Drift: %.1f%%", result.driftPercentage),
                    systemImage: result.belowThreshold ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
                )
                .foregroundStyle(result.belowThreshold ? .green : .orange)
                .fontWeight(.semibold)
            }

            if let aet = result.estimatedAeT {
                Text("Estimated Aerobic Threshold: \(Int(aet)) bpm")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            Text(result.belowThreshold
                 ? "Your effort was at or below your aerobic threshold. This is an ideal steady-state training pace."
                 : "Drift exceeded 5% — your effort was above the aerobic threshold. Try a slower pace for the next test.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}
