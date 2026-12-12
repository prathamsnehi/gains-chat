import Foundation

struct TrendSample: Identifiable, Equatable {
    var date: Date
    var estimatedMax: Double

    var id: Date { date }
}
