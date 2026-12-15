enum AsciiPulseStyle: Equatable {
    /// Matches the reveal branch in AsciiPulse.metal.
    static let revealDuration: Double = 2.2

    static let loggedSetDuration = 1.38

    case loggedSet
    /// A curved crest of squares rises over a card, smears it, then fades from the center.
    case reveal
    /// A slow, dim field behind an empty state.
    case ambient

    var raw: Float {
        switch self {
        case .reveal: 0
        case .ambient: 2
        case .loggedSet: 3
        }
    }
}
