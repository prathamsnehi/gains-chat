import SwiftUI

@main
struct GainsChatApp: App {
    #if DEBUG
    private static let testStore = "GainsChatUITest-\(UUID().uuidString)"
    #endif

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--workout-ui-test") {
                RootNavigationView(training: TrainingStore(
                    persistence: PersistenceController(localDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(Self.testStore)),
                    defaults: UserDefaults(suiteName: Self.testStore)!))
            } else { RootNavigationView() }
            #else
            RootNavigationView()
            #endif
        }
    }
}
