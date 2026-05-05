import Foundation
import SwiftData

@Model
final class LocationPoint {
    var latitude: Double
    var longitude: Double
    var altitude: Double
    var timestamp: Date
    var speed: Double  // m/s; -1 if unavailable from CLLocation

    init(latitude: Double, longitude: Double, altitude: Double, timestamp: Date, speed: Double) {
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.timestamp = timestamp
        self.speed = max(speed, 0)  // clamp -1 to 0
    }
}
