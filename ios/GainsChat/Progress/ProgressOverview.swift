import SwiftUI

struct ProgressOverview: View {
    @ObservedObject var training: TrainingStore
    @Binding var path: [ExerciseRoute]
    let openSidebar: () -> Void
    @State private var query = ""
    @State private var detailRange = ChartRange.threeMonths

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                if training.lifts.isEmpty {
                    EmptyStateView(title: "Your progress", systemImage: "chart.xyaxis.line",
                                   message: "Log a top set in Chat to start tracking your strength.")
                        .frame(maxWidth: .infinity)
                } else {
                    let trends = training.trends(matching: query)
                    VStack(alignment: .leading, spacing: AppMetrics.stack) {
                        if trends.isEmpty {
                            EmptyStateView(title: "No matching exercises", systemImage: "magnifyingglass",
                                           message: "Try a different exercise name or alias.")
                                .frame(maxWidth: .infinity)
                            Button("Clear search") { query = "" }
                                .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap)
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
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, AppMetrics.inset)
                    .padding(.bottom, AppMetrics.inset)
                }
            }
            .background(AppPalette.canvas)
            .navigationTitle("Progress")
            .toolbar { SidebarButton(action: openSidebar) }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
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
    }
}
