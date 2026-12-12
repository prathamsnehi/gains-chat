import Foundation

enum FloorMetric: String, CaseIterable, Identifiable {
    case heaviest
    case oneRepMax
    case bestSet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .heaviest: "Heaviest Weight"
        case .oneRepMax: "One Rep Max"
        case .bestSet: "Best Set"
        }
    }
}
