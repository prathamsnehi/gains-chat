import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore

    var body: some View {
        if chat.messages.isEmpty {
            VStack(alignment: .leading, spacing: 28) {
                sessionSummary
                VStack(alignment: .leading, spacing: 6) {
                    Text("Log a top set").font(.title3)
                    Text("Open an exercise. Weight and reps start from the last set.").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 18) {
                        sessionSummary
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

    @ViewBuilder
    private var sessionSummary: some View {
        if let session = GlanceSeries.session(from: training.lifts, unit: training.unit) {
            QuietSummaryView(session: session)
        }
    }
}
