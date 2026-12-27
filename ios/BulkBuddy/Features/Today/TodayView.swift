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
                VStack(spacing: Space.cards) {
                    WeekStrip(monday: day.weekStart, today: today, day: $day)
                    if day.weekStart != today.weekStart {
                        Button("Zurück zu heute") { withAnimation(.snappy) { day = today } }.buttonStyle(.textLink)
                    }
                    DayContent(day: day, isToday: day == today)
                }
                .padding(.horizontal, Space.page).padding(.bottom, Space.page)
            }
            .background(Color.background)
            .navigationTitle(Format.day(day, today: today))
            .navigationBarTitleDisplayMode(.inline)
            .solidBar()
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
        VStack(spacing: Space.cards) {
            VStack(spacing: 20) {
                CalorieSummary(eaten: eaten.kcal, goal: goal.kcal)
                AdaptiveRow(spacing: 16) {
                    ForEach(Macro.allCases, id: \.self) { MacroMeter(macro: $0, value: eaten.grams($0), goal: goal.grams($0)) }
                }
            }
            .padding(.vertical, 4)
            .card()
            if isToday { Button("Was fehlt mir noch?", systemImage: "lightbulb") { showsIdeas = true }.buttonStyle(.soft) }

            VStack(spacing: 0) {
                ForEach(Meal.allCases, id: \.self) { meal in
                    MealSection(meal: meal, entries: entries.filter { $0.mealValue == meal }, onAdd: { adding = meal }, onEdit: { editing = $0 }, onDelete: remove)
                    if meal != Meal.allCases.last { RowDivider() }
                }
            }
            .padding(.vertical, -6)
            .card()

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

/// Die wichtigste Zahl des Tages: wie viel noch fehlt.
private struct CalorieSummary: View {
    let eaten: Double
    let goal: Double
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = 54.0

    var body: some View {
        let left = goal - eaten
        let share = goal > 0 ? eaten / goal : 0
        AdaptiveRow(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(Format.whole(abs(left)))
                        .font(.system(size: min(numberSize, 96), weight: .bold, design: .rounded))
                        .contentTransition(.numericText(value: left))
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(left >= 0 ? "kcal übrig" : "kcal drüber").font(.title3.weight(.semibold))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Format.whole(abs(left))) \(left >= 0 ? "Kilokalorien übrig" : "Kilokalorien über dem Ziel")")
                Text("\(Format.whole(eaten)) von \(Format.whole(goal)) kcal gegessen").font(.subheadline).foregroundStyle(Color.muted).padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            GoalRing(share: share, width: 13)
                .overlay {
                    Text("\(Format.whole(share * 100)) %").font(.metricSmall).contentTransition(.numericText(value: share))
                        .lineLimit(1).minimumScaleFactor(0.5).padding(20).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                .frame(width: 112, height: 112)
                .accessibilityHidden(true)
        }
        .animation(.snappy, value: eaten)
    }
}

/// Montag bis Sonntag. Jeder Tag zeigt, wie weit das Kalorienziel erreicht wurde, und ist direkt antippbar.
private struct WeekStrip: View {
    let monday: Day
    let today: Day
    @Binding var day: Day
    @Query private var entries: [EntryRecord]
    @Query private var goals: [GoalRecord]

    init(monday: Day, today: Day, day: Binding<Day>) {
        (self.monday, self.today, _day) = (monday, today, day)
        let (first, last) = (monday.number, monday.number + 6)
        _entries = Query(filter: #Predicate { $0.day >= first && $0.day <= last })
    }

    var body: some View {
        let eaten = Dictionary(grouping: entries, by: \.day).mapValues { $0.reduce(0) { $0 + $1.kcal } }
        let goals = goals.map(\.value)
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                let d = monday.adding(i)
                cell(d, name: Format.weekdays[i], eaten: eaten[d.number] ?? 0, goal: Goal.valid(on: d, in: goals)?.targets.kcal ?? 0)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func cell(_ d: Day, name: String, eaten: Double, goal: Double) -> some View {
        let isOn = d == day
        return Button { withAnimation(.snappy) { day = d } } label: {
            VStack(spacing: 6) {
                Text(name.prefix(2)).font(.caption.weight(d == today ? .bold : .medium)).foregroundStyle(d == today ? Color.brandText : Color.muted)
                Text("\(d.day)").font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(isOn ? Color.onBrand : Color.ink)
                    .frame(width: 38, height: 38)
                    .background { Circle().fill(isOn ? Color.brand : Color.surface).padding(isOn ? 4 : 0) }
                    .overlay { GoalRing(share: goal > 0 ? eaten / goal : 0, width: 3, track: isOn ? .tintSoft : .clear) }
            }
            .frame(maxWidth: .infinity, minHeight: 64).contentShape(.rect)
        }
        .buttonStyle(.row)
        .disabled(d > today).opacity(d > today ? 0.4 : 1)
        .accessibilityLabel("\(name), \(Format.shortDay(d))")
        .accessibilityValue(d > today ? "" : "\(Format.whole(eaten)) von \(Format.whole(goal)) Kilokalorien")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

extension Meal {
    var symbol: String {
        switch self { case .breakfast: "sunrise"; case .lunch: "sun.max"; case .dinner: "moon"; case .snack: "carrot" }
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
                    NavigationLink { WorkoutDetail(id: w.id) } label: { LinkRow(title: w.name, detail: detail(w), symbol: "checkmark") }.buttonStyle(.row)
                }
                if let running {
                    Button { training.showsActive = true } label: { LinkRow(title: "\(running.name) läuft", detail: "\(Format.count(running.setCount, "Satz", "Sätze")) abgehakt", symbol: "dumbbell") }.buttonStyle(.row)
                } else if done.isEmpty {
                    Button { app.tab = .training } label: { LinkRow(title: "Training", detail: "Heute noch nicht trainiert", symbol: "dumbbell") }.buttonStyle(.row)
                }
            }
            .card()
        }
    }

    /// Rekorde stehen vorne, damit sie sofort auffallen.
    private func detail(_ w: Workout) -> String {
        let records = training.log.records(in: w).values.reduce(0) { $0 + $1.count }
        return (records > 0 ? "\(Format.count(records, "Rekord", "Rekorde")) · " : "") + Format.summary(w)
    }
}

private struct MealSection: View {
    let meal: Meal
    let entries: [EntryRecord]
    let onAdd: () -> Void
    let onEdit: (EntryRecord) -> Void
    let onDelete: (EntryRecord) -> Void
    @State private var isOpen = false
    @Environment(\.dynamicTypeSize) private var size
    @State private var isNaming = false
    @State private var name = ""
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { if entries.isEmpty { onAdd() } else { withAnimation(.snappy) { isOpen.toggle() } } } label: {
                    HStack(spacing: 12) {
                        IconBadge(symbol: meal.symbol)
                        AdaptiveRow(alignment: .center, spacing: 4) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(meal.title).fontWeight(.semibold)
                                if !entries.isEmpty && !isOpen {
                                    Text(entries.map(\.name).joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.muted).lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if !entries.isEmpty {
                                Text("\(Format.whole(Targets.sum(entries.map(\.nutrients)).kcal)) kcal").font(.subheadline.weight(.semibold).monospacedDigit()).contentTransition(.numericText()).fixedSize()
                            }
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: 60)
                }
                .buttonStyle(.row)
                .accessibilityHint(entries.isEmpty ? "Lebensmittel hinzufügen" : isOpen ? "Einklappen" : "Einträge zeigen")
                Button(action: onAdd) { CircleIcon(symbol: "plus") }
                    .buttonStyle(.row)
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
                            Text(Format.whole(entry.kcal)).monospacedDigit().foregroundStyle(Color.muted)
                        }
                        .padding(.horizontal, inset)
                        .frame(minHeight: 52)
                    }
                    .buttonStyle(.row)
                    .contextMenu { Button("Löschen", systemImage: "trash", role: .destructive) { onDelete(entry) } }
                }
                Button("Als Mahlzeit speichern", systemImage: "bookmark") {
                    name = ""
                    isNaming = true
                }
                .buttonStyle(.textLinkLeading).padding(.leading, inset)
            }
        }
        .alert("Als Mahlzeit speichern", isPresented: $isNaming) {
            TextField("Name", text: $name)
            Button("Speichern", action: save)
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Danach trägst du alles zusammen mit einem Tippen ein.") }
        .onChange(of: entries.isEmpty) { if entries.isEmpty { isOpen = false } }
    }

    private var inset: CGFloat { size.isAccessibilitySize ? 0 : 52 }

    private func save() {
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        let saved = Backup.SavedMeal(id: UUID().uuidString, name: title.isEmpty ? "Mein \(meal.title)" : title, items: entries.map(\.asItem))
        if app.write(context, { context.insert(try SavedMealRecord(saved)) }) { app.show("\(saved.name) gespeichert") }
    }
}
