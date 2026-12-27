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
    @Query(sort: \SavedMealRecord.name) private var savedMeals: [SavedMealRecord]
    @Query private var dayBefore: [EntryRecord]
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
        let (yesterday, name) = (day.number - 1, meal.rawValue)
        _dayBefore = Query(filter: #Predicate { $0.day == yesterday && $0.meal == name }, sort: \.createdAt)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                quickMeals
                if trimmed.isEmpty {
                    let recent = recentFoods
                    if recent.isEmpty {
                        ListSection { Text("Such zum Beispiel nach „Haferflocken“ oder „Magerquark“. Was du einträgst, erscheint künftig hier.").foregroundStyle(Color.muted) }
                    } else {
                        ListSection("Zuletzt gegessen") { ForEach(recent) { recentRow($0.food, $0.grams) } }
                    }
                } else if !results.isEmpty {
                    ListSection { ForEach(results) { row($0) } }
                } else if searchedFor == trimmed && matchingMeals.isEmpty {
                    ListSection { Text("Nichts zu „\(trimmed)“ gefunden. Leg es als eigenes Lebensmittel an.").foregroundStyle(Color.muted) }
                }
                ListSection {
                    Button("Eigenes Lebensmittel anlegen", systemImage: "plus") { path = [.ownFood(name: trimmed)] }
                }
            }
            .pageList()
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

    /// Ganze Mahlzeiten mit einem Tippen: gespeicherte und die vom Vortag.
    @ViewBuilder private var quickMeals: some View {
        if !matchingMeals.isEmpty || (trimmed.isEmpty && !dayBefore.isEmpty) {
            ListSection("Ganze Mahlzeit") {
                if trimmed.isEmpty && !dayBefore.isEmpty {
                    mealRow("\(meal.title) vom Vortag", dayBefore.map(\.asItem))
                }
                ForEach(matchingMeals) { record in
                    mealRow(record.name, record.value.items)
                        .swipeActions { Button("Löschen", role: .destructive) { app.write(context) { context.delete(record) } } }
                }
            }
        }
    }

    private var matchingMeals: [SavedMealRecord] {
        let q = FoodSearch.normalize(trimmed)
        return q.isEmpty ? savedMeals : savedMeals.filter { FoodSearch.normalize($0.name).contains(q) }
    }

    private func mealRow(_ title: String, _ items: [Backup.SavedMeal.Item]) -> some View {
        Button {
            if app.add(items, as: title, day: day, meal: meal, in: context) { dismiss() }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Color.ink)
                    Text("\(Format.whole(Targets.sum(items.map(\.nutrients)).kcal)) kcal · \(items.map(\.name).joined(separator: ", "))")
                        .font(.subheadline).foregroundStyle(Color.muted).lineLimit(1)
                }
                Spacer(minLength: 8)
                CircleIcon(symbol: "plus").accessibilityHidden(true)
            }
        }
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

    /// Das Plus trägt dieselbe Menge wie beim letzten Mal sofort ein, die Zeile selbst öffnet die Mengenwahl.
    private func recentRow(_ food: Food, _ grams: Double) -> some View {
        HStack(spacing: 8) {
            Button { path = [.amount(food)] } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(food.name)
                    Text("\(Format.whole(grams)) g · \(Format.summary(food.per100.scaled(toGrams: grams)))").font(.subheadline).foregroundStyle(Color.muted)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.row)
            Button { add(food, grams, meal, food.per100.scaled(toGrams: grams), canUndo: true) } label: { CircleIcon(symbol: "plus") }
                .buttonStyle(.row)
                .accessibilityLabel("Sofort eintragen: \(Format.whole(grams)) g \(food.name)")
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

    private struct Recent: Identifiable {
        let food: Food
        let grams: Double
        var id: String { food.id }
    }

    /// Jedes zuletzt gegessene Lebensmittel einmal, mit der letzten Menge.
    private var recentFoods: [Recent] {
        var seen = Set<String>()
        let own = Dictionary(ownFoods.map { ($0.id, $0.food) }, uniquingKeysWith: { a, _ in a })
        return latest.compactMap { e in
            guard seen.count < 15, let food = app.catalog?.foodByID[e.foodID] ?? own[e.foodID], seen.insert(e.foodID).inserted else { return nil }
            return Recent(food: food, grams: e.grams)
        }
    }

    private func add(_ food: Food, _ grams: Double, _ meal: Meal, _ nutrients: Nutrients, canUndo: Bool = false) {
        let entry = EntryRecord(day: day, meal: meal, foodID: food.id, name: food.name, grams: grams, nutrients: nutrients)
        guard app.write(context, { context.insert(entry) }) else { return }
        dismiss()
        app.show("\(food.name) eingetragen", undo: canUndo ? { app.write(context) { context.delete(entry) } } : nil)
    }
}
