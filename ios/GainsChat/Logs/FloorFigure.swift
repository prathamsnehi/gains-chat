import SwiftUI

struct FloorFigure: View {
    var text: String
    var size: CGFloat

    var body: some View {
        Text(text)
            .font(.system(size: size))
            .bold()
            .monospacedDigit()
            .foregroundStyle(AppPalette.accent)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
    }
}
