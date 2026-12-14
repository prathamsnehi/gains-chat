import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    var prefill: ((String) -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var arrivedID: String?
    @State private var liftingID: String?
    @State private var inFlight = false
    @State private var visibleStart: Int?
    @State private var needsInitialScroll: Bool
    @State private var initialContentSize: CGSize = .zero
    @Namespace private var viewportSpace
    @Namespace private var transcriptEnd

    private let liftThreshold: CGFloat = 0.65
    private let inset = AppMetrics.inset
    private let liftDuration = 0.42

    init(chat: ChatStore, training: TrainingStore, prefill: ((String) -> Void)? = nil) {
        self.chat = chat
        self.training = training
        self.prefill = prefill
        _arrivedID = State(initialValue: chat.messages.last { $0.role == .user }?.id)
        _needsInitialScroll = State(initialValue: !chat.messages.isEmpty)
    }

    var body: some View {
        let messages = chat.messages
        let start = messages.lastIndex { $0.role == .user } ?? messages.endIndex
        let historyEnd = min(visibleStart ?? start, start)
        let turn = messages[start...]
        let prompt = turn.first
        let sending = prompt?.id != arrivedID
        let measuring = sending && liftingID != prompt?.id

        GeometryReader { viewport in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            rows(messages[..<historyEnd], in: messages)
                        }
                        if let prompt {
                            // Keep recent exchanges together so lazy height estimates can't move
                            // the visible conversation as each new message arrives.
                            VStack(alignment: .leading, spacing: 0) {
                                rows(messages[historyEnd..<start], in: messages)
                                if start > 0 {
                                    if !Calendar.current.isDate(messages[start - 1].createdAt, inSameDayAs: prompt.createdAt) {
                                        dayDivider(for: prompt.createdAt)
                                    } else {
                                        Color.clear.frame(height: 8)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 12) {
                                    SentMessageBubble(text: prompt.text)
                                        .opacity(sending ? 0 : 1)
                                        .scaleEffect(sending && !reduceMotion ? 0.94 : 1, anchor: .bottomTrailing)
                                        .onGeometryChange(for: CGRect?.self) { [viewportSpace] geometry in
                                            measuring ? geometry.frame(in: .named(viewportSpace)) : nil
                                        } action: { frame in
                                            guard let frame, arrivedID != prompt.id else { return }
                                            place(prompt.id, at: start, frame: frame, height: viewport.size.height)
                                        }
                                    replies(turn.dropFirst(), sending: sending)
                                        .opacity(sending ? 0 : 1)
                                        .offset(y: sending ? 8 : 0)
                                        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: sending)
                                }
                                .padding(.vertical, inset)
                                .id(prompt.id)
                            }
                            .frame(minHeight: visibleStart == nil ? nil : viewport.size.height, alignment: .top)
                        }
                        Color.clear
                            .frame(height: 1)
                            .id(transcriptEnd)
                    }
                    .padding(.horizontal, inset)
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
                        if needsInitialScroll { initialContentSize = size }
                    }
                }
                .coordinateSpace(name: viewportSpace)
                .scrollDismissesKeyboard(.interactively)
                .overlay {
                    if messages.isEmpty { welcome }
                    if let prompt, liftingID == prompt.id, !reduceMotion {
                        // Animate in viewport coordinates, independent of the length of the previous reply.
                        SentMessageBubble(text: prompt.text)
                            .opacity(inFlight ? 1 : 0)
                            .animation(.easeOut(duration: 0.08), value: inFlight)
                            .scaleEffect(inFlight ? 1 : 0.86, anchor: .trailing)
                            .frame(maxHeight: .infinity, alignment: inFlight ? .top : .bottom)
                            .padding(inset)
                            .clipped()
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                            .transition(.identity)
                    }
                }
                .task(id: liftingID) {
                    guard let liftingID else { return }
                    await present(liftingID, using: proxy)
                }
                .task(id: initialContentSize) {
                    guard needsInitialScroll, initialContentSize.height > 0 else { return }
                    proxy.scrollTo(transcriptEnd, anchor: .bottom)
                    // On launch, the lazy history can revise its height after the first scroll.
                    try? await Task.sleep(for: .milliseconds(150))
                    if !Task.isCancelled { needsInitialScroll = false }
                }
                .onChange(of: messages.last?.id) { _ in
                    needsInitialScroll = false
                    if messages.isEmpty { visibleStart = nil }
                    guard let last = messages.last, case .form = last.attachment else { return }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }

            }
        }
    }

    private struct RowItem: Identifiable {
        let message: ChatMessage
        let dayChanged: Bool
        let topPadding: CGFloat
        var id: String { message.id }
    }

    private func rowItems(for slice: ArraySlice<ChatMessage>, in all: [ChatMessage]) -> [RowItem] {
        slice.indices.map { index in
            let message = all[index]
            let previous = index > all.startIndex ? all[index - 1] : nil
            let dayChanged = previous.map { !Calendar.current.isDate($0.createdAt, inSameDayAs: message.createdAt) } ?? false
            let topPadding: CGFloat
            if index == all.startIndex {
                topPadding = inset
            } else if dayChanged {
                topPadding = 12
            } else if message.role == .user {
                topPadding = 24
            } else {
                topPadding = 12
            }
            return RowItem(message: message, dayChanged: dayChanged, topPadding: topPadding)
        }
    }

    private func rows(_ slice: ArraySlice<ChatMessage>, in all: [ChatMessage]) -> some View {
        ForEach(rowItems(for: slice, in: all)) { item in
            VStack(alignment: .leading, spacing: 0) {
                if item.dayChanged {
                    dayDivider(for: item.message.createdAt)
                }
                ChatMessageRow(
                    message: item.message,
                    training: training,
                    chat: chat,
                    revealReady: true,
                    isLatestTurn: false
                )
                .padding(.top, item.topPadding)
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

    private func place(_ id: String, at index: Int, frame: CGRect, height: CGFloat) {
        let occupied = max(0, frame.minY - inset)
        if occupied > 0 && (occupied >= height * liftThreshold || frame.maxY > height - inset) {
            inFlight = false
            visibleStart = index
            liftingID = id
        } else {
            liftingID = nil
            inFlight = false
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { arrivedID = id }
        }
    }

    private func present(_ id: String, using proxy: ScrollViewProxy) async {
        guard !reduceMotion else {
            proxy.scrollTo(id, anchor: .top)
            arrivedID = id
            inFlight = false
            liftingID = nil
            return
        }

        let lift = Animation.timingCurve(0.28, 0.68, 0.20, 1, duration: liftDuration)
        let move = {
            inFlight = true
            proxy.scrollTo(id, anchor: .top)
        }
        let finish = {
            guard liftingID == id else { return }
            arrivedID = id
            inFlight = false
            liftingID = nil
        }

        if #available(iOS 17, *) {
            withAnimation(lift, completionCriteria: .logicallyComplete, move, completion: finish)
        } else {
            withAnimation(lift, move)
            try? await Task.sleep(for: .seconds(liftDuration))
            if !Task.isCancelled { finish() }
        }
    }

    private func replies(_ messages: ArraySlice<ChatMessage>, sending: Bool) -> some View {
        let streamingText = messages.last.map { $0.attachment == nil && !$0.text.isEmpty } ?? false
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(messages) { message in
                ChatMessageRow(
                    message: message,
                    training: training,
                    chat: chat,
                    revealReady: !sending,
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
