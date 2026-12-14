import Foundation

/// Only the current user message can authorize a change. History supplies targets.
public enum ChatIntent: String, Codable, Sendable {
    case read, shorthand, chooseSet, log, create, update, delete, deleteGroup, bodyweight, undo

    public static func classify(_ text: String) -> Self {
        let line = text.lowercased().replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        func matches(_ pattern: String) -> Bool {
            line.range(of: pattern, options: .regularExpression) != nil
        }
        if line.contains("?") || matches(#"\b(don't|dont|didn't|didnt|do not|never|not|without|no need|stop|avoid|if|would|could|should|can|may|might|will|why|when|where|who|what|how|which|example|hypothetical|suppose|imagine|plan|planning|planned|goal|target|tomorrow|next|history|progress|show|compare|estimate|recommend|thinking|want to try)\b"#)
            || matches(#"^(is|are|was|were|do|does|did|has|have|had|tell|explain)\b"#) { return .read }

        if matches(#"^(please )?(undo|revert)( that| it| the last (change|action))?[.!]?$"#) { return .undo }
        if matches(#"^(please )?keep (only )?(the )?(first|original|second|last|newest|oldest)( one| entry| set)?[.!]?$"#) { return .delete }
        if matches(#"^(please )?(delete|remove|erase|discard|drop|clear)\b"#) {
            return matches(#"\b(both|all|two|these|those|them|duplicates|sets|entries|records|and)\b"#) ? .deleteGroup : .delete
        }
        if matches(#"^(please )?(actually|correction|correct|change|update|edit|fix|make (it|that)|i meant|meant|it was|that was|the (first|second|last) one was)\b"#)
            || matches(#"\b(instead|was wrong)\b"#) { return .update }
        if matches(#"\b(body ?weight|i weigh|weighed in)\b"#),
           !matches(#"\bbody ?weight\s+(dips?|pull[ -]?ups?|push[ -]?ups?|squats?|chin[ -]?ups?)\b"#) {
            return matches(#"^(please )?(set|log|save|record|add|my body ?weight|body ?weight|i weigh|weighed in)\b"#) ? .bodyweight : .read
        }
        if matches(#"\b(?:[2-9]|[1-9]\d+)\s*sets?\b"#) { return .chooseSet }
        if matches(#"^(please )?(create|add|make)\b.*\bexercise\b"#) && !matches(#"\b(log|record|save)\b"#) { return .create }
        if matches(#"^(please )?(log|add|save|record|track|i did|i just did)\b"#)
            || matches(#"^(please )?create\b.*\b(log|record|save)\b"#) { return .log }
        if matches(#"\b(delete|remove|undo|erase|log|add|save|record|edit|change|correct|update|did|instead|wrong|last|yesterday|today|good|bad|possible|enough|want|try|trying|was|think|better|more|less|and then)\b"#) {
            return .read
        }
        // A bare log has a movement followed by numbers and optional units/reps.
        // Do not turn arbitrary prose containing two numbers into a new exercise.
        guard matches(#"^[\p{L}][\p{L}\s'’-]*,?\s+-?\d"#),
              !matches(#"^(i|we|you|he|she|they|my|your|please|thanks|ok|okay|yes|no|maybe|thinking|trying|consider|supposing|aiming|planning|imagine|remember|ignore|forget|avoid)\b"#),
              !matches(#"\b(and|or)\b.*\b(bench|squat|curl|press|row|deadlift)\b"#),
              let start = line.firstIndex(where: \.isNumber),
              line[start...].split(whereSeparator: { !$0.isLetter }).allSatisfy({
                  ["lb","lbs","pound","pounds","kg","kgs","kilogram","kilograms","s","for","rep","reps",
                   "r","x","set","sets","then","and","of"].contains($0)
              }),
              matches(#"\d\s*(?:reps?|r|kg|kgs|lbs?|pounds?|kilograms?)?[.!]?$"#)
        else { return .read }
        return .shorthand
    }
}
