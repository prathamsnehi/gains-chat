import SwiftUI
import GainsCore

struct LoggedSetCard: View {
    var messageID: String
    var set: LiftRecord
    var analysis: SetAnalysis
    var insight: ChatMessage.Insight?
    @ObservedObject var chat: ChatStore
    var busy: Bool
    var edit: () -> Void
    var undo: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.self) private var environment
    @State private var snapshot: UIImage?

    var body: some View {
        cardContent
            .overlay {
                GeometryReader { proxy in
                    ZStack {
                        if let snapshot, !reduceMotion {
                            AsciiPulseView(style: .loggedSet, reduceMotion: false, snapshot: snapshot)
                        }
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .task(id: messageID) { await playReveal(in: proxy.size) }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("loggedSetCard.\(messageID)")
            .onDisappear { snapshot = nil }
            .onChange(of: reduceMotion) { if $0 { snapshot = nil } }
            .onChange(of: environment.colorScheme) { _ in snapshot = nil }
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label("Set logged", systemImage: "checkmark.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppPalette.accent)
                .padding(.bottom, 6)
            Text(set.exerciseName)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    load
                    Spacer(minLength: 0)
                    maxEstimate
                }
                VStack(alignment: .leading, spacing: 4) {
                    load
                    maxEstimate
                }
            }
            .padding(.top, 3)
            Divider().padding(.vertical, AppMetrics.stack)
            SetAnalysisBoard(analysis: analysis, insight: insight)
            Divider().padding(.top, AppMetrics.stack)
            HStack(spacing: 12) {
                quietButton("Edit", action: edit)
                quietButton("Undo", action: undo)
            }
            .opacity(busy ? 0.4 : 1)
            .disabled(busy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppMetrics.inset)
        .padding(.top, AppMetrics.inset)
        .padding(.bottom, 2)
        .background(AppPalette.surface)
    }

    private var load: some View {
        Text("\(set.weightText(in: analysis.unit)) × \(set.reps.formatted())")
            .font(.title2.weight(.semibold))
            .monospacedDigit()
    }

    private var maxEstimate: some View {
        let value = analysis.currentMax.map {
            $0.formatted(.number.precision(.fractionLength(0...1))) + " " + analysis.unit.label
        } ?? "—"
        return Text("Est. 1RM \(value)")
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("currentMax")
    }

    private func quietButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func playReveal(in size: CGSize) async {
        snapshot = nil
        guard !Task.isCancelled, size.width > 0, size.height > 0 else { return }
        guard chat.consumeReveal(messageID), !reduceMotion else { return }
        let content = cardContent
            .frame(width: size.width, height: size.height)
            .environment(\.self, environment)
        let renderer = ImageRenderer(content: content)
        renderer.scale = environment.displayScale
        guard let image = renderer.uiImage else { return }
        snapshot = image
        try? await Task.sleep(for: .seconds(AsciiPulseStyle.loggedSetDuration))
        if snapshot === image { snapshot = nil }
    }
}
