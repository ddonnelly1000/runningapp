import SwiftUI
import CoreLocation

struct ActiveRunView: View {
    @EnvironmentObject var runSession: RunSession
    @EnvironmentObject var heartRateManager: HeartRateManager
    @EnvironmentObject var locationManager: LocationManager
    @EnvironmentObject var cadenceManager: CadenceManager
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var healthKitManager: HealthKitManager

    @State private var completedRun: RunRecord?
    @State private var showSummary = false

    var body: some View {
        ZStack(alignment: .bottom) {
            // Full-screen map
            RunMapView(locationPoints: locationManager.locationPoints)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Status bar: HR monitor connection
                HStack {
                    Circle()
                        .fill(heartRateManager.connectionState.isConnected ? .green : .orange)
                        .frame(width: 8, height: 8)
                    Text(heartRateManager.connectionState.isConnected
                         ? "Polar H10 connected"
                         : heartRateManager.connectionState.displayName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if runSession.runState == .paused {
                        Text("PAUSED")
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.15))
                            .cornerRadius(4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial)

                // Metric tiles (3-column grid)
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 8
                ) {
                    MetricTileView(
                        label: "Heart Rate",
                        value: Formatters.heartRate(heartRateManager.heartRate),
                        unit: "bpm",
                        highlight: heartRateManager.heartRate > 0
                    )
                    MetricTileView(
                        label: "Pace",
                        value: paceDisplay,
                        unit: "/\(appSettings.distanceUnit.abbreviation)"
                    )
                    MetricTileView(
                        label: "Cadence",
                        value: Formatters.cadence(cadenceManager.currentCadenceSPM),
                        unit: "spm"
                    )
                    MetricTileView(
                        label: "Distance",
                        value: Formatters.distance(locationManager.totalDistance, unit: appSettings.distanceUnit),
                        unit: appSettings.distanceUnit.abbreviation
                    )
                    MetricTileView(
                        label: "Time",
                        value: Formatters.duration(runSession.elapsedTime),
                        unit: ""
                    )
                    MetricTileView(
                        label: "Split",
                        value: Formatters.distance(runSession.currentSplitElapsed, unit: appSettings.distanceUnit),
                        unit: appSettings.distanceUnit.abbreviation
                    )
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)

                // Recent splits list (fixed height)
                SplitListView(
                    splits: runSession.completedSplits,
                    laps: runSession.completedLaps
                )
                .frame(maxHeight: 140)

                // Run controls
                RunControlBar { record in
                    completedRun = record
                    Task {
                        try? await Task.sleep(nanoseconds: 100_000_000)  // let state settle
                        showSummary = true
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .fullScreenCover(isPresented: $showSummary, onDismiss: {
            runSession.resetForNewRun()
        }) {
            if let run = completedRun {
                RunSummaryView(run: run)
            }
        }
    }

    private var paceDisplay: String {
        guard locationManager.totalDistance > 10, runSession.elapsedTime > 0 else { return "--:--" }
        let secPerMile = runSession.elapsedTime / (locationManager.totalDistance / 1609.344)
        return Formatters.pace(secPerMile: secPerMile, unit: appSettings.distanceUnit)
    }
}
