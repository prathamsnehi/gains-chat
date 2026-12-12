import SwiftUI

struct FloorEmptyChart: View {
    @Binding var range: ChartRange
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            ZStack {
                if !reduceMotion {
                    AsciiPulseView(style: .ambient, reduceMotion: false)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                VStack(spacing: 6) {
                    Text("Heaviest Weight")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("No top sets in this period")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 140)
            HStack {
                Spacer()
                FloorRangeMenu(range: $range)
            }
        }
    }
}
