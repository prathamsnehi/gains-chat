import Foundation
import GainsCore

struct ChatMessage: Equatable, Identifiable {
    enum Role: String { case user, assistant }
    enum Attachment: Codable, Equatable {
        case record(String, before: LiftRecord?)
        case deleted(LiftRecord)
        case preview
        case receipt
        case form(String, Bool)
        case history(String, [String])
        case progress(String, String)
        case choices([String])
        case exercise(String)
        case retry(String)
    }
    var id: String
    var role: Role
    var text: String
    var createdAt: Date
    var attachment: Attachment?
    var operationTurn: String?
    var insight: Insight?
    var action: WorkoutChange?
    var status: Status?
    var readOnly: Bool?
    var awaitingReply: Bool?

    enum Status: String, Codable {
        case proposed, pending, committed, undoing, undone, cancelled, failed
    }

    struct Insight: Codable, Equatable {
        var text: String
        var inputDigest: Data
    }

    // Keep the original Core Data model readable across app versions.
    private struct Contents: Codable {
        var text: String
        var attachment: Attachment?
        var operationTurn: String?
        var insight: Insight?
        var action: WorkoutChange?
        var status: Status?
        var readOnly: Bool?
        var intent: String? = nil
        var awaitingReply: Bool?
    }
    private static let prefix = "\u{001e}GainsChat/1:"
    var storedText: String {
        guard attachment != nil || operationTurn != nil || readOnly != nil || awaitingReply != nil || action != nil || text.hasPrefix(Self.prefix),
              let data = try? JSONEncoder().encode(Contents(text: text, attachment: attachment, operationTurn: operationTurn,
                insight: insight, action: action, status: status, readOnly: readOnly, awaitingReply: awaitingReply)) else { return text }
        return Self.prefix + data.base64EncodedString()
    }
    mutating func decodeStoredText() {
        guard text.hasPrefix(Self.prefix),
              let data = Data(base64Encoded: String(text.dropFirst(Self.prefix.count))),
              let value = try? JSONDecoder().decode(Contents.self, from: data) else { return }
        text = value.text
        if role == .user {
            readOnly = value.readOnly ?? (value.intent == "read" ? true : nil)
            awaitingReply = value.awaitingReply
            return
        }
        action = value.action
        status = value.status
        attachment = value.attachment
        operationTurn = value.operationTurn
        insight = value.insight
    }
}
