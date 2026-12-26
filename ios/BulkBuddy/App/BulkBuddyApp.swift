import SwiftData
import SwiftUI

@main
struct BulkBuddyApp: App {
    @State private var app = AppModel()
    private let storage = Storage.open()

    var body: some Scene {
        WindowGroup {
            switch storage {
            case .success(let container):
                RootView()
                    .environment(app)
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
