import SwiftUI

struct NextSetLogger: View {
    @ObservedObject var session: OneSurfaceSession
    var unitLabel: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Next set")
                .font(.subheadline.weight(.semibold))
            HStack(alignment: .top, spacing: 8) {
                NextSetQuantity(
                    title: "Weight",
                    value: session.nextWeight.formatted(.number.precision(.fractionLength(0...1))),
                    unit: unitLabel,
                    decreaseLabel: "Decrease weight",
                    increaseLabel: "Increase weight",
                    decrease: { session.changeWeight(by: -session.step(for: unitLabel)) },
                    increase: { session.changeWeight(by: session.step(for: unitLabel)) }
                )
                NextSetQuantity(
                    title: "Reps",
                    value: session.nextReps.formatted(),
                    unit: nil,
                    decreaseLabel: "Decrease reps",
                    increaseLabel: "Increase reps",
                    decrease: { session.decreaseReps() },
                    increase: { session.increaseReps() }
                )
            }
            Button(action: log) {
                Text("Log set")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel(logLabel)
            .accessibilityIdentifier("logNextSet")
        }
        .accessibilityIdentifier("nextSetLogger")
    }

    private var logLabel: String {
        let amount = session.nextWeight.formatted(.number.precision(.fractionLength(0...1)))
        return "Log \(amount) \(unitLabel) for \(session.nextReps) reps"
    }

    private func log() {
        if reduceMotion {
            session.logNextSet(unitLabel: unitLabel)
        } else {
            withAnimation(.snappy) {
                session.logNextSet(unitLabel: unitLabel)
            }
        }
    }
}
