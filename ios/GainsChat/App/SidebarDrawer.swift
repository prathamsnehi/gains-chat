import SwiftUI

// A drag changes only the transforms around the already built menu and navigation stacks.
struct SidebarDrawer<Menu: View, Content: View>: View {
    @Binding var sidebarOpen: Bool
    let canReveal: Bool
    let menu: Menu
    let content: Content

    private enum SidebarDragPhase { case idle, ignored, tracking }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var sidebarProgress: CGFloat = 0
    @State private var buttonPosition = SidebarToolbarContext.Position()
    @State private var sidebarDragPhase = SidebarDragPhase.idle
    @State private var crossedDragThreshold = false
    @GestureState private var sidebarDragActive = false

    private var sidebarDirection: CGFloat { layoutDirection == .leftToRight ? 1 : -1 }

    var body: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.80, AppMetrics.drawerMaxWidth)
            let clamped = min(1, max(0, sidebarProgress))
            ZStack(alignment: .leading) {
                menu
                    .frame(width: width)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background { AppPalette.surface.ignoresSafeArea(edges: .vertical) }
                    .opacity(reduceMotion ? (sidebarOpen ? 1 : 0) : (0.45 + 0.55 * clamped))
                    .offset(x: reduceMotion ? 0 : -sidebarDirection * width * 0.14 * (1 - clamped))
                    .allowsHitTesting(sidebarOpen)
                    .accessibilityHidden(!sidebarOpen)

                foreground
                    .overlay {
                        AppPalette.scrim
                            .opacity(Double(clamped))
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture { sidebarOpen = false }
                            .allowsHitTesting(sidebarOpen)
                            .accessibilityHidden(true)
                    }
                    .background(alignment: .leading) {
                        // A narrow gradient avoids calculating a shadow for the entire moving screen.
                        if colorScheme == .dark {
                            LinearGradient(colors: [.clear, .black.opacity(0.24)],
                                           startPoint: .leading, endPoint: .trailing)
                                .frame(width: 24)
                                .ignoresSafeArea(edges: .vertical)
                                .offset(x: -sidebarDirection * 24)
                                .opacity(clamped)
                                .allowsHitTesting(false)
                        }
                    }
                    .overlay {
                        if sidebarOpen, let center = buttonPosition.center {
                            let origin = geometry.frame(in: .global).origin
                            closeSidebarButton.position(x: center.x - origin.x, y: center.y - origin.y)
                        }
                    }
                    .offset(x: sidebarDirection * width * sidebarProgress)
            }
            .background(AppPalette.surface.ignoresSafeArea())
            .simultaneousGesture(
                sidebarDrag(containerWidth: geometry.size.width, sidebarWidth: width),
                including: !reduceMotion && (sidebarOpen || canReveal) ? .all : .subviews
            )
        }
        .onChange(of: sidebarOpen) { open in
            if open {
                if sidebarDragPhase != .tracking { resignInput() }
                Haptics.impact(.soft, intensity: 0.5)
            }
            settle()
        }
        .onChange(of: sidebarDragActive) { active in
            guard !active else { return }
            if sidebarDragPhase == .tracking { settle() }
            else if sidebarDragPhase == .ignored { sidebarDragPhase = .idle }
        }
    }

    private var foreground: some View {
        content
            .environment(\.sidebarToolbar, SidebarToolbarContext(
                isOpen: sidebarOpen, dragging: sidebarDragPhase == .tracking, position: buttonPosition
            ))
            .background(AppPalette.canvas.ignoresSafeArea())
            .allowsHitTesting(!sidebarOpen)
            .accessibilityHidden(sidebarOpen)
    }

    private var closeSidebarButton: some View {
        Button(action: { sidebarOpen = false }) {
            Label("Close navigation", systemImage: "xmark")
                .labelStyle(.iconOnly)
                .font(.subheadline)
                .foregroundStyle(AppPalette.accent)
                .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                .contentShape(Circle())
        }
        .buttonStyle(TactileButtonStyle(pressedScale: 0.94))
        .accessibilityAction(.escape) { sidebarOpen = false }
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
                if (target >= 0.5) == sidebarOpen {
                    settle()
                } else {
                    sidebarOpen = target >= 0.5
                }
            }
    }

    private func dragProgress(travel: CGFloat, sidebarWidth: CGFloat) -> CGFloat {
        (sidebarOpen ? 1 : 0) + travel / max(1, sidebarWidth)
    }

    private func settle() {
        sidebarDragPhase = .idle
        crossedDragThreshold = sidebarOpen
        let animation: Animation = reduceMotion
            ? .easeInOut(duration: 0.18)
            : .interactiveSpring(response: 0.28, dampingFraction: 0.9, blendDuration: 0)
        withAnimation(animation) {
            sidebarProgress = sidebarOpen ? 1 : 0
        }
    }

    private func resignInput() {
        // Resign the active input while preserving its draft or search query.
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
