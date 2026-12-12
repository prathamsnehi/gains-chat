import SwiftUI

struct CoachCardView: View {
    @ObservedObject var variation: VariationStore

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(variation.coach.prompt)
                .frame(maxWidth: .infinity, alignment: .leading)
            card
        }
        .accessibilityIdentifier("coachCard")
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 8) {
            if variation.coach.phase == .confirmed {
                confirmed
            } else {
                options
                confirmButton
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(variation.coach.options) { option in
                CoachOptionButton(
                    title: option.title,
                    identifier: "coachOption.\(option.id)",
                    selected: variation.coach.selectedID == option.id,
                    action: { variation.selectCoachOption(option.id) }
                )
            }
        }
    }

    private var confirmButton: some View {
        HStack {
            Spacer(minLength: 8)
            Button("Confirm", action: variation.confirmCoach)
                .buttonStyle(.borderedProminent)
                .disabled(variation.coach.selectedID == nil)
                .accessibilityIdentifier("coachConfirm")
        }
        .frame(minHeight: AppMetrics.minimumTap)
    }

    private var confirmed: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AppPalette.accent)
                .accessibilityHidden(true)
            Text(variation.coach.confirmation ?? "Confirmed")
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: AppMetrics.minimumTap)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("coachConfirmed")
    }
}
