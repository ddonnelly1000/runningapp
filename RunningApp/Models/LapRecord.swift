import Foundation
import SwiftData

@Model
final class LapRecord {
    var id: UUID
    var lapNumber: Int
    var startTime: Date
    var endTime: Date?
    var distance: Double        // meters
    var duration: TimeInterval
    var avgHeartRate: Double?
    var avgPace: Double         // sec/mile
    var avgCadence: Double?     // SPM

    init(lapNumber: Int, startTime: Date, endTime: Date?, distance: Double,
         duration: TimeInterval, avgHeartRate: Double?, avgPace: Double, avgCadence: Double?) {
        self.id = UUID()
        self.lapNumber = lapNumber
        self.startTime = startTime
        self.endTime = endTime
        self.distance = distance
        self.duration = duration
        self.avgHeartRate = avgHeartRate
        self.avgPace = avgPace
        self.avgCadence = avgCadence
    }
}
