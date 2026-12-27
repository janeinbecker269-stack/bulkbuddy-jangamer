import BulkBuddyCore
import SwiftUI

/// Alle Trainings, nach Monaten gruppiert.
struct WorkoutHistory: View {
    @Environment(TrainingStore.self) private var training

    var body: some View {
        let months = Dictionary(grouping: training.log.workouts.reversed(), by: \.date.monthStart).sorted { $0.key > $1.key }
        List {
            ForEach(months, id: \.key) { month, list in
                ListSection(Format.month(month)) {
                    ForEach(list) { w in
                        NavigationLink { WorkoutDetail(id: w.id) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(w.name).fontWeight(.medium)
                                Text("\(Format.day(w.date)) · \(Format.summary(w))").font(.subheadline).foregroundStyle(Color.muted)
                            }
                        }
                    }
                }
            }
        }
        .overlay { if months.isEmpty { ContentUnavailableView("Noch keine Trainings", systemImage: "dumbbell", description: Text("Abgeschlossene Trainings erscheinen hier.")) } }
        .pageList()
        .foregroundStyle(Color.ink)
        .navigationTitle("Alle Trainings").navigationBarTitleDisplayMode(.inline)
    }
}

/// Ein abgeschlossenes Training mit Rekorden und Vergleich zum letzten Mal.
struct WorkoutDetail: View {
    let id: String
    /// Direkt nach dem Beenden gezeigt
    var isSummary = false
    @Environment(TrainingStore.self) private var training
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Workout?
    @State private var asksDelete = false

    var body: some View {
        if let w = training.log.workouts.first(where: { $0.id == id }) {
            content(w)
        } else {
            ContentUnavailableView("Training gelöscht", systemImage: "trash").onAppear { if !isSummary { dismiss() } }
        }
    }

    private func content(_ w: Workout) -> some View {
        let records = training.log.records(in: w)
        let recordCount = records.values.reduce(0) { $0 + $1.count }
        return ScrollView {
            VStack(spacing: Space.cards) {
                if isSummary {
                    VStack(spacing: 8) {
                        Image(systemName: recordCount > 0 ? "trophy.fill" : "checkmark.circle.fill").font(.system(size: 56)).foregroundStyle(Color.brand).accessibilityHidden(true)
                        Text("Stark, \(w.name) ist geschafft!").font(.title2.bold()).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(Format.day(w.date))\(w.startDate.map { ", \(Format.time($0))" } ?? "")\(w.endDate.map { " bis \(Format.time($0))" } ?? "")").font(.subheadline).foregroundStyle(Color.muted)
                    AdaptiveRow {
                        if let m = w.minutes { Stat(title: "Dauer", value: "\(m) Min.") }
                        Stat(title: "Sätze", value: "\(w.setCount)")
                        if w.volume > 0 { Stat(title: "Volumen", value: "\(Format.whole(w.volume)) kg") }
                    }
                    if recordCount > 0 {
                        Label(Format.count(recordCount, "neuer Rekord", "neue Rekorde"), systemImage: "trophy.fill").fontWeight(.semibold).foregroundStyle(Color.brandText)
                    }
                }
                .card()
                ForEach(Array(w.exercises.enumerated()), id: \.offset) { i, e in exercise(e, records: records[i] ?? [:], in: w) }
            }
            .padding(Space.page)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isSummary { Button("Fertig") { training.showsActive = false }.buttonStyle(.big).padding(.horizontal, Space.page).padding(.vertical, 10).background(Color.background) }
        }
        .foregroundStyle(Color.ink)
        .background(Color.background)
        .navigationTitle(isSummary ? "Geschafft" : w.name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isSummary {
                ToolbarItem(placement: .primaryAction) {
                    Menu("Optionen", systemImage: "ellipsis.circle") {
                        Button("Bearbeiten", systemImage: "pencil") { editing = w }
                        if training.active == nil { Button("Noch einmal trainieren", systemImage: "arrow.clockwise") { training.startAgain(w) } }
                        Button("Als Plan speichern", systemImage: "square.and.arrow.down") { if training.save(w.asPlan()) { app.show("Plan \(w.name) gespeichert") } }
                        Button("Löschen", systemImage: "trash", role: .destructive) { asksDelete = true }
                    }
                }
            }
        }
        .sheet(item: $editing) { PastWorkoutEditor(workout: $0) }
        .confirmationDialog("Training löschen?", isPresented: $asksDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) { training.delete(w) }
        }
    }

    private func exercise(_ e: WorkoutExercise, records: [Int: PersonalRecord], in w: Workout) -> some View {
        let now = training.log.sessions(of: e.exerciseId).first { $0.workoutID == w.id }
        let before = training.log.sessions(of: e.exerciseId, before: w.id).last
        return NavigationLink { ExerciseDetail(id: e.exerciseId, name: e.name, kind: e.kind) } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(e.name).font(.headline)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.dot).accessibilityHidden(true)
                }
                ForEach(Array(e.sets.enumerated()), id: \.offset) { j, s in
                    AdaptiveRow(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(j + 1)").foregroundStyle(Color.muted).frame(minWidth: 24, alignment: .leading)
                        Text(s.text(e.kind)).fontWeight(.medium).monospacedDigit()
                        if let rir = s.rir { Text("RIR \(rir)").font(.subheadline).foregroundStyle(Color.muted) }
                        Spacer(minLength: 0)
                        if let r = records[j] { Label(r.title, systemImage: "trophy.fill").font(.footnote.weight(.semibold)).foregroundStyle(Color.brandText) }
                    }
                }
                if let now, let before { ComparisonLine(comparison: TrainingLog.compare(now, with: before), kind: e.kind) }
            }
            .multilineTextAlignment(.leading)
            .contentShape(.rect)
            .card()
        }
        .buttonStyle(.row)
    }
}

/// "↗ +2 kg im besten Satz" gegenüber dem letzten Mal
struct ComparisonLine: View {
    let comparison: Comparison
    let kind: ExerciseKind

    var body: some View {
        Label { Text(Format.comparison(comparison, kind)) } icon: { Image(systemName: comparison.verdict.symbol).accessibilityHidden(true) }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(comparison.verdict == .better ? Color.brandText : Color.muted)
    }
}
