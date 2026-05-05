import Foundation
import SwiftData

@Model
final class SplitRecord {
    var id: UUID
    var splitNumber: Int
    var distance: Double        // meters
    var duration: TimeInterval
    var avgHeartRate: Double?
    var avgPace: Double         // sec/mile
    var avgCadence: Double?     // SPM
    var triggerType: SplitTrigger

    init(splitNumber: Int, distance: Double, duration: TimeInterval,
         avgHeartRate: Double?, avgPace: Double, avgCadence: Double?,
         triggerType: SplitTrigger) {
        self.id = UUID()
        self.splitNumber = splitNumber
        self.distance = distance
        self.duration = duration
        self.avgHeartRate = avgHeartRate
        self.avgPace = avgPace
        self.avgCadence = avgCadence
        self.triggerType = triggerType
    }
}
