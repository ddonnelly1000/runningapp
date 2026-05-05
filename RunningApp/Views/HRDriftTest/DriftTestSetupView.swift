import SwiftUI

struct DriftTestSetupView: View {
    @EnvironmentObject var runSession: RunSession
    @Environment(\.dismiss) private var dismiss

    @State private var targetMinutes: Double = 60

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How it works")
                            .font(.headline)
                        Text("Run at a constant perceived effort. The app compares your average heart rate from the first half vs the second half. If the drift is under 5%, your pace was at or below your aerobic threshold (AeT).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Test Duration") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Duration")
                            Spacer()
                            Text("\(Int(targetMinutes)) min")
                                .fontWeight(.semibold)
                                .foregroundStyle(.blue)
                        }
                        Slider(value: $targetMinutes, in: 20...120, step: 5)
                        HStack {
                            Text("20 min").font(.caption2).foregroundStyle(.secondary)
                            Spacer()
                            Text("120 min").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Tips") {
                    Label("Run on flat terrain if possible", systemImage: "arrow.forward")
                        .font(.caption)
                    Label("Maintain a constant perceived effort throughout", systemImage: "dial.medium")
                        .font(.caption)
                    Label("Stop the test early if you feel too uncomfortable", systemImage: "hand.raised")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
            .navigationTitle("HR Drift Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        runSession.startRun(type: .hrDriftTest)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
