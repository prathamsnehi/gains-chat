import SwiftUI

struct EmptyStateView: View {
    var title: String
    var systemImage: String
    var message: String
    var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if pulse, !reduceMotion {
                AsciiPulseView(style: .ambient, reduceMotion: false)
                    .frame(width: 160, height: 120)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if #available(iOS 17, *) {
                ContentUnavailableView(title, systemImage: systemImage, description: Text(message))
            } else {
                VStack {
                    Image(systemName: systemImage)
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text(title)
                        .font(.title2)
                        .bold()
                    Text(message)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
    }
}

#Preview {
    EmptyStateView(title: "No history yet", systemImage: "clock", message: "Sets you log in Chat show up here.")
}
