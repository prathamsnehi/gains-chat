import SwiftUI

struct SidebarButton: ToolbarContent {
    var action: () -> Void
    @Environment(\.sidebarToolbar) private var toolbar
    @Environment(\.isSectionActive) private var isSectionActive
    @ScaledMetric(relativeTo: .body) private var topWidth: CGFloat = 18
    @ScaledMetric(relativeTo: .body) private var bottomWidth: CGFloat = 12

    var body: some ToolbarContent {
        let active = isSectionActive
        ToolbarItem(placement: .topBarLeading) {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4.5) {
                    Capsule().frame(width: min(topWidth, 24), height: 1.9)
                    Capsule().frame(width: min(bottomWidth, 16), height: 1.9)
                }
                .foregroundStyle(.primary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
                .opacity(toolbar.isOpen ? 0 : 1)
                .onGeometryChange(for: CGPoint?.self) { proxy in
                    guard active else { return nil }
                    let frame = proxy.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: { center in
                    if let center { toolbar.reportCenter(center) }
                }
            }
            .accessibilityLabel("Open navigation")
        }
    }
}

struct SidebarToolbarContext {
    var isOpen = false
    var reportCenter: (CGPoint) -> Void = { _ in }
}

extension EnvironmentValues {
    var sidebarToolbar: SidebarToolbarContext {
        get { self[SidebarToolbarKey.self] }
        set { self[SidebarToolbarKey.self] = newValue }
    }

    private enum SidebarToolbarKey: EnvironmentKey {
        static var defaultValue: SidebarToolbarContext { SidebarToolbarContext() }
    }
}
