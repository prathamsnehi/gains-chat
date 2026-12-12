import SwiftUI

struct ChatView: View {
    @ObservedObject var session: OneSurfaceSession
    @ObservedObject var training: TrainingStore
    var openSidebar: () -> Void

    var body: some View {
        OneSurfaceView(session: session, unitLabel: training.unit.label, openSidebar: openSidebar)
    }
}
