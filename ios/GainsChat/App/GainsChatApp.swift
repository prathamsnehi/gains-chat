import SwiftUI

@main
struct GainsChatApp: App {
    private let launchTraining: TrainingStore?
    private let launchChat: ChatStore?

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--workout-ui-test") {
            let storeName = ProcessInfo.processInfo.environment["GAINS_UI_TEST_STORE"] ?? "GainsChatUITest"
            let training = TrainingStore(
                persistence: PersistenceController(localDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(storeName)),
                defaults: UserDefaults(suiteName: storeName)!)
            self.launchTraining = training
            self.launchChat = Self.workoutUITestChat(training)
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

    #if DEBUG
    private struct UITestSet: Decodable {
        let exercise: String
        let weight: Double
        let reps: Double
    }

    private struct UITestRemoval: Decodable {
        let exercise: String
        let count: Int
    }

    private static func workoutUITestChat(_ training: TrainingStore) -> ChatStore {
        let data = Data((ProcessInfo.processInfo.environment["GAINS_UI_TEST_SETS"] ?? "{}").utf8)
        let fixtures = (try? JSONDecoder().decode([String: UITestSet].self, from: data)) ?? [:]
        let removalData = Data((ProcessInfo.processInfo.environment["GAINS_UI_TEST_REMOVALS"] ?? "{}").utf8)
        let removals = (try? JSONDecoder().decode([String: UITestRemoval].self, from: removalData)) ?? [:]
        for name in Set(fixtures.values.map(\.exercise)) where !training.exercises.contains(where: { $0.name == name }) {
            try? training.addExercise(name: name, factorsBodyweight: false)
        }
        var client = ChatClient.offline()
        client.fixture = { input in
            let prompt = input.last { $0["role"] as? String == "user" }?["content"] as? String ?? ""
            if let removal = removals[prompt], removal.count > 0,
               let exercise = training.exercises.first(where: { $0.name == removal.exercise }) {
                let ids = training.history(exercise.id).prefix(removal.count).map(\.id)
                if let latest = ids.first {
                    let fields: ChatClient.Item = ids.count == 1 ? ["set_id": latest] : ["set_ids": ids]
                    let args = String(decoding: try JSONSerialization.data(withJSONObject: fields), as: UTF8.self)
                    return [["type": "function_call", "name": ids.count == 1 ? "delete_set" : "delete_sets",
                             "call_id": "ui-test-removal", "arguments": args]]
                }
            }
            guard let set = fixtures[prompt], let exercise = training.exercises.first(where: { $0.name == set.exercise }) else {
                return [["content": [["text": "Which top set should I keep?"]]]]
            }
            let fields: ChatClient.Item = ["exercise_id": exercise.id, "weight": set.weight, "reps": set.reps, "unit": "lb"]
            let args = String(decoding: try JSONSerialization.data(withJSONObject: fields), as: UTF8.self)
            return [["type": "function_call", "name": "log_set", "call_id": "ui-test", "arguments": args]]
        }
        return ChatStore(training: training, client: client)
    }
    #endif
}
