import SwiftUI

struct MetricTileView: View {
    let label: String
    let value: String
    let unit: String
    var highlight: Bool = false

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            Text(value)
                .font(.title2.monospacedDigit())
                .fontWeight(.bold)
                .foregroundStyle(highlight ? .red : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if !unit.isEmpty {
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .background(Color(.systemBackground).opacity(0.85))
        .cornerRadius(10)
    }
}
