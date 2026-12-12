import SwiftUI

struct FloorTargetHero: View {
    var weight: String
    var reps: String
    var unit: String
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 48

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 18) {
            FloorTargetColumn(value: weight, caption: unit.uppercased(), size: numberSize)
            Text("/")
                .font(.title)
                .foregroundStyle(.secondary)
            FloorTargetColumn(value: reps, caption: "REPS", size: numberSize)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("floorTarget")
        .accessibilityLabel("\(weight) \(unit), \(reps) reps")
    }
}
