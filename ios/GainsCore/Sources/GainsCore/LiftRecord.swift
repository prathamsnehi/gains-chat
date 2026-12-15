import Foundation

public struct LiftRecord: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var exerciseID: String
    public var exerciseName: String
    public var weight: Double
    public var reps: Double
    public var unit: WeightUnit
    public var performedAt: Date
    public var bodyweightSnapshot: Double?

    public var hasValidLoadAndReps: Bool {
        let load = LiftLoad.effective(weight: weight, snapshot: bodyweightSnapshot)
        return (bodyweightSnapshot.map { $0.isFinite && $0 > 0 } ?? true)
            && load.isFinite && load > 0 && reps > 0 && reps <= 100
    }

    public init(
        id: String,
        exerciseID: String,
        exerciseName: String,
        weight: Double,
        reps: Double,
        unit: WeightUnit,
        performedAt: Date,
        bodyweightSnapshot: Double? = nil
    ) {
        self.id = id
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.weight = weight
        self.reps = reps
        self.unit = unit
        self.performedAt = performedAt
        self.bodyweightSnapshot = bodyweightSnapshot
    }
}
