import Foundation
import SwiftData

@Model
final class HRReading {
    var heartRate: Int
    var timestamp: Date
    // SwiftData cannot store [Double] directly; serialize as JSON string
    var rrIntervalsJSON: String?

    var rrIntervals: [Double]? {
        get {
            guard let json = rrIntervalsJSON,
                  let data = json.data(using: .utf8),
                  let arr = try? JSONDecoder().decode([Double].self, from: data)
            else { return nil }
            return arr
        }
        set {
            guard let arr = newValue,
                  let data = try? JSONEncoder().encode(arr),
                  let json = String(data: data, encoding: .utf8)
            else { rrIntervalsJSON = nil; return }
            rrIntervalsJSON = json
        }
    }

    init(heartRate: Int, timestamp: Date, rrIntervals: [Double]? = nil) {
        self.heartRate = heartRate
        self.timestamp = timestamp
        if let arr = rrIntervals,
           let data = try? JSONEncoder().encode(arr),
           let json = String(data: data, encoding: .utf8) {
            self.rrIntervalsJSON = json
        }
    }
}
