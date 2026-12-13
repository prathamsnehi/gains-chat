import SwiftUI
import GainsCore

struct LoggedSetBlock: View {
    var messageID: String
    var set: LiftRecord
    @ObservedObject var training: TrainingStore
    @ObservedObject var chat: ChatStore
    var busy: Bool
    var startsHidden: Bool
    var edit: () -> Void
    var undo: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var analysisVisible: Bool

    init(
        messageID: String,
        set: LiftRecord,
        training: TrainingStore,
        chat: ChatStore,
        busy: Bool,
        startsHidden: Bool,
        edit: @escaping () -> Void,
        undo: @escaping () -> Void
    ) {
        self.messageID = messageID
        self.set = set
        self.training = training
        self.chat = chat
        self.busy = busy
        self.startsHidden = startsHidden
        self.edit = edit
        self.undo = undo
        _analysisVisible = State(initialValue: !startsHidden)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LoggedSetCard(
                set: set,
                messageID: messageID,
                training: training,
                chat: chat,
                busy: busy,
                edit: edit,
                undo: undo,
                onRevealFinished: { showAnalysis() }
            )
            if analysisVisible {
                SetAnalysisCard(analysis: analysis)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
            }
        }
    }

    private var analysis: SetAnalysis {
        SetAnalysisBuilder.make(
            set: set,
            history: training.history(set.exerciseID),
            unit: training.unit,
            formula: training.formula
        )
    }

    private func showAnalysis() {
        chat.settleAnalysis(messageID)
        guard !analysisVisible else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeOut(duration: 0.45)) {
            analysisVisible = true
        }
        let pause: Duration = reduceMotion ? .milliseconds(50) : .milliseconds(480)
        Task {
            try? await Task.sleep(for: pause)
            guard !Task.isCancelled else { return }
            chat.noteAnalysisVisible()
        }
    }
}
