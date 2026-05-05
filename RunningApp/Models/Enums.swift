import Foundation

enum RunType: String, Codable {
    case normal
    case hrDriftTest
}

enum SplitTrigger: String, Codable {
    case auto
    case manual
}

enum RunState {
    case idle
    case running
    case paused
    case completed
}

enum DistanceUnit: String, CaseIterable, Codable {
    case miles
    case kilometers

    var metersPerUnit: Double {
        switch self {
        case .miles: return 1609.344
        case .kilometers: return 1000.0
        }
    }

    var abbreviation: String {
        switch self {
        case .miles: return "mi"
        case .kilometers: return "km"
        }
    }

    var displayName: String {
        switch self {
        case .miles: return "Miles"
        case .kilometers: return "Kilometers"
        }
    }
}
