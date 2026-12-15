import SwiftUI

struct ProgressOverview: View {
    @ObservedObject var training: TrainingStore
    @Binding var path: [ExerciseRoute]
    let openChat: () -> Void
    let openSidebar: () -> Void
    @State private var query = ""
    @State private var detailRange = ChartRange.threeMonths

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if training.lifts.isEmpty {
                    ExerciseEmptyState(
                        title: "Your progress",
                        message: "Log a top set in Chat to start tracking your strength.",
                        openChat: openChat
                    ) { EmptyView() }
                } else {
                    trendsView
                        .modifier(ExerciseSearch(query: $query))
                }
            }
            .background(AppPalette.canvas)
            .navigationTitle("Progress")
            .toolbar { SidebarButton(action: openSidebar) }
            .navigationDestination(for: ExerciseRoute.self) { route in
                ExerciseProgressView(exerciseID: route.id, training: training, range: $detailRange)
                    .toolbar { SidebarButton(action: openSidebar) }
            }
        }
        .onChange(of: training.exercises) { exercises in
            if let route = path.last, !exercises.contains(where: { $0.id == route.id }) {
                path.removeAll()
            }
        }
        .onChange(of: training.lifts.isEmpty) { empty in
            if empty { query = "" }
        }
    }

    private var trendsView: some View {
        ScrollView {
            let trends = training.trends(matching: query)
            VStack(alignment: .leading, spacing: AppMetrics.stack) {
                if trends.isEmpty {
                    EmptyStateView(
                        title: "No matching exercises",
                        systemImage: "magnifyingglass",
                        message: "Try a different exercise name or alias."
                    ) {
                        Button("Clear search") { query = "" }
                            .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Estimated 1RM")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Text("Last \(ExerciseTrend.sessionLimit) sessions")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    LazyVStack(spacing: AppMetrics.stack) {
                        ForEach(trends) { trend in
                            NavigationLink(value: ExerciseRoute(id: trend.id)) {
                                ExerciseTrendCard(trend: trend)
                            }
                            .buttonStyle(TactileButtonStyle())
                        }
                    }
                }
            }
            .padding(.horizontal, AppMetrics.inset)
            .padding(.bottom, AppMetrics.inset)
        }
    }
}
