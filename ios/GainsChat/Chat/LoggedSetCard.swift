import SwiftUI
import GainsCore

struct LoggedSetCard: View {
    var set: LiftRecord
    var messageID: String
    @ObservedObject var training: TrainingStore
    @ObservedObject var chat: ChatStore
    var busy: Bool
    var edit: () -> Void
    var undo: () -> Void
    var onRevealFinished: @MainActor () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.self) private var environment
    @State private var snapshot: UIImage?

    var body: some View {
        logLine
            .overlay {
                GeometryReader { proxy in
                    ZStack {
                        if let snapshot, !reduceMotion {
                            AsciiPulseView(style: .loggedSet, reduceMotion: false, snapshot: snapshot)
                        }
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .task(id: proxy.size) { await playReveal(in: proxy.size) }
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

    private var logLine: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(set.exerciseName)
                .font(.headline)
                .multilineTextAlignment(.leading)
            Text("\(set.weightText(in: training.unit)) × \(set.reps.formatted())")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
            if let previous = lastTimeLine {
                Text(previous)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 4) {
                quietButton("Edit", action: edit)
                quietButton("Undo", action: undo)
            }
            .padding(.top, 2)
            .opacity(busy ? 0.4 : 1)
            .disabled(busy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 6)
        .background(AppPalette.surface)
    }

    private func quietButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(minHeight: AppMetrics.minimumTap, alignment: .leading)
                .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func playReveal(in size: CGSize) async {
        snapshot = nil
        guard !Task.isCancelled, size.width > 0, size.height > 0 else { return }
        let plays = chat.consumeReveal(messageID) && !reduceMotion
        guard plays else {
            if !Task.isCancelled { onRevealFinished() }
            return
        }
        let content = logLine
            .frame(width: size.width, height: size.height)
            .environment(\.self, environment)
        let renderer = ImageRenderer(content: content)
        renderer.scale = environment.displayScale
        guard let image = renderer.uiImage else {
            if !Task.isCancelled { onRevealFinished() }
            return
        }
        snapshot = image
        try? await Task.sleep(for: .seconds(AsciiPulseStyle.loggedSetDuration))
        if snapshot === image { snapshot = nil }
        // The pulse above is unchanged. Analysis appears only after it ends.
        if !Task.isCancelled { onRevealFinished() }
    }

    private var lastTimeLine: String? {
        guard let previous = training.previousLift(before: set) else { return nil }
        let load = "\(previous.weightText(in: training.unit)) × \(previous.reps.formatted())"
        guard let estimate = previous.estimate(unit: training.unit, formula: training.formula) else {
            return "Last time \(load)"
        }
        let amount = estimate.formatted(.number.precision(.fractionLength(0...1)))
        return "Last time \(load) · 1RM \(amount) \(training.unit.label)"
    }
}
