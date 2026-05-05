import SwiftUI

struct RunControlBar: View {
    @EnvironmentObject var runSession: RunSession
    var onRunCompleted: (RunRecord) -> Void

    var body: some View {
        HStack(spacing: 20) {
            switch runSession.runState {
            case .running:
                ControlButton(label: "Pause", icon: "pause.fill", color: .orange) {
                    runSession.pauseRun()
                }

            case .paused:
                ControlButton(label: "Resume", icon: "play.fill", color: .green) {
                    runSession.resumeRun()
                }
                ControlButton(label: "Lap", icon: "flag.fill", color: .blue) {
                    runSession.recordLap()
                }
                ControlButton(label: "Stop", icon: "stop.fill", color: .red) {
                    let record = runSession.stopRun()
                    onRunCompleted(record)
                }

            default:
                EmptyView()
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 24)
        .background(.ultraThinMaterial)
    }
}

struct ControlButton: View {
    let label: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 60, height: 60)
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(color)
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(color)
            }
        }
        .buttonStyle(.plain)
    }
}
