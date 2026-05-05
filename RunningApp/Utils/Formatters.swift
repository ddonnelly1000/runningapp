import Foundation

enum Formatters {
    /// Format pace as "M:SS" (e.g. "8:30") given seconds-per-mile and display unit.
    /// For km, converts internally: secPerMile → secPerKm.
    static func pace(secPerMile: Double, unit: DistanceUnit) -> String {
        guard secPerMile.isFinite, secPerMile > 0 else { return "--:--" }
        let secPerUnit: Double
        switch unit {
        case .miles:      secPerUnit = secPerMile
        case .kilometers: secPerUnit = secPerMile * 1609.344 / 1000.0
        }
        let total = Int(secPerUnit)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    /// Format a TimeInterval as "H:MM:SS" or "MM:SS".
    static func duration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }

    /// Format meters to display unit with 2 decimal places (e.g. "3.14").
    static func distance(_ meters: Double, unit: DistanceUnit) -> String {
        let value = meters / unit.metersPerUnit
        return String(format: "%.2f", value)
    }

    /// Format a heart rate integer; returns "--" if zero.
    static func heartRate(_ bpm: Int) -> String {
        bpm > 0 ? "\(bpm)" : "--"
    }

    /// Format cadence SPM as integer; returns "--" if zero.
    static func cadence(_ spm: Double) -> String {
        spm > 0 ? "\(Int(spm))" : "--"
    }

    /// Format a drift percentage with one decimal place.
    static func driftPercent(_ value: Double) -> String {
        String(format: "%.1f%%", value)
    }

    /// Format a date as a short readable string (e.g. "Mon, May 5 · 8:30 AM").
    static func runDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "EEE, MMM d · h:mm a"
        return df.string(from: date)
    }
}
