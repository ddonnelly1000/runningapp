import Foundation
import SwiftData

@Model
final class HRDriftResult {
    var firstHalfAvgHR: Double
    var secondHalfAvgHR: Double
    var driftPercentage: Double
    var estimatedAeT: Double?
    var belowThreshold: Bool

    init(firstHalfAvgHR: Double, secondHalfAvgHR: Double, driftPercentage: Double,
         estimatedAeT: Double?, belowThreshold: Bool) {
        self.firstHalfAvgHR = firstHalfAvgHR
        self.secondHalfAvgHR = secondHalfAvgHR
        self.driftPercentage = driftPercentage
        self.estimatedAeT = estimatedAeT
        self.belowThreshold = belowThreshold
    }
}
