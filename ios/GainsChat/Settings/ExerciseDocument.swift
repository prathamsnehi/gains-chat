import Foundation
import GainsCore
import SwiftUI
import UniformTypeIdentifiers

struct ExerciseDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    let library: ImportedLibrary

    init(library: ImportedLibrary) {
        self.library = library
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw ExerciseBackup.Failure.invalidData }
        library = try ExerciseBackup.decode(data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
            throw CocoaError(.fileWriteUnknown)
        }
        let data = try ExerciseBackup.encode(library, appVersion: version, buildNumber: build)
        return FileWrapper(regularFileWithContents: data)
    }

    static func read(from url: URL) async throws -> ImportedLibrary {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try ExerciseBackup.decode(Data(contentsOf: url, options: .mappedIfSafe))
    }
}
