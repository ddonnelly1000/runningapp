import Foundation
import SwiftData

class DataStore: ObservableObject {
    let container: ModelContainer

    init() {
        let schema = Schema([
            RunRecord.self,
            SplitRecord.self,
            LapRecord.self,
            LocationPoint.self,
            HRReading.self,
            HRDriftResult.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    @MainActor
    func save(_ run: RunRecord) throws {
        let context = container.mainContext
        context.insert(run)
        try context.save()
    }

    @MainActor
    func delete(_ run: RunRecord) throws {
        let context = container.mainContext
        context.delete(run)
        try context.save()
    }
}
