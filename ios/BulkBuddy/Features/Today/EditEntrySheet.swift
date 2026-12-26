import BulkBuddyCore
import SwiftData
import SwiftUI

struct EditEntrySheet: View {
    let entry: EntryRecord
    let onDelete: (EntryRecord) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack {
            AmountView(food: food, grams: entry.grams, meal: entry.mealValue, submit: "Speichern") { grams, meal, nutrients in
                app.write(context) {
                    entry.grams = grams
                    entry.meal = meal.rawValue
                    entry.nutrients = nutrients
                }
                dismiss()
            } footer: {
                Button("Eintrag löschen", role: .destructive) {
                    dismiss()
                    onDelete(entry)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } } }
        }
    }

    /// Name und Werte aus dem Eintrag, Portionen aus dem Katalog.
    private var food: Food {
        Food(id: entry.foodID, name: entry.name, portions: app.catalog?.foodByID[entry.foodID]?.portions ?? [], per100: entry.per100)
    }
}
