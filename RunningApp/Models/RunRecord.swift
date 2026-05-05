import Foundation
import SwiftData

@Model
final class RunRecord {
    var id: UUID
    var startDate: Date
    var endDate: Date?
    var totalDistance: Double       // meters
    var totalDuration: TimeInterval
    var avgHeartRate: Double?
    var avgPace: Double?            // sec/mile
    var avgCadence: Double?         // SPM
    var calories: Double?
    var runType: RunType
    var splitDistance: Double       // meters (the configured interval)

    @Relationship(deleteRule: .cascade) var locationPoints: [LocationPoint]
    @Relationship(deleteRule: .cascade) var heartRateReadings: [HRReading]
    @Relationship(deleteRule: .cascade) var splits: [SplitRecord]
    @Relationship(deleteRule: .cascade) var laps: [LapRecord]
    @Relationship(deleteRule: .cascade) var hrDriftResult: HRDriftResult?

    init(id: UUID = UUID(), startDate: Date, endDate: Date? = nil,
         totalDistance: Double = 0, totalDuration: TimeInterval = 0,
         avgHeartRate: Double? = nil, avgPace: Double? = nil,
         avgCadence: Double? = nil, calories: Double? = nil,
         runType: RunType = .normal, splitDistance: Double = 1609.344,
         locationPoints: [LocationPoint] = [], heartRateReadings: [HRReading] = [],
         splits: [SplitRecord] = [], laps: [LapRecord] = [],
         hrDriftResult: HRDriftResult? = nil) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.totalDistance = totalDistance
        self.totalDuration = totalDuration
        self.avgHeartRate = avgHeartRate
        self.avgPace = avgPace
        self.avgCadence = avgCadence
        self.calories = calories
        self.runType = runType
        self.splitDistance = splitDistance
        self.locationPoints = locationPoints
        self.heartRateReadings = heartRateReadings
        self.splits = splits
        self.laps = laps
        self.hrDriftResult = hrDriftResult
    }
}
