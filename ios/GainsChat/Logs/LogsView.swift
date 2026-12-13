import SwiftUI
import GainsCore

enum ExerciseOrder: String, CaseIterable, Identifiable {
    case recent
    case name
    case movement

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recent: "Recent"
        case .name: "Name"
        case .movement: "Biggest move"
        }
    }
}

struct LogsView: View {
    @ObservedObject var training: TrainingStore
    var openChat: () -> Void
    var ask: (String) -> Bool
    var openProgress: (ExerciseRoute) -> Void
    var openSidebar: () -> Void
    @State private var query = ""
    @State private var order = ExerciseOrder.recent

    var body: some View {
        NavigationStack {
            Group {
                if training.exercises.isEmpty {
                    ExerciseEmptyState(
                        title: "Your exercise log",
                        message: "Log your first top set in Chat.",
                        openChat: openChat
                    ) {
                        bodyweightLink
                            .buttonStyle(.plain)
                            .padding(.horizontal, AppMetrics.inset)
                    }
                } else {
                    exerciseList
                }
            }
            .background(AppPalette.canvas)
            .modifier(ExerciseSearch(query: $query))
            .navigationTitle("Log")
            .toolbar { SidebarButton(action: openSidebar) }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Sort exercises", selection: $order) {
                            ForEach(ExerciseOrder.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.subheadline.weight(order == .recent ? .regular : .semibold))
                            .foregroundStyle(order == .recent ? .primary : AppPalette.accent)
                            .padding(6)
                            .background(order == .recent ? Color.clear : AppPalette.accentTint, in: Circle())
                    }
                    .accessibilityLabel(order == .recent ? "Sort exercises" : "Sort exercises, \(order.title)")
                }
            }
            .onChange(of: order) { _ in Haptics.selection() }
            .navigationDestination(for: ExerciseRoute.self) { route in
                ExerciseLogView(exerciseID: route.id, training: training, ask: ask, openProgress: { openProgress(route) })
                    .toolbar { SidebarButton(action: openSidebar) }
            }
        }
    }

    private var bodyweightLink: some View {
        NavigationLink {
            BodyweightLogView(training: training)
        } label: {
            if training.exercises.isEmpty {
                HStack {
                    bodyweightRow
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .padding(AppMetrics.inset)
                .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.rowRadius))
                .contentShape(Rectangle())
            } else {
                bodyweightRow
            }
        }
    }

    private var exerciseList: some View {
        List {
            Section { bodyweightLink }
            if trimmedQuery.isEmpty {
                let suggested = training.suggested
                if order == .recent, !suggested.isEmpty {
                    Section("Suggested") { rows(suggested) }
                    let suggestedIDs = Set(suggested.map(\.id))
                    let remaining = ordered(training.exercises.filter { !suggestedIDs.contains($0.id) })
                    if !remaining.isEmpty {
                        Section("More Exercises") { rows(remaining) }
                    }
                } else {
                    Section(allSectionTitle) { rows(ordered(training.exercises)) }
                }
            } else {
                let matches = training.exercises.filter { exercise in
                    ([exercise.name] + exercise.aliases).contains { $0.localizedCaseInsensitiveContains(trimmedQuery) }
                }
                if matches.isEmpty {
                    Section {
                        EmptyStateView(
                            title: "No Matching Exercises",
                            systemImage: "magnifyingglass",
                            message: "No exercises matching “\(trimmedQuery)”."
                        ) {
                            Button("Clear search") { query = "" }
                                .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } else {
                    Section(allSectionTitle) { rows(ordered(matches)) }
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var allSectionTitle: String {
        order == .recent ? "All Exercises" : "All Exercises · \(order.title)"
    }

    private var bodyweightRow: some View {
        HStack(spacing: 12) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bodyweight")
                        .font(.body)
                        .foregroundStyle(.primary)
                    Text(bodyweightSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "scalemass")
                    .foregroundStyle(AppPalette.accent)
            }
            Spacer(minLength: 8)
            if training.bodyweight != nil {
                Text(training.formattedBodyweight)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 2)
    }

    private var bodyweightSubtitle: String {
        guard training.bodyweight != nil else { return "Not set" }
        if let date = training.lastBodyweightDate {
            return "Updated \(date.formatted(.dateTime.month(.abbreviated).day()))"
        }
        return "Saved"
    }

    private func ordered(_ exercises: [KnownExercise]) -> [KnownExercise] {
        switch order {
        case .name:
            return exercises.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .recent:
            return exercises.sorted { latestDate($0) > latestDate($1) }
        case .movement:
            return exercises.sorted { abs(training.movement(for: $0.id) ?? 0) > abs(training.movement(for: $1.id) ?? 0) }
        }
    }

    private func latestDate(_ exercise: KnownExercise) -> Date {
        training.history(exercise.id).first?.performedAt ?? .distantPast
    }

    private func rows(_ exercises: [KnownExercise]) -> some View {
        ForEach(exercises) { exercise in
            let latest = training.history(exercise.id).first
            NavigationLink(value: ExerciseRoute(id: exercise.id)) {
                LogsExerciseRow(
                    exercise: exercise,
                    latest: latest,
                    latestEstimate: latest?.estimate(unit: training.unit, formula: training.formula),
                    delta: training.movement(for: exercise.id),
                    unit: training.unit
                )
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button {
                    Haptics.selection()
                    openProgress(ExerciseRoute(id: exercise.id))
                } label: {
                    Label("Progress", systemImage: "chart.xyaxis.line")
                }
                .tint(AppPalette.accent)

                Button {
                    Haptics.selection()
                    _ = ask("How is my \(exercise.name) progressing?")
                } label: {
                    Label("Ask", systemImage: "bubble.left")
                }
                .tint(.indigo)
            }
            .contextMenu {
                Button("View Progress", systemImage: "chart.xyaxis.line") {
                    openProgress(ExerciseRoute(id: exercise.id))
                }
                Button("Ask in Chat", systemImage: "bubble.left") {
                    _ = ask("How is my \(exercise.name) progressing?")
                }
            }
        }
    }
}
