import SwiftUI

struct SyncStatusButton: View {
    @ObservedObject var training: TrainingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseToken = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: statusIcon)
                    .font(.title3)
                    .foregroundStyle(statusColor)
                    .frame(width: 24, alignment: .center)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(statusTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(training.syncSummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if training.syncRefreshing {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            .overlay {
                if pulseToken > 0, !reduceMotion {
                    AsciiPulseView(style: .reveal, reduceMotion: false)
                        .id(pulseToken)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }

            Button(action: refresh) {
                Text(training.syncRefreshing ? "Checking iCloud…" : "Refresh iCloud status")
            }
            .disabled(training.syncRefreshing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }

    private var statusIcon: String {
        switch training.syncState {
        case .available: "checkmark.icloud.fill"
        case .noAccount: "icloud.slash"
        case .restricted, .unavailable: "exclamationmark.icloud"
        case .checking: "icloud"
        }
    }

    private var statusColor: Color {
        switch training.syncState {
        case .available: AppPalette.accent
        case .noAccount: .orange
        case .restricted, .unavailable, .checking: .secondary
        }
    }

    private var statusTitle: String {
        switch training.syncState {
        case .available: "iCloud Connected"
        case .noAccount: "No iCloud Account"
        case .restricted: "iCloud Restricted"
        case .unavailable: "iCloud Unavailable"
        case .checking: "Checking iCloud"
        }
    }

    private func refresh() {
        Haptics.selection()
        Task {
            await training.refreshSyncStatus()
            pulseToken += 1
        }
    }
}
