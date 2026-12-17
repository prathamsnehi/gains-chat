import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    let training: TrainingStore
    let composerFocused: Bool
    var prefill: ((String) -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var needsInitialScroll: Bool
    @Namespace private var transcriptEnd

    private let inset = AppMetrics.inset

    init(chat: ChatStore, training: TrainingStore, composerFocused: Bool, prefill: ((String) -> Void)? = nil) {
        self.chat = chat
        self.composerFocused = composerFocused
        self.training = training
        self.prefill = prefill
        _needsInitialScroll = State(initialValue: !chat.messages.isEmpty)
    }

    var body: some View {
        let messages = chat.messages
        let start = messages.lastIndex { $0.role == .user } ?? messages.endIndex
        let turn = messages[start...]

        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        rows(messages[..<start], in: messages)
                    }
                    if let prompt = turn.first {
                        if start > 0 {
                            if !Calendar.current.isDate(messages[start - 1].createdAt, inSameDayAs: prompt.createdAt) {
                                dayDivider(for: prompt.createdAt)
                            } else {
                                Color.clear.frame(height: 8)
                            }
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            SentMessageBubble(text: prompt.text)
                            replies(turn.dropFirst())
                        }
                        .padding(.vertical, inset)
                        .id(prompt.id)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                    Color.clear.frame(height: 1).id(transcriptEnd)
                }
                .padding(.horizontal, inset)
                .background {
                    // Lazy history can revise its height on launch. Retry the bottom
                    // anchor locally without feeding each measurement through the transcript.
                    if needsInitialScroll {
                        GeometryReader { content in
                            Color.clear.task(id: content.size.height) {
                                guard content.size.height > 0, !Task.isCancelled else { return }
                                proxy.scrollTo(transcriptEnd, anchor: .bottom)
                                try? await Task.sleep(for: .milliseconds(150))
                                if !Task.isCancelled { needsInitialScroll = false }
                            }
                        }
                    }
                }
            }
            // Focus also covers hardware keyboards. Recheck the anchor after a software
            // keyboard changes the safe area, without following every interactive drag.
            .onChange(of: composerFocused) { focused in
                if focused { scrollToEnd(proxy, duration: 0.25) }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                if composerFocused { scrollToEnd(proxy, duration: 0.25) }
            }
            .scrollDismissesKeyboard(.interactively)
            .overlay { if messages.isEmpty { welcome } }
            .accessibilityIdentifier("chatTranscript")
            .onChange(of: messages.last?.id) { _ in
                scrollToEnd(proxy, duration: 0.28)
            }
        }
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy, duration: Double) {
        needsInitialScroll = false
        guard !chat.messages.isEmpty else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) {
            proxy.scrollTo(transcriptEnd, anchor: .bottom)
        }
    }

    private struct RowItem: Identifiable {
        let message: ChatMessage
        let index: Int
        var id: String { message.id }
    }

    private func rows(_ slice: ArraySlice<ChatMessage>, in all: [ChatMessage]) -> some View {
        // Keep stable IDs, but only compare dates when the lazy stack needs the row.
        let items = slice.indices.lazy.map { RowItem(message: all[$0], index: $0) }
        let busy = chat.activity != nil
        return ForEach(items) { item in
            let first = item.index == all.startIndex
            let dayChanged = !first && !Calendar.current.isDate(
                all[item.index - 1].createdAt, inSameDayAs: item.message.createdAt
            )
            let gap: CGFloat = item.message.role == .user && !dayChanged ? 24 : 12
            VStack(alignment: .leading, spacing: 0) {
                if dayChanged {
                    dayDivider(for: item.message.createdAt)
                }
                ChatMessageRow(
                    message: item.message,
                    training: training,
                    chat: chat,
                    busy: busy,
                    isLast: item.id == all.last?.id,
                    isLatestTurn: false
                )
                .padding(.top, first ? inset : gap)
            }
            .id(item.id)
        }
    }

    private func dayDivider(for date: Date) -> some View {
        let calendar = Calendar.current
        let label: String
        if calendar.isDateInToday(date) {
            label = "Today"
        } else if calendar.isDateInYesterday(date) {
            label = "Yesterday"
        } else if calendar.isDate(date, equalTo: .now, toGranularity: .year) {
            label = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        } else {
            label = date.formatted(.dateTime.month(.abbreviated).day().year())
        }
        return HStack(spacing: 10) {
            Rectangle()
                .fill(AppPalette.hairline)
                .frame(height: 0.5)
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize()
            Rectangle()
                .fill(AppPalette.hairline)
                .frame(height: 0.5)
        }
        .padding(.top, 20)
        .padding(.bottom, 4)
        .accessibilityAddTraits(.isHeader)
    }

    private func replies(_ messages: ArraySlice<ChatMessage>) -> some View {
        let streamingText = messages.last.map { $0.attachment == nil && !$0.text.isEmpty } ?? false
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(messages) { message in
                ChatMessageRow(
                    message: message,
                    training: training,
                    chat: chat,
                    busy: chat.activity != nil,
                    isLast: message.id == messages.last?.id,
                    isLatestTurn: true
                )
                .id(message.id)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
            }
            if let activity = chat.activity, !streamingText {
                ActivityStatusRow(text: activity)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: messages.last?.id)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: chat.activity)
    }

    private var welcome: some View {
        VStack(spacing: 12) {
            ZStack {
                if !reduceMotion {
                    AsciiPulseView(style: .ambient, reduceMotion: false)
                        .frame(width: 152, height: 104)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
            }
            Text("Log a top set")
                .font(.title2.bold())
            Text("Type shorthand like “bp 155 5” or ask about your training.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            VStack(spacing: 8) {
                starterChip("bp 155 5", systemImage: "dumbbell") {
                    if let prefill {
                        prefill("bp 155 5")
                    } else {
                        chat.send("bp 155 5")
                    }
                }
                starterChip("What was my last bench?", systemImage: "clock.arrow.circlepath") {
                    chat.send("What was my last bench?")
                }
                starterChip("Add an exercise", systemImage: "plus.circle") {
                    chat.openForm()
                }
            }
            .padding(.top, 8)
            .frame(maxWidth: 280)
        }
        .padding(.horizontal, AppMetrics.inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func starterChip(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: AppMetrics.rowRadius, style: .continuous)
        return Button {
            Haptics.selection()
            action()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppPalette.accent)
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
            .background(AppPalette.surface, in: shape)
            .overlay {
                shape
                    .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
        }
        .buttonStyle(TactileButtonStyle())
    }
}

private struct ActivityStatusRow: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dimmed = false

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(AppPalette.accent)
                .frame(width: 7, height: 7)
                .opacity(reduceMotion ? 0.8 : (dimmed ? 0.25 : 0.95))
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                dimmed = true
            }
        }
    }
}
