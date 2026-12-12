import SwiftUI

struct FloorTargetColumn: View {
    var value: String
    var caption: String
    var size: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.system(size: size))
                .bold()
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(caption)
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }
}
