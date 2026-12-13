import SwiftUI

@main
struct GainsChatApp: App {
    private let launchTraining: TrainingStore?
    private let launchChat: ChatStore?

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--workout-ui-test") {
            let training = TrainingStore(
                persistence: PersistenceController(localDirectory: FileManager.default.temporaryDirectory.appendingPathComponent("GainsChatUITest")),
                defaults: UserDefaults(suiteName: "GainsChatUITest")!)
            self.launchTraining = training
            self.launchChat = ChatStore(training: training, client: .offline())
        } else {
            self.launchTraining = nil
            self.launchChat = nil
        }
        #else
        self.launchTraining = nil
        self.launchChat = nil
        #endif
    }

    var body: some Scene {
        WindowGroup {
            if let launchTraining {
                RootNavigationView(training: launchTraining, chat: launchChat)
            } else {
                RootNavigationView()
            }
        }
    }
}
