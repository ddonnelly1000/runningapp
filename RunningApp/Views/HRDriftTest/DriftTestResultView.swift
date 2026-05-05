import SwiftUI

// Standalone result view — also accessible from RunDetailView via HRDriftResultCard.
// This view is used when navigating directly to a saved drift test result.
struct DriftTestResultView: View {
    let result: HRDriftResult
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Pass/fail badge
                    VStack(spacing: 8) {
                        Image(systemName: result.belowThreshold
                              ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(result.belowThreshold ? .green : .orange)

                        Text(result.belowThreshold ? "Below Aerobic Threshold" : "Above Aerobic Threshold")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top)

                    HRDriftResultCard(result: result)
                        .padding(.horizontal)

                    // Guidance text
                    VStack(alignment: .leading, spacing: 8) {
                        Text("What this means")
                            .font(.headline)
                        Text(result.belowThreshold
                             ? "A drift below 5% indicates your cardiovascular system was in a steady aerobic state. This pace is sustainable for long runs and builds your aerobic base."
                             : "A drift above 5% means your body was producing more lactate than it could clear at this effort. Reduce your pace by 15–30 sec per mile and retest.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            }
            .navigationTitle("Test Result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
