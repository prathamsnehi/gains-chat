import SwiftUI

struct SyncStatusButton: View {
    @ObservedObject var training: TrainingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseToken = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(training.syncSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .overlay {
                    if pulseToken > 0, !reduceMotion {
                        AsciiPulseView(style: .reveal, reduceMotion: false)
                            .id(pulseToken)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            Button("Refresh iCloud status", action: refresh)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }

    private func refresh() {
        pulseToken += 1
        Task { await training.refreshSyncStatus() }
    }
}
