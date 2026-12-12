import SwiftUI

struct OneSurfaceView: View {
    @ObservedObject var session: OneSurfaceSession
    var unitLabel: String
    var openSidebar: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppMetrics.stack) {
                    Text("Sample session")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Sample session. Example sets, not the phone's log.")
                    DenseChatStrip(session: session, unitLabel: unitLabel)
                    SessionBoard(session: session, unitLabel: unitLabel)
                }
                .padding(.horizontal, AppMetrics.inset)
                .padding(.vertical, 8)
            }
            .accessibilityIdentifier("oneSurface")
            .scrollDismissesKeyboard(.interactively)
            .background(AppPalette.canvas)
            .navigationTitle(session.exerciseName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { SidebarButton(action: openSidebar) }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    NextSetLogger(session: session, unitLabel: unitLabel)
                    SurfaceAskField(session: session)
                }
                .padding(.horizontal, AppMetrics.inset)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity)
                .background(AppPalette.surface.ignoresSafeArea(edges: .bottom))
            }
        }
    }
}

#Preview {
    OneSurfaceView(session: OneSurfaceSession(), unitLabel: "lb", openSidebar: {})
}
