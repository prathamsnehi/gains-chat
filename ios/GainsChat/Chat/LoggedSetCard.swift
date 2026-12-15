import SwiftUI
import GainsCore

struct LoggedSetCard: View {
    var messageID: String
    var set: LiftRecord
    var isCorrection: Bool
    var analysis: SetAnalysis
    var insight: ChatMessage.Insight?
    @ObservedObject var chat: ChatStore
    var busy: Bool
    var revealReady: Bool = true
    var edit: () -> Void
    var undo: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.self) private var environment
    @State private var snapshot: UIImage?
    @State private var displayedInsight: ChatMessage.Insight?

    init(
        messageID: String,
        set: LiftRecord,
        isCorrection: Bool,
        analysis: SetAnalysis,
        insight: ChatMessage.Insight?,
        chat: ChatStore,
        busy: Bool,
        revealReady: Bool = true,
        edit: @escaping () -> Void,
        undo: @escaping () -> Void
    ) {
        self.messageID = messageID
        self.set = set
        self.isCorrection = isCorrection
        self.analysis = analysis
        self.insight = insight
        _chat = ObservedObject(wrappedValue: chat)
        self.busy = busy
        self.revealReady = revealReady
        self.edit = edit
        self.undo = undo
        _displayedInsight = State(initialValue: insight)
    }

    private struct RevealKey: Equatable {
        let messageID: String
        let ready: Bool
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
        cardContent
            .overlay {
                GeometryReader { proxy in
                    ZStack {
                        if let snapshot, !reduceMotion {
                            AsciiPulseView(style: .loggedSet, reduceMotion: false, snapshot: snapshot)
                        }
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .task(id: RevealKey(messageID: messageID, ready: revealReady)) {
                        await playReveal(in: proxy.size)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .clipShape(shape)
            .overlay {
                shape
                    .strokeBorder(analysis.isAllTimePR ? AppPalette.accentBorder : AppPalette.hairline, lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("loggedSetCard.\(messageID)")
            .onDisappear {
                snapshot = nil
                syncInsight()
            }
            .onChange(of: reduceMotion) { reduced in
                if reduced {
                    snapshot = nil
                    syncInsight()
                }
            }
            .onChange(of: environment.colorScheme) { _ in
                snapshot = nil
                syncInsight()
            }
            .onChange(of: insight) { next in
                guard snapshot == nil else { return }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
                    displayedInsight = next
                }
            }
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                Label(isCorrection ? "Set updated" : "Set logged", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppPalette.accent)
                Spacer(minLength: 8)
                if analysis.isAllTimePR {
                    Label("New 1RM PR", systemImage: "trophy.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppPalette.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(AppPalette.accentTint, in: Capsule())
                        .overlay(Capsule().strokeBorder(AppPalette.accentBorder, lineWidth: 0.5))
                }
            }
            .padding(.bottom, 6)

            Text(set.exerciseName)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    load
                    Spacer(minLength: 0)
                    maxEstimateRow
                }
                VStack(alignment: .leading, spacing: 4) {
                    load
                    maxEstimateRow
                }
            }
            .padding(.top, 3)

            Divider().padding(.vertical, AppMetrics.stack)
            SetAnalysisBoard(analysis: analysis, insight: displayedInsight)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: displayedInsight?.text)
            Divider().padding(.top, AppMetrics.stack)

            HStack(spacing: 12) {
                actionButton("Edit", systemImage: "pencil", alignment: .leading) {
                    Haptics.selection()
                    edit()
                }
                Spacer(minLength: 8)
                actionButton("Undo", systemImage: "arrow.uturn.backward", alignment: .trailing) {
                    Haptics.notification(.warning)
                    undo()
                }
            }
            .opacity(busy ? 0.4 : 1)
            .animation(.easeInOut(duration: 0.16), value: busy)
            .disabled(busy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppMetrics.inset)
        .padding(.top, AppMetrics.inset)
        .padding(.bottom, 4)
        .background(AppPalette.surface)
    }

    private var load: some View {
        let weight = set.weightText(in: analysis.unit)
        let reps = set.reps.formatted(.number.precision(.fractionLength(0...1)))
        return loadText(weight: weight, reps: reps)
            .font(.title2.weight(.semibold))
            .monospacedDigit()
    }

    private func loadText(weight: String, reps: String) -> Text {
        if #available(iOS 17, *) {
            return Text(weight)
                + Text(" × ").fontWeight(.regular).foregroundStyle(.tertiary)
                + Text(reps)
        } else {
            return Text(weight)
                + Text(" × ").fontWeight(.regular).foregroundColor(Color(uiColor: .tertiaryLabel))
                + Text(reps)
        }
    }

    private var maxEstimateRow: some View {
        HStack(alignment: .center, spacing: 6) {
            maxEstimate
            if let delta = analysis.delta {
                deltaPill(delta)
            }
        }
    }

    private var maxEstimate: some View {
        let value = analysis.currentMax.map {
            ChartGeometry.number($0) + " " + analysis.unit.label
        } ?? "—"
        return Text("Est. 1RM \(value)")
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("currentMax")
    }

    private func deltaPill(_ delta: Double) -> some View {
        let icon: String
        let foreground: Color
        let fill: Color
        if delta > 0 {
            icon = "arrow.up.right"
            foreground = AppPalette.positive
            fill = AppPalette.accentTint
        } else if delta < 0 {
            icon = "arrow.down.right"
            foreground = AppPalette.negative
            fill = AppPalette.negative.opacity(0.12)
        } else {
            icon = "equal"
            foreground = .secondary
            fill = AppPalette.controlFill
        }
        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.caption2.weight(.bold))
                .accessibilityHidden(true)
            Text(ChartGeometry.signedDelta(delta, unit: analysis.unit.label))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(fill, in: Capsule())
    }

    private func actionButton(
        _ title: String,
        systemImage: String,
        alignment: Alignment,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap, alignment: alignment)
                .contentShape(Rectangle())
        }
        .buttonStyle(TactileButtonStyle())
    }

    private func syncInsight() {
        guard displayedInsight != insight else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
            displayedInsight = insight
        }
    }

    @MainActor
    private func playReveal(in size: CGSize) async {
        guard revealReady else { return }
        snapshot = nil
        guard !Task.isCancelled, size.width > 0, size.height > 0 else { return }
        guard chat.consumeReveal(messageID) else { return }
        Haptics.notification(.success)
        if analysis.isAllTimePR {
            Haptics.impact(.rigid, intensity: 0.7)
        }
        guard !reduceMotion else { return }
        let content = cardContent
            .frame(width: size.width, height: size.height)
            .environment(\.self, environment)
        let renderer = ImageRenderer(content: content)
        renderer.scale = environment.displayScale
        guard let image = renderer.uiImage else { return }
        snapshot = image
        try? await Task.sleep(for: .seconds(AsciiPulseStyle.loggedSetDuration + 0.08))
        if snapshot === image {
            snapshot = nil
            syncInsight()
        }
    }
}
