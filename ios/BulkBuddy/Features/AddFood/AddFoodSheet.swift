import BulkBuddyCore
import SwiftData
import SwiftUI

struct AddFoodSheet: View {
    let day: Day
    let meal: Meal
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @Query(sort: \OwnFoodRecord.name) private var ownFoods: [OwnFoodRecord]
    @Query private var latest: [EntryRecord]
    @State private var path: [Step] = []
    @State private var query = ""
    @State private var results: [Food] = []
    @State private var searchedFor = ""

    enum Step: Hashable {
        case amount(Food)
        case ownFood(name: String)
    }

    init(day: Day, meal: Meal) {
        (self.day, self.meal) = (day, meal)
        var recent = FetchDescriptor<EntryRecord>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        recent.fetchLimit = 200
        _latest = Query(recent)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    Button("Eigenes Lebensmittel anlegen", systemImage: "plus") { path = [.ownFood(name: trimmed)] }
                }
                if trimmed.isEmpty {
                    let recent = recentFoods
                    if recent.isEmpty {
                        Text("Such zum Beispiel nach „Haferflocken“ oder „Magerquark“. Was du einträgst, erscheint künftig hier.").foregroundStyle(Color.muted)
                    } else {
                        Section("Zuletzt gegessen") { ForEach(recent.map(\.food)) { row($0) } }
                    }
                } else if !results.isEmpty {
                    Section { ForEach(results) { row($0) } }
                } else if searchedFor == trimmed {
                    Text("Nichts zu „\(trimmed)“ gefunden. Leg es als eigenes Lebensmittel an.").foregroundStyle(Color.muted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.background)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Lebensmittel suchen")
            .autocorrectionDisabled()
            .navigationTitle(meal.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } } }
            .navigationDestination(for: Step.self) { step in
                switch step {
                case .amount(let food):
                    AmountView(food: food, grams: recentFoods.first { $0.food.id == food.id }?.grams ?? food.usualGrams, meal: meal, submit: "Eintragen") { add(food, $0, $1, $2) }
                case .ownFood(let name):
                    OwnFoodForm(name: name, per100: nil, submit: "Speichern und Menge wählen") { name, per100 in
                        let record = OwnFoodRecord(name: name, per100: per100)
                        if app.write(context, { context.insert(record) }) { path = [.amount(record.food)] }
                    }
                }
            }
            .task(id: query) { await search() }
        }
        .tint(.brand)
    }

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func row(_ food: Food) -> some View {
        NavigationLink(value: Step.amount(food)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(food.name)
                Text("\(Format.summary(food.per100)) pro 100 g\(food.isOwn ? " · eigenes" : "")").font(.subheadline).foregroundStyle(Color.muted)
            }
        }
    }

    /// Sucht abseits des Haupt-Threads. Ein neuer Buchstabe bricht die alte Suche ab.
    private func search() async {
        let text = trimmed
        guard !text.isEmpty, let index = app.catalog?.search else { results = []; return }
        let own = ownFoods.map(\.food)
        try? await Task.sleep(for: .milliseconds(80))
        guard !Task.isCancelled else { return }
        let found = await Task.detached(priority: .userInitiated) { index.adding(own).find(text) }.value
        guard !Task.isCancelled else { return }
        (results, searchedFor) = (found, text)
    }

    /// Jedes zuletzt gegessene Lebensmittel einmal, mit der letzten Menge.
    private var recentFoods: [(food: Food, grams: Double)] {
        var seen = Set<String>()
        let own = Dictionary(ownFoods.map { ($0.id, $0.food) }, uniquingKeysWith: { a, _ in a })
        return latest.compactMap { e in
            guard seen.count < 15, let food = app.catalog?.foodByID[e.foodID] ?? own[e.foodID], seen.insert(e.foodID).inserted else { return nil }
            return (food, e.grams)
        }
    }

    private func add(_ food: Food, _ grams: Double, _ meal: Meal, _ nutrients: Nutrients) {
        let saved = app.write(context) { context.insert(EntryRecord(day: day, meal: meal, foodID: food.id, name: food.name, grams: grams, nutrients: nutrients)) }
        guard saved else { return }
        dismiss()
        app.show("\(food.name) eingetragen")
    }
}
