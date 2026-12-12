import SwiftUI

struct FloorRangeMenu: View {
    @Binding var range: ChartRange

    var body: some View {
        Menu {
            ForEach(ChartRange.allCases) { item in
                Button(item.menuTitle) { range = item }
            }
        } label: {
            HStack(spacing: 4) {
                Text(range.menuTitle)
                Image(systemName: "chevron.down")
                    .font(.subheadline.bold())
            }
            .font(.headline)
            .frame(minHeight: AppMetrics.minimumTap)
        }
        .accessibilityLabel("Range, \(range.menuTitle)")
    }
}
