import Foundation

public enum ExerciseBackup {
    public enum Failure: LocalizedError {
        case unsupportedVersion(Int)
        case invalidData

        public var errorDescription: String? {
            switch self {
            case .unsupportedVersion(let version):
                "This app can’t read exercise file version \(version). Try updating Gains Chat."
            case .invalidData:
                "The exercise data is incomplete or invalid. Check the file and try again."
            }
        }
    }

    private struct Header: Decodable {
        let schemaVersion: Int
    }

    private struct Version2: Codable {
        let schemaVersion: Int
        let appVersion: String
        let buildNumber: String
        let exportedAt: Date
        let exercises: [KnownExercise]
        let lifts: [LiftRecord]
    }

    public static func encode(_ library: ImportedLibrary, appVersion: String, buildNumber: String) throws -> Data {
        try validate(library)
        let backup = Version2(schemaVersion: 2, appVersion: appVersion, buildNumber: buildNumber,
                              exportedAt: .now, exercises: library.exercises, lifts: library.lifts)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(backup)
    }

    public static func decode(_ data: Data) throws -> ImportedLibrary {
        let decoder = JSONDecoder()
        let library: ImportedLibrary
        do {
            switch try decoder.decode(Header.self, from: data).schemaVersion {
            case 1:
                library = try decoder.decode(Version1.self, from: data).library()
            case 2:
                decoder.dateDecodingStrategy = .millisecondsSince1970
                let backup = try decoder.decode(Version2.self, from: data)
                library = ImportedLibrary(exercises: backup.exercises, lifts: backup.lifts)
            case let version:
                throw Failure.unsupportedVersion(version)
            }
        } catch is DecodingError {
            throw Failure.invalidData
        }
        try validate(library)
        return library
    }

    private static func validate(_ library: ImportedLibrary) throws {
        func hasText(_ value: String) -> Bool {
            !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        var exerciseIDs = Set<String>()
        for exercise in library.exercises {
            guard hasText(exercise.id), hasText(exercise.name), exerciseIDs.insert(exercise.id).inserted,
                  exercise.aliases.allSatisfy({ hasText($0) && !$0.contains("\n") }) else {
                throw Failure.invalidData
            }
        }
        var liftIDs = Set<String>()
        for lift in library.lifts {
            guard hasText(lift.id), hasText(lift.exerciseName), liftIDs.insert(lift.id).inserted,
                  exerciseIDs.contains(lift.exerciseID), lift.hasValidLoadAndReps,
                  (Date.distantPast...Date.distantFuture).contains(lift.performedAt) else {
                throw Failure.invalidData
            }
        }
    }

    // The first migration files used exerciseId, ISO 8601 timestamps and no bodyweight fields.
    private struct Version1: Decodable {
        struct Exercise: Decodable {
            let id: String
            let name: String
            let aliases: [String]?
        }

        struct Lift: Decodable {
            let id: String
            let exerciseId: String
            let exerciseName: String
            let weight: Double
            let reps: Double
            let unit: WeightUnit
            let performedAt: String
        }

        let exercises: [Exercise]
        let lifts: [Lift]

        func library() throws -> ImportedLibrary {
            let fractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
            let records = try lifts.map { lift in
                guard let date = (try? fractional.parse(lift.performedAt)) ?? (try? Date(lift.performedAt, strategy: .iso8601)) else {
                    throw Failure.invalidData
                }
                return LiftRecord(id: lift.id, exerciseID: lift.exerciseId, exerciseName: lift.exerciseName,
                                  weight: lift.weight, reps: lift.reps, unit: lift.unit, performedAt: date)
            }
            return ImportedLibrary(
                exercises: exercises.map { KnownExercise(id: $0.id, name: $0.name, aliases: $0.aliases ?? []) },
                lifts: records
            )
        }
    }
}
