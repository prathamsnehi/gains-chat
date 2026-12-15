import SwiftUI
import GainsCore

struct ChatMessageRow: View {
    let message: ChatMessage
    @ObservedObject var training: TrainingStore
    @ObservedObject var chat: ChatStore
    var revealReady: Bool = true
    var isLatestTurn: Bool = true
    @State private var editing: LiftRecord?
    @State private var showAllHistory = false

    private var isExerciseCompletion: Bool {
        if case .exercise = message.attachment { return true }
        return false
    }

    private var visibleText: String {
        let lines = message.text.components(separatedBy: "\n")
        return lines
            .filter { !$0.hasPrefix("Choice:") }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        if message.role == .user {
            SentMessageBubble(text: message.text)
        } else {
            let busy = chat.activity != nil
            let isRemovalPreview = message.attachment == .preview && message.action?.removesRecords() == true
            VStack(alignment: .leading, spacing: 10) {
                if !isExerciseCompletion, !isRemovalPreview, !visibleText.isEmpty {
                    formattedText(visibleText)
                        .lineSpacing(3)
                        .textSelection(.enabled)
                }
                switch message.attachment {
                case .record(let id, let before):
                    if let set = training.lifts.first(where: { $0.id == id }) {
                        LoggedSetCard(
                            messageID: message.id,
                            set: set,
                            isCorrection: before != nil,
                            analysis: training.analysis(for: set),
                            insight: message.insight,
                            chat: chat,
                            busy: busy,
                            revealReady: revealReady,
                            edit: { editing = set },
                            undo: { chat.undo(message) }
                        )
                    } else {
                        Text("This set is no longer in your log.").foregroundStyle(.secondary)
                    }
                case .preview:
                    if let action = message.action {
                        ChangePreview(action: action, training: training,
                                      active: isLatestTurn && !busy && chat.messages.last?.id == message.id,
                                      removalPrompt: isRemovalPreview && !visibleText.isEmpty ? visibleText : nil) {
                            chat.confirm(message.id, accept: $0)
                        }
                    }
                case .deleted, .receipt:
                    compactPillButton("Undo", systemImage: "arrow.uturn.backward", disabled: busy) {
                        Haptics.impact(.light)
                        chat.undo(message)
                    }
                case .form(let name, let bw):
                    InlineExerciseForm(name: name, factors: bw) { value, factors in
                        chat.completeForm(id: message.id, name: value, bodyweight: factors)
                    }
                case .history(let exercise, let ids):
                    let displayed = Set(ids)
                    let allSets = training.history(exercise).filter { displayed.contains($0.id) }
                    let visibleSets = showAllHistory ? allSets : Array(allSets.prefix(5))
                    let exerciseName = training.exercises.first { $0.id == exercise }?.name ?? "History"
                    VStack(alignment: .leading, spacing: AppMetrics.stack) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(exerciseName)
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 8)
                            Text("\(allSets.count) \(allSets.count == 1 ? "set" : "sets")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        SetHistoryTable(sets: visibleSets, training: training)
                        if allSets.count > 5 {
                            Button {
                                Haptics.selection()
                                withAnimation(.easeInOut(duration: 0.2)) { showAllHistory.toggle() }
                            } label: {
                                Text(showAllHistory ? "Show fewer sets" : "Show all \(allSets.count) sets")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppPalette.accent)
                                    .frame(minHeight: AppMetrics.minimumTap, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(TactileButtonStyle())
                        }
                    }
                case .progress(let exercise, let title):
                    let range = ChartRange.allCases.first { $0.title == title } ?? .oneMonth
                    let exerciseName = training.exercises.first { $0.id == exercise }?.name ?? "Progress"
                    let cardShape = RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                    VStack(alignment: .leading, spacing: AppMetrics.stack) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(exerciseName)
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 8)
                            Text(title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppPalette.accent)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(AppPalette.accentTint, in: Capsule())
                        }
                        ExerciseChartCard(range: .constant(range), points: training.points(exercise, range: range), showsRanges: false)
                    }
                    .padding(AppMetrics.inset)
                    .background(AppPalette.surface, in: cardShape)
                    .overlay {
                        cardShape
                            .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                            .allowsHitTesting(false)
                    }
                case .choices(let options):
                    let rowShape = RoundedRectangle(cornerRadius: AppMetrics.rowRadius, style: .continuous)
                    let interactive = isLatestTurn && !busy
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(options, id: \.self) { option in
                            Button {
                                Haptics.impact(.light, intensity: 0.7)
                                chat.send(option)
                            } label: {
                                HStack(spacing: 8) {
                                    Text(option)
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 8)
                                    Image(systemName: "chevron.right")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .accessibilityHidden(true)
                                }
                                .padding(.horizontal, 14)
                                .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
                                .background(AppPalette.surface, in: rowShape)
                                .overlay {
                                    rowShape
                                        .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                                        .allowsHitTesting(false)
                                }
                            }
                            .buttonStyle(TactileButtonStyle())
                            .disabled(!interactive)
                        }
                    }
                    .opacity(isLatestTurn ? 1 : 0.45)
                case .retry(let turn):
                    if chat.messages.last?.id == message.id {
                        compactPillButton("Retry", systemImage: "arrow.clockwise", disabled: busy) {
                            Haptics.impact(.light)
                            chat.retry(turn)
                        }
                    }
                case .exercise:
                    let badgeShape = RoundedRectangle(cornerRadius: AppMetrics.rowRadius, style: .continuous)
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppPalette.accent)
                            .accessibilityHidden(true)
                        Text(message.text.isEmpty ? "Exercise added" : message.text)
                            .font(.subheadline.weight(.medium))
                        Text("Added")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(AppPalette.surface, in: badgeShape)
                    .overlay {
                        badgeShape
                            .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                            .allowsHitTesting(false)
                    }
                    .accessibilityElement(children: .combine)
                case nil:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .sheet(item: $editing) { set in
                let factorsBodyweight = training.exercises.first { $0.id == set.exerciseID }?.factorsBodyweight ?? false
                LiftEditorSheet(
                    lift: set,
                    factorsBodyweight: factorsBodyweight,
                    displayUnit: training.unit,
                    formula: training.formula,
                    currentBodyweight: training.bodyweight
                ) {
                    try chat.edit($0, messageID: message.id)
                }
            }
        }
    }

    private func formattedText(_ text: String) -> Text {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        if let attributed = try? AttributedString(markdown: text, options: options) {
            return Text(attributed)
        }
        return Text(text)
    }

    private func compactPillButton(
        _ title: String,
        systemImage: String,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(AppPalette.surface, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                        .allowsHitTesting(false)
                }
        }
        .buttonStyle(TactileButtonStyle())
        .disabled(disabled)
        .opacity(disabled ? 0.45 : 1)
    }
}

