import SwiftUI
import UIKit

struct RootNavigationView: View {
    private enum SidebarDragPhase {
        case idle, ignored, tracking
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.layoutDirection) private var layoutDirection
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 24
    @Namespace private var sectionSelection
    @StateObject private var training: TrainingStore
    @StateObject private var chat: ChatStore
    @State private var section = AppSection.chat
    @State private var progressPath: [ExerciseRoute] = []
    @State private var sidebarOpen = false
    @State private var sidebarProgress: CGFloat = 0
    @State private var sidebarDragPhase = SidebarDragPhase.idle
    @State private var crossedDragThreshold = false
    @GestureState private var sidebarDragActive = false
    @AccessibilityFocusState private var sidebarHeadingFocused: Bool

    private var sidebarDirection: CGFloat { layoutDirection == .leftToRight ? 1 : -1 }

    init(training: TrainingStore = TrainingStore(), chat: ChatStore? = nil) {
        _training = StateObject(wrappedValue: training)
        _chat = StateObject(wrappedValue: chat ?? ChatStore(training: training))
    }

    var body: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.80, AppMetrics.drawerMaxWidth)
            let clamped = min(1, max(0, sidebarProgress))
            ZStack(alignment: .leading) {
                sidebar
                    .frame(width: width)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background {
                        SidebarBackdrop(isVisible: sidebarOpen || sidebarDragPhase == .tracking, progress: clamped)
                            .ignoresSafeArea(edges: .vertical)
                    }
                    .opacity(reduceMotion ? (sidebarOpen ? 1 : 0) : (0.45 + 0.55 * clamped))
                    .offset(x: reduceMotion ? 0 : -sidebarDirection * width * 0.14 * (1 - clamped))
                    .allowsHitTesting(sidebarOpen)
                    .accessibilityHidden(!sidebarOpen)

                foreground(progress: clamped)
                    .offset(x: sidebarDirection * width * sidebarProgress)
            }
            .background(AppPalette.surface.ignoresSafeArea())
            // Only Chat uses the leading edge to open the sidebar.
            .simultaneousGesture(
                sidebarDrag(containerWidth: geometry.size.width, sidebarWidth: width),
                including: !reduceMotion && (sidebarOpen || section == .chat) ? .all : .subviews
            )
        }
        .tint(AppPalette.accent)
        .onChange(of: sidebarOpen) { sidebarHeadingFocused = $0 }
        .onChange(of: sidebarDragActive) { active in
            guard !active, sidebarDragPhase != .idle else { return }
            setSidebar(open: sidebarOpen)
        }
    }

    private func foreground(progress: CGFloat) -> some View {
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
        .background(AppPalette.canvas.ignoresSafeArea())
        .allowsHitTesting(!sidebarOpen)
        .accessibilityHidden(sidebarOpen)
        .overlay {
            AppPalette.scrim
                .opacity(Double(progress))
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { setSidebar(open: false) }
                .allowsHitTesting(sidebarOpen)
                .accessibilityHidden(true)
        }
        .overlay(alignment: .leading) {
            if progress > 0.01, colorScheme == .dark {
                Rectangle()
                    .fill(Color.white.opacity(0.14 * Double(progress)))
                    .frame(width: 0.75)
                    .ignoresSafeArea(edges: .vertical)
                    .allowsHitTesting(false)
            }
        }
        .shadow(
            color: colorScheme == .dark ? .black.opacity(0.22 * Double(progress)) : .clear,
            radius: 22,
            x: -sidebarDirection * 8
        )
    }

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Gains Chat")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($sidebarHeadingFocused)
                    Spacer()
                    Button(action: { setSidebar(open: false) }) {
                        Label("Close navigation", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 32, height: 32)
                            .background(AppPalette.controlFill, in: Circle())
                            .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                            .contentShape(Circle())
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.92))
                }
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
                    if sidebarDragPhase == .tracking && !sidebarOpen {
                        resignInput()
                        crossedDragThreshold = false
                    }
                }
                guard sidebarDragPhase == .tracking else { return }
                let raw = dragProgress(travel: travel, sidebarWidth: sidebarWidth)
                let elastic: CGFloat
                if raw > 1 {
                    elastic = 1 + 0.045 * CGFloat(tanh(Double(raw - 1) * 2.5))
                } else {
                    elastic = max(0, raw)
                }
                sidebarProgress = elastic
                let pastMid = raw >= 0.5
                if pastMid != crossedDragThreshold {
                    crossedDragThreshold = pastMid
                    Haptics.selection()
                }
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

    private func openProgress(_ route: ExerciseRoute) {
        progressPath = [route]
        select(.progress)
    }

    private func select(_ destination: AppSection) {
        if destination == section {
            setSidebar(open: false)
            return
        }
        Haptics.selection()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.14) : .easeOut(duration: 0.16)) {
            section = destination
        }
        setSidebar(open: false)
    }

    private func setSidebar(open: Bool) {
        let changed = open != sidebarOpen
        if open && !sidebarOpen {
            resignInput()
        }
        sidebarOpen = open
        sidebarDragPhase = .idle
        crossedDragThreshold = open
        if changed && open {
            Haptics.impact(.soft, intensity: 0.5)
        }
        let animation: Animation = reduceMotion
            ? .easeInOut(duration: 0.18)
            : .interactiveSpring(response: 0.28, dampingFraction: 0.88, blendDuration: 0)
        withAnimation(animation) {
            sidebarProgress = open ? 1 : 0
        }
    }

    private func resignInput() {
        // Resign the active input while preserving its draft or search query.
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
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

struct SidebarButton: ToolbarContent {
    var action: () -> Void
    @ScaledMetric(relativeTo: .body) private var topWidth: CGFloat = 18
    @ScaledMetric(relativeTo: .body) private var bottomWidth: CGFloat = 12

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4.5) {
                    Capsule().frame(width: min(topWidth, 24), height: 1.9)
                    Capsule().frame(width: min(bottomWidth, 16), height: 1.9)
                }
                .foregroundStyle(.primary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Open navigation")
        }
    }
}

#Preview {
    RootNavigationView()
}
