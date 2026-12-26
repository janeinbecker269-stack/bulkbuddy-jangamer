import BulkBuddyCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

nonisolated struct BackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct BackupView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @State private var document: BackupDocument?
    @State private var isExporting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Deine Daten liegen nur auf diesem iPhone. Sichere sie ab und zu als Datei. Das Format passt auch zur BulkBuddy-Web-App, so kannst du deine Daten hierher umziehen.")
                Button("Backup sichern") {
                    do {
                        var backup = try context.makeBackup()
                        backup.lastBackup = .today
                        document = BackupDocument(data: try backup.data())
                        isExporting = true
                    } catch { app.show("Das Backup konnte nicht erstellt werden.") }
                }
                .buttonStyle(.big)
                BackupImportButton(title: "Backup einspielen")
            }
            .padding(16)
        }
        .background(Color.background)
        .navigationTitle("Backup").navigationBarTitleDisplayMode(.inline)
        .fileExporter(isPresented: $isExporting, document: document, contentType: .json, defaultFilename: "bulkbuddy-backup-\(Day.today)") { result in
            switch result {
            case .success: if app.write(context, { try context.setLastBackup(.today) }) { app.show("Backup gesichert") }
            case .failure: app.show("Das Backup konnte nicht gesichert werden.")
            }
        }
    }
}

/// Backup wählen, prüfen und erst nach Bestätigung einspielen.
struct BackupImportButton: View {
    let title: String
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @State private var isPicking = false
    @State private var pending: Backup?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(title) { isPicking = true }.buttonStyle(.soft)
            if let error { Text(error).font(.subheadline).foregroundStyle(.red) }
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let hasAccess = url.startAccessingSecurityScopedResource()
                defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
                pending = try Backup.parse(Data(contentsOf: url))
                error = nil
            } catch let e as BackupError { error = e.errorDescription } catch { self.error = "Die Datei konnte nicht gelesen werden." }
        }
        .alert("Backup einspielen?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending) { backup in
            Button("Ersetzen", role: .destructive) { if app.write(context, { try context.restore(backup) }) { app.show("Backup eingespielt") } }
            Button("Abbrechen", role: .cancel) {}
        } message: { b in
            Text("Enthalten sind \(b.entries.count) Einträge, \(b.weights.count) Messungen und \(b.workouts.count) Trainings. Alles, was gerade auf diesem iPhone ist, wird ersetzt.\(b.workouts.isEmpty ? "" : " Trainings werden übernommen, sind hier aber noch nicht sichtbar.")")
        }
    }
}