private struct InlineExerciseForm: View {
    @State var name: String
    @State var factors: Bool
    var complete: (String?, Bool) -> Void
    @FocusState private var nameFocused: Bool

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        let cardShape = RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
        let fieldShape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            Text("Add exercise")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            TextField("Exercise name", text: $name)
                .focused($nameFocused)
                .submitLabel(.done)
                .onSubmit(submit)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppPalette.canvas, in: fieldShape)
                .overlay {
                    fieldShape
                        .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                        .allowsHitTesting(false)
                }
            Toggle("Factors in bodyweight", isOn: $factors)
            HStack {
                Button("Cancel") {
                    Haptics.selection()
                    complete(nil, false)
                }
                .foregroundStyle(.secondary)
                .frame(minHeight: AppMetrics.minimumTap)
                .buttonStyle(TactileButtonStyle())
                Spacer()
                Button("Save", action: submit)
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSave)
            }
        }
        .padding(AppMetrics.inset)
        .background(AppPalette.surface, in: cardShape)
        .overlay {
            cardShape
                .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                .allowsHitTesting(false)
        }
        .onAppear {
            if !canSave { nameFocused = true }
        }
    }

    private func submit() {
        guard canSave else { return }
        Haptics.notification(.success)
        complete(name, factors)
    }
}
