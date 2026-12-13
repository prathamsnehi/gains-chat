import SwiftUI

struct EmptyStateView<Actions: View>: View {
    var title: String
    var systemImage: String
    var message: String
    var pulse = false
    @ViewBuilder var actions: () -> Actions
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isSectionActive) private var isSectionActive

    init(title: String, systemImage: String, message: String, pulse: Bool = false,
         @ViewBuilder actions: @escaping () -> Actions) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.pulse = pulse
        self.actions = actions
    }

    var body: some View {
        if #available(iOS 17, *) {
            ContentUnavailableView {
                VStack(spacing: 10) {
                    symbol
                    Text(title)
                }
            } description: {
                Text(message)
                    .frame(maxWidth: 300)
            } actions: {
                actions()
            }
        } else {
            VStack(spacing: 10) {
                symbol
                Text(title)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 300)
                actions()
                    .padding(.top, 6)
            }
            .padding(.horizontal, AppMetrics.inset)
            .padding(.vertical, 24)
        }
    }

    private var symbol: some View {
        ZStack {
            if pulse, !reduceMotion, !reduceTransparency, isSectionActive {
                AsciiPulseView(style: .ambient, reduceMotion: false)
                    .frame(width: 132, height: 92)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            Image(systemName: systemImage)
                .font(.system(size: 38, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
        }
        .frame(height: 76)
    }
}

extension EmptyStateView where Actions == EmptyView {
    init(title: String, systemImage: String, message: String, pulse: Bool = false) {
        self.init(title: title, systemImage: systemImage, message: message, pulse: pulse) {
            EmptyView()
        }
    }
}

#Preview {
    EmptyStateView(title: "No history yet", systemImage: "clock", message: "Sets you log in Chat show up here.", pulse: true)
}
