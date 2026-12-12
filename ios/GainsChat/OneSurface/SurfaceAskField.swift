import SwiftUI

struct SurfaceAskField: View {
    @ObservedObject var session: OneSurfaceSession

    var body: some View {
        HStack(spacing: 8) {
            TextField("Ask about this set", text: $session.draft, axis: .vertical)
                .lineLimit(1...3)
                .textFieldStyle(.plain)
                .submitLabel(.send)
                .onSubmit(send)
                .accessibilityIdentifier("surfaceAsk")
            Button("Send", systemImage: "arrow.up", action: send)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderedProminent)
                .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap)
                .disabled(session.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("surfaceSend")
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .padding(.vertical, 4)
        .background(AppPalette.canvas, in: RoundedRectangle(cornerRadius: AppMetrics.composerRadius, style: .continuous))
    }

    private func send() {
        session.receive(session.draft)
    }
}
