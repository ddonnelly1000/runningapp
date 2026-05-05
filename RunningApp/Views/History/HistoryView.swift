import SwiftUI
import SwiftData

struct HistoryView: View {
    @EnvironmentObject var appSettings: AppSettings
    @EnvironmentObject var dataStore: DataStore
    @Query(sort: \RunRecord.startDate, order: .reverse) private var runs: [RunRecord]

    var body: some View {
        NavigationStack {
            Group {
                if runs.isEmpty {
                    ContentUnavailableView(
                        "No Runs Yet",
                        systemImage: "figure.run.circle",
                        description: Text("Complete a run to see it here.")
                    )
                } else {
                    List {
                        ForEach(runs) { run in
                            NavigationLink(destination: RunDetailView(run: run)) {
                                RunRowView(run: run)
                            }
                        }
                        .onDelete(perform: deleteRuns)
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                if !runs.isEmpty {
                    EditButton()
                }
            }
        }
    }

    private func deleteRuns(at offsets: IndexSet) {
        for offset in offsets {
            let run = runs[offset]
            try? dataStore.delete(run)
        }
    }
}
