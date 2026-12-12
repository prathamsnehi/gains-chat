import SwiftUI
import GainsCore

struct LogsView: View {
    @ObservedObject var training: TrainingStore
    @ObservedObject var variation: VariationStore
    var openSidebar: () -> Void
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        BodyweightLogView(training: training)
                    } label: {
                        LabeledContent("Bodyweight", value: bodyweightText)
                    }
                }
                if days.isEmpty {
                    Text("No sessions matching “\(query)”")
                    Button("Clear search") { query = "" }
                } else {
                    ForEach(days) { day in
                        Section(day.title) {
                            ForEach(day.sessions) { session in
                                NavigationLink(value: SessionRoute(id: session.id)) {
                                    SessionRow(session: session)
                                }
                            }
                        }
                    }
                }
            }
            .accessibilityIdentifier("logSessions")
            .scrollContentBackground(.hidden)
            .background(AppPalette.canvas)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search sessions")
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
