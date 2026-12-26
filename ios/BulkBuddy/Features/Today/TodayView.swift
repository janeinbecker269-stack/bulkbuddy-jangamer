import BulkBuddyCore
import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.scenePhase) private var phase
    @State private var today = Day.today
    @State private var day = Day.today

    var body: some View {
        NavigationStack {
            ScrollView {
                DayContent(day: day, isToday: day == today).padding(16)
            }
            .background(Color.background)
            .navigationTitle(Format.day(day, today: today))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Tag zurück", systemImage: "chevron.left") { day = day.adding(-1) }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tag vor", systemImage: "chevron.right") { day = day.adding(1) }.disabled(day >= today)
                }
            }
        }
        .foregroundStyle(Color.ink)
        // Nach Mitternacht weiterspringen, wenn gerade der heutige Tag angezeigt wird.
        .onChange(of: phase) { if phase == .active { refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refresh() }
    }

    private func refresh() {
        let now = Day.today
        guard now != today else { return }
        if day == today { day = now }
        today = now
    }
}

private struct DayContent: View {
    let day: Day
    let isToday: Bool
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @Query private var entries: [EntryRecord]
    @Query private var goals: [GoalRecord]
    @State private var adding: Meal?
    @State private var editing: EntryRecord?
    @State private var showsIdeas = false

    init(day: Day, isToday: Bool) {
        self.day = day
        self.isToday = isToday
        let n = day.number
        _entries = Query(filter: #Predicate { $0.day == n }, sort: \.createdAt)
    }

    var body: some View {
        let goal = Goal.valid(on: day, in: goals.map(\.value))?.targets ?? .zero
        let eaten = Targets.sum(entries.map(\.nutrients))
        VStack(spacing: 14) {
            VStack(spacing: 14) {
                HStack(spacing: 20) {
                    CalorieRing(eaten: eaten.kcal, goal: goal.kcal).frame(maxWidth: 150)
                    VStack(spacing: 12) {
                        MacroBar(title: "Protein", value: eaten.p, goal: goal.p)
                        MacroBar(title: "Kohlenh.", value: eaten.c, goal: goal.c)
                        MacroBar(title: "Fett", value: eaten.f, goal: goal.f)
                    }
                }
                Text("\(Format.whole(eaten.kcal)) von \(Format.whole(goal.kcal)) kcal gegessen").font(.subheadline).foregroundStyle(Color.muted)
                if isToday { Button("Was fehlt mir noch?") { showsIdeas = true }.buttonStyle(.soft) }
            }
            .card()

            VStack(spacing: 0) {
                ForEach(Meal.allCases, id: \.self) { meal in
                    MealSection(meal: meal, entries: entries.filter { $0.mealValue == meal }, onAdd: { adding = meal }, onEdit: { editing = $0 })
                    if meal != Meal.allCases.last { Divider() }
                }
            }
            .card(padding: 10)

            TrainingOfDay(day: day, isToday: isToday)
        }
        .sheet(item: $adding) { AddFoodSheet(day: day, meal: $0) }
        .sheet(item: $editing) { EditEntrySheet(entry: $0, onDelete: remove) }
        .sheet(isPresented: $showsIdeas) { SuggestionsSheet(goal: goal, eaten: eaten, day: day) }
    }

    private func remove(_ entry: EntryRecord) {
        let copy = entry.copy()
        let name = entry.name
        guard app.write(context, { context.delete(entry) }) else { return }
        app.show("\(name) gelöscht") { app.write(context) { context.insert(copy) } }
    }
}

/// Training des Tages neben dem Essen.
private struct TrainingOfDay: View {
    let day: Day
    let isToday: Bool
    @Environment(TrainingStore.self) private var training
    @Environment(AppModel.self) private var app

    var body: some View {
        let done = training.log.workouts.filter { $0.date == day }
        let running = isToday ? training.active : nil
        if !done.isEmpty || isToday {
            VStack(spacing: 0) {
                ForEach(done) { w in
                    NavigationLink { WorkoutDetail(id: w.id) } label: { LinkRow(title: w.name, detail: Format.summary(w), symbol: "checkmark.circle.fill") }.buttonStyle(.plain)
                }
                if let running {
                    Button { training.showsActive = true } label: { LinkRow(title: "\(running.name) läuft", detail: "\(Format.count(running.setCount, "Satz", "Sätze")) abgehakt", symbol: "dumbbell") }.buttonStyle(.plain)
                } else if done.isEmpty {
                    Button { app.tab = .training } label: { LinkRow(title: "Training", detail: "Heute noch nicht trainiert", symbol: "dumbbell") }.buttonStyle(.plain)
                }
            }
            .card(padding: 10)
        }
    }
}

private struct MealSection: View {
    let meal: Meal
    let entries: [EntryRecord]
    let onAdd: () -> Void
    let onEdit: (EntryRecord) -> Void
    @State private var isOpen = false
    @State private var isNaming = false
    @State private var name = ""
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { if entries.isEmpty { onAdd() } else { withAnimation(.snappy) { isOpen.toggle() } } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(meal.title).fontWeight(.semibold)
                            if !entries.isEmpty && !isOpen {
                                Text(entries.map(\.name).joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.muted).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 8)
                        if !entries.isEmpty { Text("\(Format.whole(Targets.sum(entries.map(\.nutrients)).kcal)) kcal").monospacedDigit() }
                    }
                    .frame(minHeight: 56)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint(entries.isEmpty ? "Lebensmittel hinzufügen" : isOpen ? "Einklappen" : "Einträge zeigen")
                Button(action: onAdd) {
                    Image(systemName: "plus").fontWeight(.semibold).foregroundStyle(Color.brandDark)
                        .frame(width: 44, height: 44).background(Color.tintSoft, in: .circle)
                }
                .accessibilityLabel("\(meal.title): Lebensmittel hinzufügen")
            }
            if isOpen {
                ForEach(entries) { entry in
                    Button { onEdit(entry) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.name).multilineTextAlignment(.leading)
                                Text("\(Format.whole(entry.grams)) g · \(entry.protein.map(Format.whole) ?? "?") g Protein\(entry.isEstimate ? " · geschätzt" : "")")
                                    .font(.subheadline).foregroundStyle(Color.muted)
                            }
                            Spacer(minLength: 8)
                            Text(Format.whole(entry.kcal)).monospacedDigit()
                        }
                        .padding(.trailing, 52)
                        .frame(minHeight: 52)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                Button("Als Mahlzeit speichern", systemImage: "bookmark") {
                    name = ""
                    isNaming = true
                }
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
        }
        .padding(.leading, 8)
        .alert("Als Mahlzeit speichern", isPresented: $isNaming) {
            TextField("Name", text: $name)
            Button("Speichern", action: save)
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Danach trägst du alles zusammen mit einem Tippen ein.") }
        .onChange(of: entries.isEmpty) { if entries.isEmpty { isOpen = false } }
    }

    private func save() {
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        let saved = Backup.SavedMeal(id: UUID().uuidString, name: title.isEmpty ? "Mein \(meal.title)" : title, items: entries.map(\.asItem))
        if app.write(context, { context.insert(try SavedMealRecord(saved)) }) { app.show("\(saved.name) gespeichert") }
    }
}
