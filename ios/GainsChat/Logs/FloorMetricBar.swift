import SwiftUI

struct FloorMetricBar: View {
    @Binding var metric: FloorMetric

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FloorMetric.allCases) { item in
                    FloorMetricChip(
                        title: item.title,
                        selected: metric == item,
                        accessibilityID: "metric.\(item.rawValue)",
                        choose: { metric = item }
                    )
                }
            }
        }
    }
}
