import SwiftUI

struct ChatTranscript: View {
    @ObservedObject var chat: ChatStore
    @ObservedObject var training: TrainingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var arrivedID: String?
    @State private var liftingID: String?
    @State private var inFlight = false
    @State private var visibleStart: Int?
    @Namespace private var viewportSpace

    private let liftThreshold: CGFloat = 0.65
    private let inset = AppMetrics.inset
    private let liftDuration = 0.42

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
                            rows(messages[..<historyEnd])
                        }
                        if let prompt {
                            // Keep recent exchanges together so lazy height estimates can't move
                            // the visible conversation as each new message arrives.
                            VStack(alignment: .leading, spacing: 0) {
                                rows(messages[historyEnd..<start])
                                VStack(alignment: .leading, spacing: 20) {
                                    SentMessageBubble(text: prompt.text)
                                        .opacity(sending ? 0 : 1)
                                        .scaleEffect(sending && !reduceMotion ? 0.94 : 1, anchor: .bottomTrailing)
                                        .onGeometryChange(for: CGRect?.self) { [viewportSpace] geometry in
                                            measuring ? geometry.frame(in: .named(viewportSpace)) : nil
                                        } action: { frame in
                                            guard let frame, arrivedID != prompt.id else { return }
                                            place(prompt.id, at: start, frame: frame, height: viewport.size.height)
                                        }
                                    replies(turn.dropFirst())
                                        .opacity(sending ? 0 : 1)
                                        .offset(y: sending ? 8 : 0)
                                        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: sending)
                                }
                                .padding(.vertical, inset)
                                .id(prompt.id)
                            }
                            .frame(minHeight: visibleStart == nil ? nil : viewport.size.height, alignment: .top)
                        }
                    }
                    .padding(.horizontal, inset)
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
                .onAppear {
                    arrivedID = prompt?.id
                    if let last = messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
                .task(id: liftingID) {
                    guard let liftingID else { return }
                    await present(liftingID, using: proxy)
                }
                .onChange(of: messages.last?.id) { _ in
                    if messages.isEmpty { visibleStart = nil }
                    guard let last = messages.last, case .form = last.attachment else { return }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func rows(_ messages: ArraySlice<ChatMessage>) -> some View {
        ForEach(messages) { message in
            ChatMessageRow(message: message, training: training, chat: chat)
                .padding(.top, message.role == .user ? inset : 20)
        }
    }

    private func place(_ id: String, at index: Int, frame: CGRect, height: CGFloat) {
        let occupied = max(0, frame.minY - inset)
        if occupied > 0 && (occupied >= height * liftThreshold || frame.maxY > height - inset) {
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

    private func replies(_ messages: ArraySlice<ChatMessage>) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(messages) { message in
                ChatMessageRow(message: message, training: training, chat: chat)
                    .id(message.id)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
            }
            if let activity = chat.activity, messages.isEmpty {
                Text(activity)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.22), value: messages.last?.id)
    }

    private var welcome: some View {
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
    }
}
