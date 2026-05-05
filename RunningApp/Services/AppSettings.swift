import Foundation
import Combine

class AppSettings: ObservableObject {
    @Published var distanceUnit: DistanceUnit {
        didSet { UserDefaults.standard.set(distanceUnit.rawValue, forKey: Keys.distanceUnit) }
    }

    @Published var splitDistance: Double {  // stored in meters
        didSet { UserDefaults.standard.set(splitDistance, forKey: Keys.splitDistance) }
    }

    // Split distance expressed in the current display unit (for UI binding)
    var splitDistanceDisplay: Double {
        get { splitDistance / distanceUnit.metersPerUnit }
        set { splitDistance = newValue * distanceUnit.metersPerUnit }
    }

    private enum Keys {
        static let distanceUnit = "distanceUnit"
        static let splitDistance = "splitDistance"
    }

    init() {
        let rawUnit = UserDefaults.standard.string(forKey: Keys.distanceUnit) ?? DistanceUnit.miles.rawValue
        distanceUnit = DistanceUnit(rawValue: rawUnit) ?? .miles

        let stored = UserDefaults.standard.double(forKey: Keys.splitDistance)
        splitDistance = stored > 0 ? stored : 1609.344  // default 1 mile
    }
}
