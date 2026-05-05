import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var currentLocation: CLLocation?
    @Published var locationPoints: [CLLocation] = []
    @Published var totalDistance: Double = 0  // meters, running total

    private var lastLocation: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5          // meters between updates
        manager.activityType = .fitness
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        authorizationStatus = manager.authorizationStatus
    }

    func requestPermission() {
        manager.requestAlwaysAuthorization()
    }

    func startTracking() {
        locationPoints = []
        totalDistance = 0
        lastLocation = nil
        manager.startUpdatingLocation()
    }

    func stopTracking() {
        manager.stopUpdatingLocation()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }

        // Discard noisy readings
        guard loc.horizontalAccuracy >= 0, loc.horizontalAccuracy <= 20 else { return }

        currentLocation = loc

        if let last = lastLocation {
            let timeDelta = loc.timestamp.timeIntervalSince(last.timestamp)
            let delta = loc.distance(from: last)
            // Sanity check: ignore implausible speed jumps (> 50 m/s ≈ 112 mph)
            if timeDelta > 0, (delta / timeDelta) < 50 {
                totalDistance += delta
            }
        }
        lastLocation = loc
        locationPoints.append(loc)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Non-fatal; location will resume on next valid fix
    }
}
