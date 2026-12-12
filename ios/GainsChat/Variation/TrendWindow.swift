import Foundation

enum TrendWindow: String, CaseIterable, Identifiable {
    case week
    case month

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        }
    }

    var currentName: String {
        switch self {
        case .week: "This week"
        case .month: "These 30 days"
        }
    }

    var currentPhrase: String {
        switch self {
        case .week: "this week"
        case .month: "these 30 days"
        }
    }

    var priorName: String {
        switch self {
        case .week: "prior week"
        case .month: "prior 30 days"
        }
    }

    var dayCount: Int {
        switch self {
        case .week: 7
        case .month: 30
        }
    }

    var bucketCount: Int {
        switch self {
        case .week: 8
        case .month: 6
        }
    }
}
