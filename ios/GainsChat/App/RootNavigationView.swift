import SwiftUI

struct RootNavigationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 24
    @Namespace private var sectionSelection
    @StateObject private var training: TrainingStore
    @StateObject private var chat: ChatStore
    @State private var section = AppSection.chat
    @State private var progressPath: [ExerciseRoute] = []
    @State private var sidebarOpen = false
    @AccessibilityFocusState private var sidebarHeadingFocused: Bool

    init(training: TrainingStore = TrainingStore(), chat: ChatStore? = nil) {
        _training = StateObject(wrappedValue: training)
        _chat = StateObject(wrappedValue: chat ?? ChatStore(training: training))
    }

    var body: some View {
        SidebarDrawer(sidebarOpen: $sidebarOpen, canReveal: section == .chat,
                      menu: sidebar, content: sections)
            .background { KeyboardDismissal().allowsHitTesting(false) }
            .scrollIndicators(.hidden)
            .tint(AppPalette.accent)
            .onChange(of: sidebarOpen) { sidebarHeadingFocused = $0 }
    }

    private var sections: some View {
        ZStack {
            ChatView(chat: chat, training: training, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .chat))
            LogsView(training: training, openChat: { select(.chat) }, ask: askAboutLift,
                     openProgress: openProgress, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .logs))
            ProgressOverview(training: training, path: $progressPath, openChat: { select(.chat) }, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .progress))
            SettingsView(training: training, chat: chat, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .settings))
        }
    }

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("Gains Chat")
                    .font(.title2.bold())
                    .frame(minHeight: AppMetrics.minimumTap)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($sidebarHeadingFocused)
                    .padding(.bottom, 10)

                ForEach(AppSection.allCases, id: \.self) { destination in
                    let selected = section == destination
                    Button(action: { select(destination) }) {
                        HStack(spacing: 14) {
                            Image(systemName: selected ? destination.selectedIcon : destination.icon)
                                .font(.body.weight(selected ? .semibold : .regular))
                                .foregroundStyle(selected ? AppPalette.accent : .secondary)
                                .frame(width: iconWidth)
                                .accessibilityHidden(true)
                            Text(destination.title)
                                .foregroundStyle(selected ? Color.primary : Color.primary.opacity(0.85))
                            Spacer(minLength: 8)
                        }
                        .font(.body.weight(selected ? .semibold : .regular))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(minHeight: 48)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: AppMetrics.rowRadius, style: .continuous)
                                    .fill(AppPalette.accentTint)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: AppMetrics.rowRadius, style: .continuous)
                                            .strokeBorder(AppPalette.accentBorder, lineWidth: 0.5)
                                    )
                                    .matchedGeometryEffect(id: "activeSection", in: sectionSelection)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TactileButtonStyle())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("sidebar.\(destination)")
                }
            }
            .padding(AppMetrics.inset)
        }
        .scrollBounceBehavior(.basedOnSize)
        .accessibilityAction(.escape) { sidebarOpen = false }
    }

    private func openSidebar() {
        sidebarOpen = true
    }

    private func askAboutLift(_ question: String) -> Bool {
        guard chat.ask(question) else { return false }
        select(.chat)
        return true
    }

    private func openProgress(_ route: ExerciseRoute) {
        progressPath = [route]
        select(.progress)
    }

    private func select(_ destination: AppSection) {
        if destination == section {
            sidebarOpen = false
            return
        }
        Haptics.selection()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.14) : .easeOut(duration: 0.16)) {
            section = destination
        }
        sidebarOpen = false
    }
}

// Keep each navigation stack and its local UI state alive when switching sections.
private struct SectionVisibility: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        content
            .environment(\.isSectionActive, active)
            .opacity(active ? 1 : 0)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
            .zIndex(active ? 1 : 0)
    }
}

#Preview {
    RootNavigationView()
}
