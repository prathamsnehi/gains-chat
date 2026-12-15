import Foundation
import GainsCore

@MainActor
struct ChatClient {
    typealias Item = [String: Any]
    var endpoint: URL
    var token: @MainActor () async throws -> String
    var session: URLSession = .shared

    #if DEBUG
    var fixture: (([Item]) throws -> [Item])?

    static func offline() -> Self {
        Self(endpoint: URL(string: "https://simulator.invalid/chat")!,
             token: { throw URLError(.notConnectedToInternet) })
    }
    #endif

    static func live() -> Self {
        let url = Bundle.main.object(forInfoDictionaryKey: "ChatEndpoint") as? String
        #if DEBUG || INTERNAL_BETA
        let expected = "https://us-central1-gains-chat-beta.cloudfunctions.net/chat"
        #else
        let expected = "https://us-central1-gains-chat.cloudfunctions.net/chat"
        #endif
        guard let url, url == expected, let endpoint = URL(string: url) else {
            return Self(endpoint: URL(string: "https://unconfigured.invalid/chat")!,
                        token: { throw URLError(.badURL) })
        }
        return Self(endpoint: endpoint,
                    token: { try await AppCheckController.shared.token() })
    }

    private func request(body: Item) async throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 65
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let appCheckToken = try await token()
        if !appCheckToken.isEmpty {
            request.setValue(appCheckToken, forHTTPHeaderField: "X-Firebase-AppCheck")
        }
        try Task.checkCancellation()
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    // Use the read-only question endpoint. Only ordered measurements leave the device.
    func summarize(_ analysis: SetAnalysis) async throws -> String? {
        let lifts: [Item] = analysis.records.enumerated().map { index, record in
            let lift = record.converted(to: analysis.unit)
            var item: Item = ["exerciseName": "Top set", "performedAt": "Session \(index + 1)",
                              "weight": lift.weight, "reps": lift.reps, "unit": lift.unit.rawValue]
            item["bodyweightSnapshot"] = lift.bodyweightSnapshot
            return item
        }
        let estimates = analysis.records.map { record in
            guard let value = record.estimate(unit: analysis.unit, formula: analysis.formula) else { return "N/A" }
            return String((value * 10).rounded() / 10)
        }
        let prompt = """
        These are consecutive top sets of one exercise, oldest to newest. Estimated 1RMs in \(analysis.unit.label) in order: \(estimates.joined(separator: ", ")).
        Compare the newest set with the recent trend in reps, load or estimated 1RM. Write one plain 6–7 word observation directly to the lifter. No advice, weight recommendations, headings, or Markdown.
        """
        let request = try await request(body: ["text": prompt, "lifts": lifts])
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try JSONSerialization.jsonObject(with: data) as? Item,
              let message = json["message"] as? String else { return nil }
        let words = message.split(whereSeparator: \.isWhitespace)
        guard (2...10).contains(words.count), message.count <= 72 else { return nil }
        return words.joined(separator: " ")
    }

    enum Failure: String, Error {
        case oversized, malformed, incomplete, provider, loopLimit
    }

    func stream(input: [Item], unit: String, mode: WorkoutTool.Mode, event: (String, Item) throws -> Void) async throws -> [Item] {
        #if DEBUG
        if let fixture { return try fixture(input) }
        #endif
        guard try JSONSerialization.data(withJSONObject: input).count <= 300_000 else { throw Failure.oversized }
        var request = try await request(body: ["input": input, "displayUnit": unit, "localDate": WorkoutDay.string(.now),
                                               "toolVersion": 3, "mode": mode.rawValue])
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        let (bytes, response) = try await session.bytes(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode
        if let status, status == 429 || (500...599).contains(status) { throw Failure.provider }
        guard status == 200 else { throw URLError(.badServerResponse) }
        for try await line in bytes.lines where line.hasPrefix("data:") {
            try Task.checkCancellation()
            let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" { break }
            guard let item = try? JSONSerialization.jsonObject(with: Data(payload.utf8)) as? Item,
                  let type = item["type"] as? String else { throw Failure.malformed }
            try event(type, item)
            if type == "response.completed", let response = item["response"] as? Item,
               let output = response["output"] as? [Item] { return output }
            if type == "response.completed" { throw Failure.malformed }
            if type == "response.incomplete" { throw Failure.incomplete }
            if type == "response.failed" || type == "error" { throw Failure.provider }
        }
        throw URLError(.networkConnectionLost)
    }
}
