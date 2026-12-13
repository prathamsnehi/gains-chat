import SwiftUI

struct ChatView: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    var openSidebar: () -> Void
    @State private var draft = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ChatTranscript(chat: chat, training: training, prefill: { draft = $0 })
                .background(LinearGradient(colors: [AppPalette.accent.opacity(0.08), AppPalette.canvas],
                                           startPoint: .topTrailing, endPoint: .center))
                .navigationTitle("Chat")
                .toolbar { SidebarButton(action: openSidebar) }
                .navigationBarTitleDisplayMode(.inline)
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 8) {
                        if let message = chat.error {
                            errorBanner(message)
                                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        }
                        ComposerBar(
                            text: $draft,
                            busy: chat.activity != nil,
                            add: chat.openForm,
                            send: submit,
                            stop: chat.stop
                        )
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                    .background(alignment: .bottom) {
                        LinearGradient(
                            colors: [AppPalette.canvas.opacity(0), AppPalette.canvas.opacity(0.82), AppPalette.canvas],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea(edges: .bottom)
                        .allowsHitTesting(false)
                    }
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: chat.error)
                }
                .task(id: chat.error) {
                    guard let message = chat.error else { return }
                    Haptics.notification(.warning)
                    try? await Task.sleep(for: .seconds(4))
                    guard !Task.isCancelled, chat.error == message else { return }
                    chat.error = nil
                }
        }
    }

    private func errorBanner(_ message: String) -> some View {
        let shape = RoundedRectangle(cornerRadius: AppMetrics.compactRadius, style: .continuous)
        return Button {
            chat.error = nil
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.subheadline)
                    .foregroundStyle(AppPalette.negative)
                    .accessibilityHidden(true)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(AppPalette.surface, in: shape)
            .overlay {
                shape
                    .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
        }
        .buttonStyle(TactileButtonStyle())
        .accessibilityLabel("\(message). Dismiss")
    }

    private func submit() {
        let submitted = draft
        draft = ""
        chat.send(submitted)
    }
}
