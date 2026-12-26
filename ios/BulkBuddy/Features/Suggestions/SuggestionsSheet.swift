import BulkBuddyCore
import SwiftData
import SwiftUI

/// „Was fehlt mir noch?": konkrete Mahlzeiten mit passenden Grammzahlen.
struct SuggestionsSheet: View {
    let goal: Targets
    let eaten: Targets
    let day: Day
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @State private var tag: IdeaTag?
    @State private var meal = Meal.now
    @State private var ideas: [Suggestion]?

    var body: some View {
        let plan = RestPlan(goal: goal, eaten: eaten)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch plan {
                    case .done:
                        VStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill").font(.largeTitle).foregroundStyle(Color.brand)
                            Text("Ziel erreicht").font(.title3.bold())
                            Text("Du hast heute \(Format.whole(eaten.kcal)) kcal und \(Format.whole(eaten.p)) g Protein gegessen.").foregroundStyle(Color.muted).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).card()
                    case .open(let kcal, let protein, let meals, let proteinOnly):
                        rest(kcal: kcal, protein: protein, meals: meals, proteinOnly: proteinOnly)
                        ChipRow(options: [IdeaTag?.none] + IdeaTag.allCases.map { $0 }, selection: tag, title: { $0?.title ?? "Alles" }) { tag = $0 }
                        Picker("Eintragen bei", selection: $meal) { ForEach(Meal.allCases, id: \.self) { Text($0.title) } }
                            .pickerStyle(.menu)
                        if let ideas {
                            if ideas.isEmpty { Text("Mit diesem Filter passt gerade nichts zu deinem Rest. Probier einen anderen.").foregroundStyle(Color.muted) }
                            ForEach(ideas) { IdeaCard(suggestion: $0, onAdd: add) }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color.background)
            .navigationTitle("Was fehlt mir noch?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen") { dismiss() } } }
        }
        .foregroundStyle(Color.ink)
        .task(id: tag) {
            guard case .open(let kcal, let protein, _, _) = plan, let catalog = app.catalog else { return }
            let tag = tag
            let found = await Task.detached(priority: .userInitiated) {
                Suggester.suggest(catalog.ideas, foods: catalog.foodByID, kcal: kcal, protein: protein, tag: tag)
            }.value
            if !Task.isCancelled { ideas = found }
        }
    }

    private func rest(kcal: Double, protein: Double, meals: Int, proteinOnly: Bool) -> some View {
        let missing = Format.whole(max(0, goal.p - eaten.p))
        return VStack(alignment: .leading, spacing: 8) {
            if proteinOnly {
                Text("Deine Kalorien sind fast voll, aber dir fehlen noch **\(missing) g Protein**. Hier sind magere Ideen.")
            } else {
                Text("Heute fehlen dir noch **\(Format.whole(goal.kcal - eaten.kcal)) kcal** und **\(missing) g Protein**.")
                if meals > 1 {
                    Text("Am besten auf \(meals) Mahlzeiten verteilt, also je etwa \(Format.whole(kcal)) kcal und \(Format.whole(protein)) g Protein.")
                        .font(.subheadline).foregroundStyle(Color.muted)
                }
            }
        }
        .card()
    }

    private func add(_ s: Suggestion) {
        let records = s.items.map { EntryRecord(day: day, meal: meal, foodID: $0.food.id, name: $0.food.name, grams: $0.grams, nutrients: $0.nutrients) }
        let ids = Set(records.map(\.id))
        guard app.write(context, { records.forEach(context.insert) }) else { return }
        dismiss()
        app.show("\(s.idea.name) eingetragen") {
            app.write(context) {
                for e in try context.fetch(FetchDescriptor<EntryRecord>()) where ids.contains(e.id) { context.delete(e) }
            }
        }
    }
}

private struct IdeaCard: View {
    let suggestion: Suggestion
    let onAdd: (Suggestion) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(suggestion.idea.name).font(.headline)
                Text("\(Format.whole(suggestion.total.kcal)) kcal · \(Format.whole(suggestion.total.p)) g Protein").font(.subheadline).foregroundStyle(Color.muted)
            }
            Divider()
            ForEach(suggestion.items) { item in
                HStack { Text(item.food.name); Spacer(); Text("\(Format.whole(item.grams)) g").monospacedDigit() }.accessibilityElement(children: .combine)
            }
            Divider()
            Text(suggestion.idea.hint).font(.subheadline).foregroundStyle(Color.muted)
            Button("Eintragen") { onAdd(suggestion) }.buttonStyle(.soft).accessibilityLabel("\(suggestion.idea.name) eintragen")
        }
        .card()
    }
}
