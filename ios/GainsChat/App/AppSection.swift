enum AppSection: CaseIterable {
    case chat
    case logs
    case progress
    case settings

    var title: String {
        switch self {
        case .chat: "Chat"
        case .logs: "Log"
        case .progress: "Progress"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .chat: "bubble.left"
        case .logs: "list.bullet"
        case .progress: "chart.xyaxis.line"
        case .settings: "gearshape"
        }
    }
}
