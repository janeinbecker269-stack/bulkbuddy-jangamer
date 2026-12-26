import BulkBuddyCore
import SwiftData
import SwiftUI

/// Startseite des Trainings: loslegen, Pläne, Übungen, letzte Trainings.
struct TrainingHome: View {
    @Environment(TrainingStore.self) private var training
    @State private var newPlan: TrainingPlan?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    StartCard()
                    WeekCard()
                    plans
                    templates
                    NavigationLink { ExerciseLibrary() } label: { LinkRow(title: "Übungen", detail: "Nachschlagen oder eigene anlegen", symbol: "list.bullet") }
                        .buttonStyle(.plain).card(padding: 10)
                    history
                }
                .padding(16)
            }
            .background(Color.background)
            .navigationTitle("Training")
        }
        .foregroundStyle(Color.ink)
        .sheet(item: $newPlan) { PlanEditor(plan: $0) }
    }

    private var plans: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Meine Pläne")
            ForEach(training.plans) { p in
                PlanRow(plan: p, isTemplate: false)
                Divider()
            }
            Button("Plan erstellen", systemImage: "plus") { newPlan = TrainingPlan(id: UUID().uuidString, name: "", exercises: []) }
                .fontWeight(.medium).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).padding(.leading, 8)
        }
        .card(padding: 10)
    }

    private var templates: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Vorlagen")
            ForEach(training.templates) { p in
                PlanRow(plan: p, isTemplate: true)
                if p.id != training.templates.last?.id { Divider() }
            }
        }
        .card(padding: 10)
    }

    @ViewBuilder private var history: some View {
        let recent = training.log.workouts.suffix(3).reversed()
        if !recent.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                SectionTitle("Letzte Trainings")
                ForEach(recent) { w in
                    NavigationLink { WorkoutDetail(id: w.id) } label: { WorkoutRow(workout: w) }.buttonStyle(.plain)
                    Divider()
                }
                NavigationLink { WorkoutHistory() } label: {
                    Text("Alle Trainings").fontWeight(.medium).foregroundStyle(Color.brand).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).padding(.leading, 8).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .card(padding: 10)
        }
    }
}

/// Training beginnen oder fortsetzen, daneben das Tagesziel beim Essen.
private struct StartCard: View {
    @Environment(TrainingStore.self) private var training

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let active = training.active {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(active.name) läuft").font(.title3.bold())
                    Text("\(active.startDate.map { "Seit \(Format.time($0)) · " } ?? "")\(Format.count(active.setCount, "Satz", "Sätze")) abgehakt").font(.subheadline).foregroundStyle(Color.muted)
                }
                Button("Training fortsetzen") { training.showsActive = true }.buttonStyle(.big)
            } else {
                Button("Leeres Training starten") { training.start() }.buttonStyle(.big)
            }
            Divider()
            NutritionToday()
        }
        .card()
    }
}

/// Kalorien und Protein von heute in einer Zeile. Antippen führt zum Tagebuch.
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
            VStack(spacing: 10) {
                HStack {
                    Text("Heute gegessen").font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Format.whole(eaten.kcal)) von \(Format.whole(goal.kcal)) kcal").font(.subheadline).foregroundStyle(Color.muted)
                }
                HStack(spacing: 14) {
                    MacroBar(title: "Protein", value: eaten.p, goal: goal.p, isStacked: true)
                    MacroBar(title: "Kohlenh.", value: eaten.c, goal: goal.c, isStacked: true)
                    MacroBar(title: "Fett", value: eaten.f, goal: goal.f, isStacked: true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
        let spoken = zip(0..<7, ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]).filter { trained.contains(monday.adding($0.0)) }.map(\.1)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Diese Woche").font(.headline)
                Spacer()
                Text(week.map { $0.days == 0 ? "Noch kein Training" : "\(Format.count($0.days, "Trainingstag", "Trainingstage"))\($0.volume > 0 ? " · \(Format.whole($0.volume)) kg" : "")" } ?? "Noch kein Training")
                    .font(.subheadline).foregroundStyle(Color.muted)
            }
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    let day = monday.adding(i)
                    let isDone = trained.contains(day)
                    VStack(spacing: 6) {
                        Text(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"][i]).font(.footnote).fontWeight(day == .today ? .bold : .regular).foregroundStyle(day == .today ? Color.ink : Color.muted)
                        ZStack {
                            Circle().fill(isDone ? Color.brand : Color.tintSoft)
                            if isDone { Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(.white) }
                        }
                        .frame(width: 32, height: 32)
                        .overlay { if day == .today { Circle().strokeBorder(Color.brand, lineWidth: 2) } }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken.isEmpty ? "Diese Woche noch nicht trainiert" : "Trainiert am \(spoken.joined(separator: ", "))")
        }
        .card()
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.headline).padding(.horizontal, 8).padding(.top, 6).padding(.bottom, 4).accessibilityAddTraits(.isHeader) }
}

struct LinkRow: View {
    let title: String
    let detail: String
    var symbol: String?

    var body: some View {
        HStack(spacing: 12) {
            if let symbol { Image(systemName: symbol).foregroundStyle(Color.brand).frame(width: 24) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(detail).font(.subheadline).foregroundStyle(Color.muted).lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.dot).accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 8).frame(minHeight: 56).contentShape(.rect)
    }
}

struct WorkoutRow: View {
    let workout: Workout
    var body: some View { LinkRow(title: workout.name, detail: "\(Format.day(workout.date)) · \(Format.summary(workout))") }
}
