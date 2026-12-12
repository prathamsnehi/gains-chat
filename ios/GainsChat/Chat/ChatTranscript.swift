import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    var suggest: (String) -> Void

    var body: some View {
        if chat.messages.isEmpty {
            VStack(spacing: 16) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("Log a top set")
                    .font(.title2.bold())
                Text("Type a set, or log the one already filled in.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                HStack(spacing: 8) {
                    suggestion("bp 185 5")
                    suggestion("How is bench trending?")
                }
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 18) {
                        ForEach(chat.messages) { message in
                            ChatMessageRow(message: message, training: training, chat: chat).id(message.id)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }.padding()
                }
                .onAppear { proxy.scrollTo("bottom", anchor: .bottom) }
                .onChange(of: chat.messages.last) { _ in proxy.scrollTo("bottom", anchor: .bottom) }
                .scrollDismissesKeyboard(.interactively)
            }
        }
    }

    private func suggestion(_ text: String) -> some View {
        Button(text) { suggest(text) }
            .buttonStyle(.plain)
            .font(.subheadline)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
            .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
