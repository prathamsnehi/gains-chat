import Foundation
import Testing
@testable import GainsCore

struct ExerciseBackupTests {
    private let version1 = """
    {
      "schemaVersion": 1,
      "exercises": [{"id": "builtin:row", "name": "Row", "aliases": ["bb row"]}],
      "lifts": [
        {"id": "a", "exerciseId": "builtin:row", "exerciseName": "Row", "weight": 60.5,
         "reps": 6.5, "unit": "kg", "performedAt": "2026-10-04T12:00:00.123Z"},
        {"id": "b", "exerciseId": "builtin:row", "exerciseName": "Row", "weight": 125,
         "reps": 8, "unit": "lb", "performedAt": "2026-10-05T12:00:00Z"}
      ]
    }
    """

    @Test func readsMigrationFile() throws {
        let library = try ExerciseBackup.decode(Data(version1.utf8))
        #expect(library.exercises == [KnownExercise(id: "builtin:row", name: "Row", aliases: ["bb row"])])
        #expect(library.lifts.map(\.unit) == [.kg, .lb])
        #expect(library.lifts.map(\.reps) == [6.5, 8])
        #expect(abs(library.lifts[1].performedAt.timeIntervalSince(library.lifts[0].performedAt) - 86_399.877) < 0.0001)
    }

    @Test func roundTripPreservesBodyweightAndVersions() throws {
        let exercise = KnownExercise(id: "pull", name: "Pull-up", aliases: ["chin"], factorsBodyweight: true)
        let lift = LiftRecord(id: "set", exerciseID: "pull", exerciseName: "Pull-up", weight: -10,
                              reps: 4.5, unit: .kg, performedAt: Date(timeIntervalSince1970: 1_760_000_000.125),
                              bodyweightSnapshot: 75)
        let library = ImportedLibrary(exercises: [exercise], lifts: [lift])
        let data = try ExerciseBackup.encode(library, appVersion: "3.2.1", buildNumber: "21")
        let fields = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(fields["schemaVersion"] as? Int == 2)
        #expect(fields["appVersion"] as? String == "3.2.1")
        #expect(fields["buildNumber"] as? String == "21")
        #expect(fields["exportedAt"] != nil)
        #expect(try ExerciseBackup.decode(data) == library)
    }

    @Test func rejectsInvalidFilesAsAWhole() {
        for input in [
            "invalid",
            version1.replacingOccurrences(of: "2026-10-05T12:00:00Z", with: "yesterday"),
            version1.replacingOccurrences(of: #""id": "b""#, with: #""id": "a""#),
            version1.replacingOccurrences(of: #""id": "builtin:row""#, with: #""id": "other""#),
            version1.replacingOccurrences(of: #""weight": 125"#, with: #""weight": 0"#),
            version1.replacingOccurrences(of: #""reps": 8"#, with: #""reps": 101"#),
            version1.replacingOccurrences(of: #""lb""#, with: #""stone""#)
        ] {
            #expect(throws: ExerciseBackup.Failure.self) { try ExerciseBackup.decode(Data(input.utf8)) }
        }
    }

    @Test func rejectsUnknownVersionBeforeReadingRecords() throws {
        do {
            _ = try ExerciseBackup.decode(Data(#"{"schemaVersion": 99}"#.utf8))
            Issue.record("Expected an unsupported schema error")
        } catch ExerciseBackup.Failure.unsupportedVersion(let version) {
            #expect(version == 99)
        }
    }
}
