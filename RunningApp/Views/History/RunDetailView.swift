import SwiftUI
import CoreLocation

struct RunDetailView: View {
    let run: RunRecord
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirm = false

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
        ScrollView {
            VStack(spacing: 16) {
                // Map
                RunMapView(locationPoints: routeLocations)
                    .frame(height: 220)
                    .cornerRadius(14)
                    .padding(.horizontal)

                // Stats
                SummaryStatsGrid(run: run)
                    .padding(.horizontal)

                // Splits
                if !run.splits.isEmpty {
                    SplitTableView(splits: run.splits, title: "Splits")
                        .padding(.horizontal)
                }

                // Laps
                if !run.laps.isEmpty {
                    LapTableView(laps: run.laps)
                        .padding(.horizontal)
                }

                // HR Drift result
                if let drift = run.hrDriftResult {
                    HRDriftResultCard(result: drift)
                        .padding(.horizontal)
                }

                // Delete button
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete Run", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding(.horizontal)
                .padding(.bottom)
            }
            .padding(.vertical)
        }
        .navigationTitle(run.runType == .hrDriftTest ? "Drift Test" : "Run Detail")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this run?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                try? dataStore.delete(run)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
