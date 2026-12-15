import GainsCore
import SwiftUI
import UniformTypeIdentifiers

struct ExerciseDataButtons: View {
    @ObservedObject var training: TrainingStore
    @State private var choosingFile = false
    @State private var reading = false
    @State private var pending: ImportedLibrary?
    @State private var confirmingImport = false
    @State private var exporting = false
    @State private var document: ExerciseDocument?
    @State private var notice: Notice?

    private struct Notice: Identifiable {
        let title: String
        let message: String
        var id: String { title }
    }

    var body: some View {
        Button(reading ? "Reading File…" : "Import Exercise Data") { choosingFile = true }
            .disabled(reading)
            .fileImporter(isPresented: $choosingFile, allowedContentTypes: [.json]) { result in
                Task { await readFile(result) }
            }
            .confirmationDialog("Import exercise data?", isPresented: $confirmingImport,
                                titleVisibility: .visible, presenting: pending) { library in
                Button("Import") { importData(library) }
                Button("Cancel", role: .cancel) { pending = nil }
            } message: { library in
                Text("This file contains \(summary(library.exercises.count, library.lifts.count)). Existing records won’t be changed.")
            }
            .alert(item: $notice) { notice in
                Alert(title: Text(notice.title), message: Text(notice.message))
            }

        Button("Export Exercise Data", action: exportData)
            .disabled(reading || (training.exercises.isEmpty && training.lifts.isEmpty))
            .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                          defaultFilename: "Gains Chat \(WorkoutDay.string(.now))") { result in
                document = nil
                if case .failure(let error) = result { report(error, title: "Export Failed") }
            }
    }

    private func readFile(_ result: Result<URL, Error>) async {
        reading = true
        defer { reading = false }
        do {
            pending = try await ExerciseDocument.read(from: result.get())
            confirmingImport = true
        } catch {
            report(error, title: "Import Failed")
        }
    }

    private func importData(_ library: ImportedLibrary) {
        pending = nil
        do {
            let added = try training.importExercises(library)
            let message = added.exercises == 0 && added.lifts == 0
                ? "There’s nothing new to import."
                : "Added \(summary(added.exercises, added.lifts))."
            notice = Notice(title: "Import Complete", message: message)
        } catch {
            report(error, title: "Import Failed")
        }
    }

    private func exportData() {
        do {
            document = ExerciseDocument(library: try training.persistence.fetchLibrary())
            exporting = true
        } catch {
            report(error, title: "Export Failed")
        }
    }

    private func report(_ error: Error, title: String) {
        guard (error as? CocoaError)?.code != .userCancelled else { return }
        notice = Notice(title: title, message: error.localizedDescription)
    }

    private func summary(_ exercises: Int, _ sets: Int) -> String {
        let exerciseText = exercises == 1 ? "1 exercise" : "\(exercises) exercises"
        let setText = sets == 1 ? "1 set" : "\(sets) sets"
        return "\(exerciseText) and \(setText)"
    }
}
