import SwiftUI

struct FloorChartSection: View {
    var snapshot: FloorSnapshot
    @Binding var metric: FloorMetric
    @Binding var range: ChartRange
    @Binding var selection: String?
    var unitLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            if let shown = snapshot.points.first(where: { $0.id == selection }) ?? snapshot.points.last {
                FloorReadout(
                    metric: metric,
                    point: shown,
                    sentence: snapshot.sentence(unitLabel: unitLabel),
                    delta: snapshot.delta,
                    unitLabel: unitLabel,
                    isSample: snapshot.isSample,
                    range: $range
                )
                FloorChart(points: snapshot.points, selection: $selection, unitLabel: unitLabel)
                FloorMetricBar(metric: $metric)
            }
        }
        .onChange(of: snapshot.points.map(\.id)) { ids in
            if let selection, !ids.contains(selection) { self.selection = nil }
        }
    }
}
