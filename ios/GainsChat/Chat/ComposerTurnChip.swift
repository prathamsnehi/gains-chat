import SwiftUI

struct ComposerTurnChip: View {
    var title: String
    var selected: Bool
    var accessibilityID: String
    var choose: () -> Void

    var body: some View {
        Button(action: choose) {
            Text(title)
                .font(.headline)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .padding(.horizontal, 12)
                .frame(minHeight: AppMetrics.minimumTap)
                .background(selected ? AppPalette.accent : Color.clear, in: Capsule())
                .overlay {
                    if !selected {
                        Capsule().strokeBorder(Color.secondary.opacity(0.45))
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(accessibilityID)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
