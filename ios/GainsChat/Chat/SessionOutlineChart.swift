import SwiftUI

struct SessionOutlineChart: View {
    var sessions: [SetAnalysis.Session]
    var unitLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("1RM · \(sessions.count) sessions")
                .font(.caption)
                .foregroundStyle(.secondary)
            TrendSparkline(values: sessions.map(\.estimatedMax), showsPrevious: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Estimated max, last \(sessions.count) sessions")
        .accessibilityValue(summary)
        .accessibilityIdentifier("sessionOutline")
    }

    private var summary: String {
        guard let first = sessions.first, let last = sessions.last else { return "No sets" }
        let start = ChartGeometry.number(first.estimatedMax)
        let end = ChartGeometry.number(last.estimatedMax)
        return "From \(start) \(unitLabel) to \(end) \(unitLabel)"
    }
}
