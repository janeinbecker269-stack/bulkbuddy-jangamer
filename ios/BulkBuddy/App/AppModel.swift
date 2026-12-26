import BulkBuddyCore
import SwiftUI

enum AppTab: Hashable { case today, training, progress, profile }

/// Zustand, den die ganze App teilt: Lebensmittelkatalog und kurze Meldungen.
@Observable
final class AppModel {
    struct Notice: Identifiable {
        let id = UUID()
        let text: String
        var undo: (() -> Void)?
    }

    private(set) var catalog: Catalog?
    private(set) var catalogFailed = false
    var notice: Notice?
    var tab = AppTab.today

    func loadCatalog() async {
        guard catalog == nil else { return }
        do {
            catalog = try await Task.detached(priority: .userInitiated) { try Catalog.load() }.value
        } catch {
            catalogFailed = true
        }
    }

    func show(_ text: String, undo: (() -> Void)? = nil) {
        withAnimation(.snappy) { notice = Notice(text: text, undo: undo) }
    }
}
