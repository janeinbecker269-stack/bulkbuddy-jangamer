import SwiftData
import SwiftUI

@main
struct BulkBuddyApp: App {
    @State private var app: AppModel
    @State private var training: TrainingStore?
    private let storage: Result<ModelContainer, Error>

    init() {
        let app = AppModel()
        let storage = Storage.open()
        self.storage = storage
        _app = State(initialValue: app)
        _training = State(initialValue: (try? storage.get()).map { TrainingStore(app: app, context: $0.mainContext) })
    }

    var body: some Scene {
        WindowGroup {
            switch storage {
            case .success(let container):
                RootView()
                    .environment(app)
                    .environment(training)
                    .modelContainer(container)
                    .tint(.brand)
            case .failure:
                // Bewusst nichts löschen: Die Daten könnten noch zu retten sein.
                ContentUnavailableView("Deine Daten lassen sich nicht öffnen", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text("Es wurde nichts gelöscht. Starte das iPhone neu und prüfe, ob genug Speicher frei ist."))
            }
        }
    }
}
