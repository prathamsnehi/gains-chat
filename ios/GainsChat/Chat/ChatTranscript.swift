import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    @ObservedObject var variation: VariationStore

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    DayRule(title: "Today")
                    CoachCardView(variation: variation).id("coach")
                    if variation.coach.phase == .confirmed, let session = variation.openSession {
                        SessionThreadCard(session: session)
                    }
                    TrendSentence(
                        comparison: variation.comparison(exercise: "Bench Press", window: .week),
                        identifier: "trendSentence.chat"
                    )
                    .id("trendSentence.chat")
                    ForEach(chat.messages) { message in
                        ChatMessageRow(message: message, training: training, chat: chat).id(message.id)
                    }
                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding()
            }
            .onAppear { proxy.scrollTo("coach", anchor: .top) }
            .onChange(of: chat.messages.last) { _ in proxy.scrollTo("bottom", anchor: .bottom) }
            .onChange(of: variation.coach.phase) { _ in
                if variation.coach.phase == .confirmed {
                    proxy.scrollTo("trendSentence.chat", anchor: .bottom)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
}
