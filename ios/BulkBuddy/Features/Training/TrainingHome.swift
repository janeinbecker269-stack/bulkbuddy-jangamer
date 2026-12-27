import BulkBuddyCore
import SwiftData
import SwiftUI

/// Startseite des Trainings: loslegen, Pläne, Übungen, letzte Trainings.
struct TrainingHome: View {
    @Environment(TrainingStore.self) private var training
    @State private var newPlan: TrainingPlan?
    @State private var showsTemplates = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.cards) {
                    if let active = training.active { RunningCard(active: active) }
                    WeekCard()
                    plans
                    if training.active == nil { Button("Leeres Training starten", systemImage: "play") { training.start() }.buttonStyle(.soft) }
                    records
                    NutritionToday()
                    NavigationLink { ExerciseLibrary() } label: { LinkRow(title: "Übungen", detail: "Nachschlagen oder eigene anlegen", symbol: "book") }
                        .buttonStyle(.row).card(padding: 14)
                    history
                }
                .padding(Space.page)
            }
            .background(Color.background)
            .navigationTitle("Training")
        }
        .foregroundStyle(Color.ink)
        .sheet(item: $newPlan) { PlanEditor(plan: $0) }
    }

    /// Eigene Pläne zuerst. Wer welche hat, klappt die Vorlagen bei Bedarf auf.
    private var plans: some View {
        let hasOwn = !training.plans.isEmpty
        return VStack(alignment: .leading, spacing: 0) {
            SectionTitle(hasOwn ? "Meine Pläne" : "Pläne")
            ForEach(training.plans) { p in
                PlanRow(plan: p, isTemplate: false)
                Divider()
            }
            if hasOwn {
                Button { withAnimation(.snappy) { showsTemplates.toggle() } } label: {
                    HStack {
                        Text("Vorlagen").fontWeight(.medium)
                        Spacer()
                        Image(systemName: "chevron.down").font(.footnote.bold()).foregroundStyle(Color.dot).rotationEffect(.degrees(showsTemplates ? 180 : 0)).accessibilityHidden(true)
                    }
                    .frame(minHeight: 52)
                }
                .buttonStyle(.row)
                .accessibilityValue(showsTemplates ? "Aufgeklappt" : "Zugeklappt")
                Divider()
            }
            if !hasOwn || showsTemplates {
                ForEach(training.templates) { p in
                    PlanRow(plan: p, isTemplate: true)
                    Divider()
                }
            }
            Button("Plan erstellen", systemImage: "plus") { newPlan = TrainingPlan(id: UUID().uuidString, name: "", exercises: []) }
                .buttonStyle(.textLinkLeading)
        }
        .card(padding: 14)
    }

    /// Die zuletzt aufgestellten Bestwerte, ohne Umweg über die Statistik.
    @ViewBuilder private var records: some View {
        let latest = training.log.bestSets.prefix(3)
        if !latest.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                SectionTitle("Deine Bestwerte")
                ForEach(latest) { r in
                    RecordRow(record: r)
                    if r.id != latest.last?.id { Divider().padding(.leading, 52) }
                }
            }
            .card(padding: 14)
        }
    }

    @ViewBuilder private var history: some View {
        let recent = training.log.workouts.suffix(3).reversed()
        if !recent.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                SectionTitle("Letzte Trainings")
                ForEach(recent) { w in
                    NavigationLink { WorkoutDetail(id: w.id) } label: { WorkoutRow(workout: w) }.buttonStyle(.row)
                    Divider()
                }
                NavigationLink("Alle Trainings") { WorkoutHistory() }.buttonStyle(.textLinkLeading)
            }
            .card(padding: 14)
        }
    }
}

private struct RunningCard: View {
    let active: Workout
    @Environment(TrainingStore.self) private var training

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(active.name) läuft").font(.title3.bold())
                Text("\(active.startDate.map { "Seit \(Format.time($0)) · " } ?? "")\(Format.count(active.setCount, "Satz", "Sätze")) abgehakt").font(.subheadline).foregroundStyle(Color.muted)
            }
            Button("Training fortsetzen") { training.showsActive = true }.buttonStyle(.big)
        }
        .card()
    }
}

