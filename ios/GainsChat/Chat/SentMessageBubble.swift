import SwiftUI

struct SentMessageBubble: View {
    let text: String
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppMetrics.bubbleRadius, style: .continuous)
        HStack(spacing: 0) {
            Spacer(minLength: typeSize.isAccessibilitySize ? 0 : 40)
            Text(text)
                .font(.body)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background {
                    shape.fill(LinearGradient(
                        colors: [Color(red: 0.10, green: 0.45, blue: 0.91), Color(red: 0.12, green: 0.32, blue: 0.81)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .overlay { shape.fill(.black.opacity(contrast == .increased ? 0.22 : 0)) }
                    .overlay {
                        shape.strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.06), .clear],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: 1
                        )
                    }
                    .shadow(color: AppPalette.accent.opacity(0.20), radius: 8, y: 4)
                    .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                }
                .contentShape(.contextMenuPreview, shape)
                .contextMenu {
                    Button("Copy", systemImage: "doc.on.doc") {
                        UIPasteboard.general.string = text
                    }
                }
        }
    }
}
