import SwiftUI
import UIKit

struct RootNavigationView: View {
    private enum SidebarDragPhase {
        case idle, ignored, tracking
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @StateObject private var training: TrainingStore
    @StateObject private var chat: ChatStore
    @State private var section = AppSection.chat
    @State private var sidebarOpen = false
    @State private var sidebarProgress: CGFloat = 0
    @State private var sidebarDragPhase = SidebarDragPhase.idle
    @State private var containerWidth: CGFloat = 393
    @GestureState private var sidebarDragActive = false
    @AccessibilityFocusState private var sidebarHeadingFocused: Bool

    private var sidebarDirection: CGFloat { layoutDirection == .leftToRight ? 1 : -1 }
    private var sidebarWidth: CGFloat { min(containerWidth * 0.86, 340) }

    init(training: TrainingStore = TrainingStore(), chat: ChatStore? = nil) {
        _training = StateObject(wrappedValue: training)
        _chat = StateObject(wrappedValue: chat ?? ChatStore(training: training))
    }

    var body: some View {
        ZStack(alignment: .leading) {
            sidebar
                .frame(width: sidebarWidth)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(AppPalette.surface.ignoresSafeArea(edges: .vertical))
                .offset(x: -sidebarDirection * sidebarWidth * 0.15 * (1 - sidebarProgress))
                .allowsHitTesting(sidebarOpen)
                .accessibilityHidden(!sidebarOpen)

            foreground
                .offset(x: sidebarDirection * sidebarWidth * sidebarProgress)
        }
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: ContainerWidthKey.self, value: geometry.size.width)
            }
        }
        .onPreferenceChange(ContainerWidthKey.self) { width in
            if width > 0 { containerWidth = width }
        }
        .background(AppPalette.surface.ignoresSafeArea())
        // Native back gestures retain the leading edge in Logs and Settings.
        // The stack itself keeps the keyboard safe area, so the composer sits on the keyboard and the transcript stays above it.
        .simultaneousGesture(
            sidebarDrag(containerWidth: containerWidth, sidebarWidth: sidebarWidth),
            including: !reduceMotion && (sidebarOpen || section == .chat) ? .all : .subviews
        )
        .tint(AppPalette.accent)
        .onAppear {
            if !ProcessInfo.processInfo.arguments.contains("--workout-ui-test") {
                training.showCalmSampleIfEmpty()
            }
        }
        .onChange(of: sidebarOpen) { sidebarHeadingFocused = $0 }
        .onChange(of: sidebarDragActive) { active in
            guard !active, sidebarDragPhase != .idle else { return }
            setSidebar(open: sidebarOpen)
        }
    }

    private var foreground: some View {
        ZStack {
            ChatView(chat: chat, training: training, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .chat))
            LogsView(training: training, openChat: { select(.chat) }, ask: askAboutLift, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .logs))
            SettingsView(training: training, chat: chat, openSidebar: openSidebar)
                .modifier(SectionVisibility(active: section == .settings))
        }
        .background(AppPalette.canvas.ignoresSafeArea())
        .allowsHitTesting(!sidebarOpen)
        .accessibilityHidden(sidebarOpen)
        .overlay {
            Color.black.opacity(0.32 * sidebarProgress)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { setSidebar(open: false) }
                .allowsHitTesting(sidebarOpen)
                .accessibilityHidden(true)
        }
    }

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Gains Chat")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($sidebarHeadingFocused)
                    Spacer()
                    Button(action: { setSidebar(open: false) }) {
                        Image(systemName: "xmark")
                            .frame(width: 44, height: 44)
                            .background(AppPalette.canvas, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close navigation")
                }
                .padding(.bottom, 12)

                ForEach(AppSection.allCases, id: \.self) { destination in
                    Button(action: { select(destination) }) {
                        HStack(spacing: 14) {
                            Image(systemName: destination.icon)
                                .frame(width: 24)
                                .accessibilityHidden(true)
                            Text(destination.title)
                            Spacer(minLength: 8)
                            if section == destination {
                                Image(systemName: "checkmark")
                                    .accessibilityHidden(true)
                            }
                        }
                        .font(.body.weight(section == destination ? .semibold : .regular))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(minHeight: 48)
                        .background(section == destination ? AppPalette.accent.opacity(0.15) : .clear,
                                    in: RoundedRectangle(cornerRadius: 14))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(section == destination ? .isSelected : [])
                    .accessibilityIdentifier("sidebar.\(destination)")
                }
            }
            .padding(16)
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { setSidebar(open: false) }
    }

    private func openSidebar() {
        setSidebar(open: true)
    }

    private func sidebarDrag(containerWidth: CGFloat, sidebarWidth: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($sidebarDragActive) { _, active, _ in active = true }
            .onChanged { value in
                let travel = value.translation.width * sidebarDirection
                if sidebarDragPhase == .idle {
                    let edgeDistance = sidebarDirection > 0 ? value.startLocation.x : containerWidth - value.startLocation.x
                    let startsAtEdge = edgeDistance <= 28
                    let horizontal = abs(travel) > abs(value.translation.height) * 1.5
                    let headsTowardTarget = sidebarOpen ? travel < 0 : startsAtEdge && travel > 0
                    sidebarDragPhase = horizontal && headsTowardTarget ? .tracking : .ignored
                }
                guard sidebarDragPhase == .tracking else { return }
                sidebarProgress = min(1, max(0, dragProgress(travel: travel, sidebarWidth: sidebarWidth)))
            }
            .onEnded { value in
                guard sidebarDragPhase == .tracking else {
                    sidebarDragPhase = .idle
                    return
                }
                let predictedTravel = value.predictedEndTranslation.width * sidebarDirection
                let target = dragProgress(travel: predictedTravel, sidebarWidth: sidebarWidth)
                setSidebar(open: target >= 0.5)
            }
    }

    private func dragProgress(travel: CGFloat, sidebarWidth: CGFloat) -> CGFloat {
        (sidebarOpen ? 1 : 0) + travel / max(1, sidebarWidth)
    }

    private func askAboutLift(_ question: String) -> Bool {
        guard chat.ask(question) else { return false }
        select(.chat)
        return true
    }

    private func select(_ destination: AppSection) {
        section = destination
        setSidebar(open: false)
    }

    private func setSidebar(open: Bool) {
        if open && !sidebarOpen {
            // Resign the active input while preserving its draft or search query.
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        sidebarOpen = open
        sidebarDragPhase = .idle
        withAnimation(reduceMotion ? nil : .interactiveSpring(response: 0.30, dampingFraction: 0.94, blendDuration: 0)) {
            sidebarProgress = open ? 1 : 0
        }
    }
}

private struct ContainerWidthKey: PreferenceKey {
    static var defaultValue: CGFloat { 0 }
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// Keep each navigation stack and its local UI state alive when switching sections.
private struct SectionVisibility: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        content
            .opacity(active ? 1 : 0)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
            .zIndex(active ? 1 : 0)
    }
}

struct SidebarButton: ToolbarContent {
    var action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            Button("Open navigation", systemImage: "sidebar.left", action: action)
        }
    }
}

#Preview {
    RootNavigationView()
}
