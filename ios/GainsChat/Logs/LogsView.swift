import SwiftUI
import GainsCore

struct LogsView: View {
    @ObservedObject var training: TrainingStore
    @ObservedObject var variation: VariationStore
    var openSidebar: () -> Void
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    TextField("Search sessions", text: $query)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("sessionSearch")
                    NavigationLink {
                        BodyweightLogView(training: training)
                    } label: {
                        LabeledContent("Bodyweight", value: bodyweightText)
                            .padding(14)
                            .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    if days.isEmpty {
                        Text("No sessions matching “\(query)”")
                            .foregroundStyle(.secondary)
                        Button("Clear search") { query = "" }
                    } else {
                        ForEach(days) { day in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(day.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                ForEach(day.sessions) { session in
                                    NavigationLink(value: SessionRoute(id: session.id)) {
                                        SessionRow(session: session)
                                            .padding(14)
                                            .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("session.\(session.id)")
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .accessibilityIdentifier("logSessions")
            .background(AppPalette.canvas)
            .navigationTitle("Log")
            .toolbar { SidebarButton(action: openSidebar) }
            .navigationDestination(for: SessionRoute.self) { route in
                SessionDetailView(
                    sessionID: route.id,
                    variation: variation,
                    startingExercise: variation.session(route.id)?.exerciseNames.first ?? ""
                )
                    .toolbar { SidebarButton(action: openSidebar) }
            }
        }
    }

    private var days: [SessionDay] {
        variation.days(matching: query)
    }

    private var bodyweightText: String {
        guard let reading = training.bodyweight else { return "Not set" }
        let value = OneRepMax.convert(reading.weight, from: reading.unit, to: training.unit)
        return value.formatted(.number.precision(.fractionLength(0...1))) + " " + training.unit.label
    }
}
