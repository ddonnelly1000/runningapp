import SwiftUI

struct SplitListView: View {
    @EnvironmentObject var appSettings: AppSettings
    let splits: [SplitRecord]
    let laps: [LapRecord]

    // Show splits and laps interleaved by number, most recent first
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if splits.isEmpty && laps.isEmpty {
                Text("Splits will appear here")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(splits.reversed()) { split in
                            SplitRowView(
                                label: "Split \(split.splitNumber)",
                                icon: split.triggerType == .auto ? "bolt.fill" : "hand.tap.fill",
                                distance: split.distance,
                                duration: split.duration,
                                pace: split.avgPace,
                                avgHR: split.avgHeartRate
                            )
                            Divider()
                        }
                        ForEach(laps.reversed()) { lap in
                            SplitRowView(
                                label: "Lap \(lap.lapNumber)",
                                icon: "flag.fill",
                                distance: lap.distance,
                                duration: lap.duration,
                                pace: lap.avgPace,
                                avgHR: lap.avgHeartRate
                            )
                            Divider()
                        }
                    }
                }
            }
        }
        .background(Color(.secondarySystemBackground).opacity(0.6))
    }
}

struct SplitRowView: View {
    @EnvironmentObject var appSettings: AppSettings
    let label: String
    let icon: String
    let distance: Double
    let duration: TimeInterval
    let pace: Double
    let avgHR: Double?

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
            Spacer()
            Text(Formatters.distance(distance, unit: appSettings.distanceUnit)
                 + " \(appSettings.distanceUnit.abbreviation)")
                .font(.caption.monospacedDigit())
            Text(Formatters.duration(duration))
                .font(.caption.monospacedDigit())
                .frame(width: 50, alignment: .trailing)
            Text(Formatters.pace(secPerMile: pace, unit: appSettings.distanceUnit))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.blue)
                .frame(width: 40, alignment: .trailing)
            if let hr = avgHR {
                Text("\(Int(hr))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.red)
                    .frame(width: 32, alignment: .trailing)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}
