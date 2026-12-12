import Foundation

struct GlanceBucket: Equatable, Identifiable {
    var id: String
    var start: Date
    var axisLabel: String
    var volume: Double
    var spansWeek: Bool
}
