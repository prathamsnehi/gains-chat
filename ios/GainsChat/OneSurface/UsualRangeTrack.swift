import SwiftUI

struct UsualRangeTrack: View {
    var position: Double
    var tone: ProgressMark.Tone

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let bandWidth = width * (SessionMark.bandEnd - SessionMark.bandStart)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(Color.primary.opacity(0.14))
                        .frame(width: max(bandWidth, 0))
                        .offset(x: width * SessionMark.bandStart)
                    Circle()
                        .fill(tint)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(Color(uiColor: .systemBackground), lineWidth: 2))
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
        if position > SessionMark.bandEnd { return "Above the usual range" }
        if position < SessionMark.bandStart { return "Under the usual range" }
        return "Inside the usual range"
    }

    private var tint: Color {
        switch tone {
        case .above: Color.orange
        case .inside: Color.green
        case .under: Color.red
        }
    }
}
