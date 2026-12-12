import SwiftUI

struct FloorSetRow: View {
    var number: Int
    var load: String
    var done: Bool
    var canLog: Bool
    var busy: Bool
    var log: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(number.formatted())
                .font(.headline)
                .frame(width: 28, alignment: .leading)
            Text(load)
                .font(.title3.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 8)
            Button(action: log) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(done ? Color.green : Color.secondary)
                    .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
            }
            .disabled(done || !canLog || busy)
            .accessibilityLabel(done ? "Set \(number) logged" : "Log set \(number), \(load)")
            .accessibilityIdentifier(canLog && !done ? "floorCheck" : "floorSet\(number)")
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
        .background(done ? Color.green.opacity(0.22) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            if canLog && !done {
                RoundedRectangle(cornerRadius: 12).strokeBorder(AppPalette.accent, lineWidth: 2)
            }
        }
    }
}
