import SwiftUI

struct ChartRangePicker: View {
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var namespace
    @Binding var selection: ChartRange
    var populatedRanges: Set<ChartRange>? = nil

    var body: some View {
        if size.isAccessibilitySize {
            ScrollView(.horizontal) { controls }
                .scrollIndicators(.hidden)
        } else {
            controls
        }
    }

    private var controls: some View {
        HStack(spacing: 2) {
            ForEach(ChartRange.allCases) { range in
                let selected = selection == range
                let hasData = populatedRanges?.contains(range) ?? true
                Button {
                    guard selection != range else { return }
                    Haptics.selection()
                    selection = range
                } label: {
                    Text(range.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .fixedSize(horizontal: size.isAccessibilitySize, vertical: false)
                        .foregroundStyle(selected ? AppPalette.accent : Color.secondary)
                        .opacity(!selected && !hasData ? 0.42 : 1)
                        .frame(maxWidth: size.isAccessibilitySize ? nil : .infinity, minHeight: 38)
                        .padding(.horizontal, size.isAccessibilitySize ? 12 : 3)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(AppPalette.surface)
                                    .overlay(Capsule().strokeBorder(AppPalette.hairline, lineWidth: 0.5))
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                    .matchedGeometryEffect(id: "selectedRange", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityHint(range.accessibilityName)
            }
        }
        .padding(3)
        .background(AppPalette.controlFill, in: Capsule())
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.88), value: selection)
    }
}
