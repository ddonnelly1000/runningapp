import SwiftUI

// Minimal UI for the drift test — reduces distraction so the runner
// focuses on maintaining constant effort, not watching metrics.
struct DriftTestActiveView: View {
    @EnvironmentObject var runSession: RunSession
    @EnvironmentObject var heartRateManager: HeartRateManager
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var healthKitManager: HealthKitManager

    @State private var completedRun: RunRecord?
    @State private var showResult = false

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                // Elapsed time (large)
                VStack(spacing: 4) {
                    Text("Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(Formatters.duration(runSession.elapsedTime))
                        .font(.system(size: 64, weight: .bold, design: .monospaced))
                }

                // Heart rate (prominent)
                VStack(spacing: 4) {
                    Text("Heart Rate")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text(Formatters.heartRate(heartRateManager.heartRate))
                            .font(.system(size: 80, weight: .bold, design: .monospaced))
                            .foregroundStyle(heartRateManager.heartRate > 0 ? .red : .secondary)
                        Text("bpm")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }

                // Half-way indicator
                if runSession.elapsedTime > 0 {
                    Text(halfwayMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Spacer()

                // Controls
                HStack(spacing: 24) {
                    switch runSession.runState {
                    case .running:
                        ControlButton(label: "Pause", icon: "pause.fill", color: .orange) {
                            runSession.pauseRun()
                        }
                    case .paused:
                        ControlButton(label: "Resume", icon: "play.fill", color: .green) {
                            runSession.resumeRun()
                        }
                        ControlButton(label: "Stop", icon: "stop.fill", color: .red) {
                            let record = runSession.stopRun()
                            completedRun = record
                            Task {
                                try? await Task.sleep(nanoseconds: 100_000_000)
                                showResult = true
                            }
                        }
                    default:
                        EmptyView()
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .fullScreenCover(isPresented: $showResult, onDismiss: {
            runSession.resetForNewRun()
        }) {
            if let run = completedRun {
                RunSummaryView(run: run)
            }
        }
    }

    // Encouragement once past halfway
    private var halfwayMessage: String {
        let totalReading = runSession.elapsedTime
        guard let start = runSession.runState == .completed ? nil : Optional(totalReading) else { return "" }
        // Simple progress indicator — show nothing until at least 5 minutes in
        guard totalReading >= 300 else { return "Maintain a steady effort." }
        return "Stay relaxed — keep your effort constant."
    }
}
