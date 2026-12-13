import SwiftUI

struct ExerciseEmptyState<Header: View>: View {
    let title: String
    let message: String
    let openChat: () -> Void
    @ViewBuilder var header: () -> Header

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    // Balance the space around the message while reserving room for Bodyweight.
                    ZStack(alignment: .top) {
                        Color.clear
                        header()
                    }
                    EmptyStateView(
                        title: title,
                        systemImage: "chart.xyaxis.line",
                        message: message,
                        pulse: true
                    ) {
                        Button("Open Chat", action: openChat)
                            .font(.body.weight(.medium))
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, AppMetrics.inset)
                    Color.clear
                }
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}
