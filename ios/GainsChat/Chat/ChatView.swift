import SwiftUI
import GainsCore

struct ChatView: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    var openSidebar: () -> Void
    @State private var draft = ""
    @State private var presentedUndo: ChatMessage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ChatTranscript(chat: chat, training: training, prefill: { draft = $0 })
                    .clipped()
                composer
            }
            .background(LinearGradient(colors: [AppPalette.accent.opacity(0.08), AppPalette.canvas],
                                       startPoint: .topTrailing, endPoint: .center))
            .navigationTitle("Chat")
            .toolbar { SidebarButton(action: openSidebar) }
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: chat.pendingUndo) { presentedUndo = $0 }
            .onChange(of: presentedUndo) { if $0 == nil { chat.cancelPendingUndo() } }
            .alert(presentedUndo?.action?.removesRecords(undo: true) == true ? "Remove this entry?" : "Undo this change?", isPresented: Binding(
                get: { presentedUndo != nil },
                set: { if !$0 { presentedUndo = nil } }
            ), presenting: presentedUndo) { message in
                let removesEntry = message.action?.removesRecords(undo: true) == true
                Button(removesEntry ? "Remove Entry" : "Undo Change", role: removesEntry ? .destructive : nil) {
                    chat.confirmPendingUndo(message.id)
                }
                Button("Cancel", role: .cancel) { chat.cancelPendingUndo() }
            } message: { message in
                switch message.action {
                case .log(let set, _, _):
                    Text("Removes \(set.exerciseName), \(set.weightText(in: set.unit)) × \(set.reps.formatted()), from \(WorkoutDay.label(set.performedAt, number: nil, year: true)).")
                case .bodyweight(let sample, _):
                    Text("Removes the \(sample.weight.formatted()) \(sample.unit.label) bodyweight reading from \(WorkoutDay.label(sample.recordedAt, number: nil, year: true)).")
                case .delete(let sets):
                    Text("Restores \(sets.count) \(sets.count == 1 ? "set" : "sets") to your workout log.")
                case .edit(let original, _):
                    Text("Restores \(original.exerciseName), \(original.weightText(in: original.unit)) × \(original.reps.formatted()), from \(WorkoutDay.label(original.performedAt, number: nil, year: true)).")
                default:
                    Text("This removes the saved entry from your log.")
                }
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

    private var composer: some View {
        VStack(spacing: 8) {
            if let message = chat.error {
                errorBanner(message)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
            ComposerBar(text: $draft, busy: chat.activity != nil, add: chat.openForm, send: submit, stop: chat.stop)
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(alignment: .bottom) {
            LinearGradient(colors: [AppPalette.canvas.opacity(0), AppPalette.canvas.opacity(0.82), AppPalette.canvas],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: chat.error)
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
