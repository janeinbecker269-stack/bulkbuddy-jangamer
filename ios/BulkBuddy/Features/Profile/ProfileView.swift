import BulkBuddyCore
import SwiftData
import SwiftUI

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @Environment(TrainingStore.self) private var training
    @Query private var goals: [GoalRecord]
    @Query private var ownFoods: [OwnFoodRecord]
    @Query private var meta: [MetaRecord]
    @State private var asksDelete = false

    var body: some View {
        let goal = Goal.valid(on: .today, in: goals.map(\.value))?.targets ?? .zero
        let lastBackup = meta.first?.lastBackupDay.map { Day(number: $0) }
        let isOld = lastBackup.map { Day.today.number - $0.number > 14 } ?? true
        NavigationStack {
            List {
                ListSection("Dein Tagesziel") {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("\(Format.whole(goal.kcal)) kcal").font(.system(.largeTitle, design: .rounded, weight: .bold))
                        AdaptiveRow {
                            ForEach(Macro.allCases, id: \.self) { m in
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Circle().fill(m.color).frame(width: 8, height: 8)
                                        Text(m.title).font(.footnote).foregroundStyle(Color.muted)
                                    }
                                    Text("\(Format.whole(goal.grams(m))) g").font(.metricSmall)
                                }
                                .lineLimit(1).minimumScaleFactor(0.7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                    NavigationLink { RecalculateView() } label: { Label("Neu berechnen", systemImage: "function") }
                    NavigationLink { ManualGoalView(goal: goal) } label: { Label("Selbst festlegen", systemImage: "slider.horizontal.3") }
                }
                ListSection("Deine Daten") {
                    NavigationLink { OwnFoodsView() } label: { LabeledContent { Text("\(ownFoods.count)") } label: { Label("Eigene Lebensmittel", systemImage: "fork.knife") } }
                    NavigationLink { BackupView() } label: {
                        LabeledContent { Text(lastBackup.map { Format.day($0) } ?? "Noch keins").foregroundStyle(isOld ? Color.noteText : Color.muted) } label: { Label("Backup", systemImage: "externaldrive") }
                    }
                    NavigationLink { SourcesView() } label: { Label("Quellen und Datenschutz", systemImage: "hand.raised") }
                }
                ListSection {
                    Button("Alle Daten löschen", systemImage: "trash", role: .destructive) { asksDelete = true }.foregroundStyle(.red)
                }
            }
            .pageList()
            .navigationTitle("Profil")
            .confirmationDialog("Wirklich alle Daten auf diesem iPhone löschen?", isPresented: $asksDelete, titleVisibility: .visible) {
                Button("Alles löschen", role: .destructive) { if app.write(context, { try context.deleteEverything() }) { training.reload() } }
            } message: { Text("Das lässt sich ohne Backup nicht rückgängig machen.") }
        }
        .foregroundStyle(Color.ink)
    }
}

private struct RecalculateView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @Query private var profiles: [ProfileRecord]
    @Query(sort: \WeightRecord.day) private var weights: [WeightRecord]

    var body: some View {
        ScrollView {
            BodyForm(profile: profiles.first?.value, kg: weights.last?.kg, submit: "Berechnen und übernehmen") { profile, kg in
                let targets = GoalCalculator.targets(profile, kg: kg, year: Day.today.year)
                let saved = app.write(context) {
                    try context.setProfile(profile)
                    if kg != weights.last?.kg { try context.setWeight(kg, on: .today) }
                    try context.setGoal(targets, from: .today)
                }
                if saved { app.show("Neues Ziel: \(Format.whole(targets.kcal)) kcal"); dismiss() }
            }
            .padding(Space.page)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.background)
        .navigationTitle("Neu berechnen").navigationBarTitleDisplayMode(.inline)
    }
}

private struct ManualGoalView: View {
    let goal: Targets
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Gilt ab heute. Vergangene Tage behalten ihr altes Ziel.").font(.subheadline).foregroundStyle(Color.muted)
                GoalForm(targets: goal, submit: "Speichern") { targets in
                    if app.write(context, { try context.setGoal(targets, from: .today) }) { app.show("Ziel gespeichert"); dismiss() }
                }
                .card()
            }
            .padding(Space.page)
        }
        .background(Color.background)
        .navigationTitle("Ziel festlegen").navigationBarTitleDisplayMode(.inline)
    }
}

private struct OwnFoodsView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @Query(sort: \OwnFoodRecord.name) private var foods: [OwnFoodRecord]
    @State private var editing: OwnFoodRecord?

    var body: some View {
        List {
            if !foods.isEmpty {
                ListSection {
                    ForEach(foods) { food in
                        Button { editing = food } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(food.name)
                                Text("\(Format.summary(food.per100)) pro 100 g").font(.subheadline).foregroundStyle(Color.muted)
                            }
                        }
                    }
                    .onDelete { offsets in
                        let victims = offsets.map { foods[$0] }
                        app.write(context) { victims.forEach(context.delete) }
                    }
                }
            }
        }
        .overlay {
            if foods.isEmpty { ContentUnavailableView("Noch keine", systemImage: "fork.knife", description: Text("Hier erscheinen Lebensmittel, die du selbst anlegst.")) }
        }
        .pageList()
        .navigationTitle("Eigene Lebensmittel").navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $editing) { food in
            OwnFoodForm(name: food.name, per100: food.per100, submit: "Speichern") { name, per100 in
                app.write(context) {
                    food.name = name
                    food.per100 = per100
                }
                editing = nil
            }
        }
    }
}

private struct SourcesView: View {
    var body: some View {
        List {
            ListSection("Datenschutz") {
                Text("Alles, was du einträgst, bleibt auf diesem iPhone. Es gibt kein Konto, keine Werbung und keine Auswertung. Diese Version stellt keine Verbindung ins Internet her.")
            }
            ListSection("Nährwerte") {
                Text("Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS), Version 4.0. Karlsruhe. DOI 10.25826/Data20251217-134202-0. Änderungen: auf vier Nährwerte gekürzt, gerundet, Spuren als 0 gewertet, häufige Lebensmittel umbenannt.")
                Link("Zur Quelle", destination: URL(string: "https://doi.org/10.25826/Data20251217-134202-0")!)
                Link("Lizenz CC BY 4.0", destination: URL(string: "https://creativecommons.org/licenses/by/4.0/deed.de")!)
                Text("Portionsgewichte wie „1 Scheibe“ sind eigene, gerundete Richtwerte. Wiegen ist genauer.")
            }
            ListSection("Kalorienziel") {
                Text("Grundumsatz nach Mifflin-St Jeor mal Aktivitätsfaktor, plus 10 oder 15 % zum Zunehmen. Protein: 1,8 g pro kg Körpergewicht, Fett: 0,9 g pro kg, der Rest sind Kohlenhydrate. Das sind Schätzwerte für gesunde Erwachsene und kein ärztlicher Rat.")
            }
            ListSection("Training") {
                Text("Das geschätzte Maximum (1RM) rechnet nach der Formel von Epley: Gewicht mal (1 + Wiederholungen durch 30), nur bis 12 Wiederholungen. Vorschläge folgen der doppelten Progression: erst mehr Wiederholungen, dann mehr Gewicht. Beides sind Schätzwerte. Bei Schmerzen hör auf und lass dir die Technik zeigen.")
            }
        }
        .pageList()
        .navigationTitle("Quellen und Datenschutz").navigationBarTitleDisplayMode(.inline)
    }
}
