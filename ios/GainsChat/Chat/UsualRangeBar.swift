import SwiftUI

struct UsualRangeBar: View {
    var position: Double
    var tone: SetAnalysis.Tone

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let bandWidth = width * (SetAnalysis.bandEnd - SetAnalysis.bandStart)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(Color.primary.opacity(0.14))
                        .frame(width: max(bandWidth, 0))
                        .offset(x: width * SetAnalysis.bandStart)
                    Circle()
                        .fill(tint)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(AppPalette.surface, lineWidth: 2))
                        .offset(x: min(max(0, width * position - 8), max(0, width - 16)))
                }
            }
            .frame(height: 18)
            .accessibilityHidden(true)
            Text("Usual range")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Usual range")
        .accessibilityValue(placement)
        .accessibilityIdentifier("usualRange")
    }

    private var placement: String {
        if position > SetAnalysis.bandEnd { return "Above the usual range" }
        if position < SetAnalysis.bandStart { return "Under the usual range" }
        return "Inside the usual range"
    }

    private var tint: Color {
        switch tone {
        case .above: .orange
        case .inside: .green
        case .under: .red
        }
    }
}