/// Kalorien und Makros von heute. Antippen führt zum Tagebuch.
private struct NutritionToday: View {
    @Environment(AppModel.self) private var app
    @Query private var entries: [EntryRecord]
    @Query private var goals: [GoalRecord]

    init() {
        let n = Day.today.number
        _entries = Query(filter: #Predicate { $0.day == n })
    }

    var body: some View {
        let goal = Goal.valid(on: .today, in: goals.map(\.value))?.targets ?? .zero
        let eaten = Targets.sum(entries.map(\.nutrients))
        Button { app.tab = .today } label: {
            VStack(alignment: .leading, spacing: 12) {
                AdaptiveRow(alignment: .firstTextBaseline) {
                    Text("Heute gegessen").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(Format.whole(eaten.kcal)) von \(Format.whole(goal.kcal)) kcal").font(.subheadline).foregroundStyle(Color.muted)
                }
                AdaptiveRow(spacing: 16) {
                    ForEach(Macro.allCases, id: \.self) { MacroMeter(macro: $0, value: eaten.grams($0), goal: goal.grams($0)) }
                }
            }
            .multilineTextAlignment(.leading)
            .card(padding: 16)
        }
        .buttonStyle(.row)
        .accessibilityHint("Öffnet das Tagebuch")
    }
}

/// Montag bis Sonntag mit den Trainingstagen dieser Woche.
private struct WeekCard: View {
    @Environment(TrainingStore.self) private var training

    var body: some View {
        let monday = Day.today.weekStart
        let trained = training.log.trainingDays
        let week = training.log.weeks(1, until: .today).last
        let spoken = zip(0..<7, Format.weekdays).filter { trained.contains(monday.adding($0.0)) }.map(\.1)
        VStack(alignment: .leading, spacing: 12) {
            AdaptiveRow(alignment: .firstTextBaseline, spacing: 4) {
                Text("Diese Woche").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                Text(week.map { $0.days == 0 ? "Noch kein Training" : "\(Format.count($0.days, "Trainingstag", "Trainingstage"))\($0.volume > 0 ? " · \(Format.whole($0.volume)) kg" : "")" } ?? "Noch kein Training")
                    .font(.subheadline).foregroundStyle(Color.muted)
            }
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    let day = monday.adding(i)
                    let isDone = trained.contains(day)
                    VStack(spacing: 6) {
                        Text(Format.weekdays[i].prefix(2)).font(.caption.weight(day == .today ? .bold : .medium)).foregroundStyle(day == .today ? Color.brandText : Color.muted)
                        ZStack {
                            Circle().fill(isDone ? Color.brand : Color.tintSoft)
                            if isDone { Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(Color.onBrand) }
                        }
                        .frame(width: 36, height: 36)
                        .overlay { if day == .today { Circle().strokeBorder(Color.brand, lineWidth: 2) } }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken.isEmpty ? "Diese Woche noch nicht trainiert" : "Trainiert am \(spoken.joined(separator: ", "))")
        }
        .card()
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.headline).padding(.top, 4).padding(.bottom, 6).accessibilityAddTraits(.isHeader) }
}

struct LinkRow: View {
    let title: String
    let detail: String
    var symbol: String?

    var body: some View {
        HStack(spacing: 12) {
            if let symbol { IconBadge(symbol: symbol) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(detail).font(.subheadline).foregroundStyle(Color.muted).lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.dot).accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, 6).frame(minHeight: 60).contentShape(.rect)
    }
}

struct RecordRow: View {
    let record: RecordEntry

    var body: some View {
        NavigationLink { ExerciseDetail(id: record.exerciseID, name: record.name, kind: record.kind) } label: {
            LinkRow(title: record.name, detail: "\(record.set.text(record.kind)) · \(Format.day(record.date))", symbol: "trophy")
        }
        .buttonStyle(.row)
    }
}

struct WorkoutRow: View {
    let workout: Workout
    var body: some View { LinkRow(title: workout.name, detail: "\(Format.day(workout.date)) · \(Format.summary(workout))") }
}
