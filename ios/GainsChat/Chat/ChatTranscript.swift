import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if chat.messages.isEmpty {
            VStack(spacing: 10) {
                ZStack {
                    if !reduceMotion {
                        AsciiPulseView(style: .ambient, reduceMotion: false)
                            .frame(width: 140, height: 96)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    Image(systemName: "figure.strengthtraining.traditional").font(.largeTitle).foregroundStyle(.secondary)
                }
                Text("Log a top set").font(.title2.bold())
                Text("Try “bp 155 5” or ask about your progress.").font(.subheadline).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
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
                .onChange(of: chat.analysisScrollToken) { _ in proxy.scrollTo("bottom", anchor: .bottom) }
                .scrollDismissesKeyboard(.interactively)
            }
        }
    }
}
