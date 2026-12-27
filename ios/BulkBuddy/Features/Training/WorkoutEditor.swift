import BulkBuddyCore
import SwiftUI

/// Laufendes Training. Jede Eingabe wird sofort gespeichert.
struct ActiveWorkoutView: View {
    @Environment(TrainingStore.self) private var training
    @State private var finished: Workout?
    @State private var asksFinish = false
    @State private var asksDiscard = false

    var body: some View {
        NavigationStack {
            Group {
                if let finished {
                    WorkoutDetail(id: finished.id, isSummary: true)
                } else if let active = training.active {
                    WorkoutEditor(workout: Binding(get: { training.active ?? active }, set: { training.update($0) }))
                        .navigationTitle(active.name).navigationBarTitleDisplayMode(.inline)
                        .toolbar { buttons(for: active) }
                }
            }
            .background(Color.background)
        }
        .foregroundStyle(Color.ink)
        .noticeOverlay()
        .sensoryFeedback(.success, trigger: finished?.id)
        .confirmationDialog("Training beenden?", isPresented: $asksFinish, titleVisibility: .visible) {
            Button("Beenden") { finish() }
            Button("Weiter trainieren", role: .cancel) {}
        } message: { Text("\(Format.count(training.active?.openSets ?? 0, "Satz ist", "Sätze sind")) nicht abgehakt und \((training.active?.openSets ?? 0) == 1 ? "wird" : "werden") nicht gespeichert.") }
        .confirmationDialog("Training verwerfen?", isPresented: $asksDiscard, titleVisibility: .visible) {
            Button("Verwerfen", role: .destructive) { training.discard() }
        } message: { Text("Alle Sätze dieses Trainings werden gelöscht.") }
    }

    @ToolbarContentBuilder private func buttons(for active: Workout) -> some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Einklappen", systemImage: "chevron.down") { training.showsActive = false }
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Beenden") { if active.openSets > 0 { asksFinish = true } else { finish() } }
                .fontWeight(.semibold).disabled(active.cleaned() == nil)
        }
        ToolbarItem(placement: .secondaryAction) {
            Button("Training verwerfen", systemImage: "trash", role: .destructive) { asksDiscard = true }
        }
    }

    private func finish() { withAnimation { finished = training.finish() } }
}

/// Vergangenes Training ändern. Gilt erst nach „Speichern“.
struct PastWorkoutEditor: View {
    @State var workout: Workout
    @Environment(TrainingStore.self) private var training
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            WorkoutEditor(workout: $workout)
                .navigationTitle("Bearbeiten").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Speichern") { save() }.disabled(workout.cleaned() == nil)
                    }
                }
        }
        .foregroundStyle(Color.ink)
        .interactiveDismissDisabled()
    }

    private func save() {
        guard var clean = workout.cleaned() else { return }
        let name = String(clean.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        clean.name = name.isEmpty ? "Training" : name
        if training.save(clean) { dismiss() }
    }
}

private struct WorkoutEditor: View {
    @Binding var workout: Workout
    @Environment(TrainingStore.self) private var training
    @Environment(AppModel.self) private var app
    @State private var isPicking = false
    @State private var shown: Row?

    var body: some View {
        let records = training.log.records(in: workout)
        ScrollView {
            VStack(spacing: Space.cards) {
                if workout.finished {
                    VStack(spacing: 8) {
                        TextField("Name", text: $workout.name).fontWeight(.semibold).frame(minHeight: 36).accessibilityLabel("Name des Trainings")
                        Divider()
                        DatePicker("Beginn", selection: Binding(get: { workout.startDate ?? workout.date.date() }, set: { workout.move(to: $0) }), in: ...Date.now)
                    }
                    .card(padding: 14)
                }
                ForEach(rows) { row in
                    ExerciseCard(
                        exercise: exercise(at: row.index),
                        records: records[row.index] ?? [:],
                        previous: training.log.sessions(of: row.exercise.exerciseId, before: workout.id),
                        info: training.exercise(row.exercise.exerciseId),
                        isRunning: !workout.finished,
                        canMoveUp: row.index > 0,
                        canMoveDown: row.index < workout.exercises.count - 1,
                        onMove: { move(row.index, by: $0) },
                        onReplace: { replace(row.index, with: $0) },
                        onShow: { shown = row },
                        onRemove: { remove(row.index) }
                    )
                }
                Button("Übung hinzufügen", systemImage: "plus") { isPicking = true }.buttonStyle(.soft)
            }
            .padding(Space.page)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { if !workout.finished { header } }
        .background(Color.background)
        .keyboardDone()
        // Antippen markiert die alte Zahl, die neue Eingabe ersetzt sie direkt.
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { note in
            guard let field = note.object as? UITextField, field.keyboardType == .decimalPad else { return }
            Task { field.selectAll(nil) }
        }
        .sheet(isPresented: $isPicking) {
            ExercisePicker(hidden: Set(workout.exercises.map(\.exerciseId))) { picked in
                workout.exercises += picked.map { Workout.exercise(id: $0.id, name: $0.name, kind: $0.kind, log: training.log) }
            }
        }
        .sheet(item: $shown) { row in
            NavigationStack {
                ExerciseDetail(id: row.exercise.exerciseId, name: row.exercise.name, kind: row.exercise.kind)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen") { shown = nil } } }
            }
        }
    }

    /// Bleibt beim Scrollen stehen: Zeit und Fortschritt sind immer im Blick.
    private var header: some View {
        let total = workout.exercises.reduce(0) { $0 + $1.sets.count }
        return VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(workout.startDate ?? .now, style: .timer).font(.metricSmall.monospacedDigit()).accessibilityLabel("Dauer")
                Spacer(minLength: 8)
                Text("\(workout.setCount) von \(Format.count(total, "Satz", "Sätzen"))\(workout.volume > 0 ? " · \(Format.whole(workout.volume)) kg" : "")")
                    .font(.subheadline.weight(.medium).monospacedDigit()).foregroundStyle(Color.muted)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            GeometryReader { geo in
                Capsule().fill(Color.tintSoft)
                    .overlay(alignment: .leading) { Capsule().fill(Color.brand).frame(width: geo.size.width * (total > 0 ? Double(workout.setCount) / Double(total) : 0)) }
            }
            .frame(height: 6).accessibilityHidden(true)
        }
        .animation(.snappy, value: workout.setCount)
        .padding(.horizontal, Space.page).padding(.top, 4).padding(.bottom, 10)
        .background(Color.background)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private struct Row: Identifiable {
        let id: String
        let index: Int
        let exercise: WorkoutExercise
    }

    /// Bleibt beim Verschieben gleich, auch wenn dieselbe Übung zweimal vorkommt.
    private var rows: [Row] {
        var seen: [String: Int] = [:]
        return workout.exercises.enumerated().map { i, e in
            seen[e.exerciseId, default: 0] += 1
            return Row(id: "\(e.exerciseId)-\(seen[e.exerciseId]!)", index: i, exercise: e)
        }
    }

    /// Beim Entfernen fragt SwiftUI die alte Zeile manchmal noch einmal ab, deshalb mit Prüfung.
    private func exercise(at i: Int) -> Binding<WorkoutExercise> {
        Binding {
            i < workout.exercises.count ? workout.exercises[i] : WorkoutExercise(exerciseId: "", name: "", kind: .weight, sets: [])
        } set: {
            if i < workout.exercises.count, workout.exercises[i].exerciseId == $0.exerciseId { workout.exercises[i] = $0 }
        }
    }

    private func move(_ i: Int, by step: Int) {
        guard workout.exercises.indices.contains(i + step) else { return }
        withAnimation(.snappy) { workout.exercises.swapAt(i, i + step) }
    }

    private func remove(_ i: Int) {
        guard workout.exercises.indices.contains(i) else { return }
        let old = workout.exercises[i]
        withAnimation(.snappy) { _ = workout.exercises.remove(at: i) }
        // Beim Bearbeiten eines alten Trainings gibt es stattdessen „Abbrechen“.
        guard !workout.finished else { return }
        app.show("\(old.name) entfernt") {
            guard var now = training.active, now.id == workout.id else { return }
            now.exercises.insert(old, at: min(i, now.exercises.count))
            training.update(now)
        }
    }

    private func replace(_ i: Int, with e: Exercise) {
        let old = workout.exercises[i]
        var new = Workout.exercise(id: e.id, name: e.name, kind: e.kind, log: training.log,
                                   plan: .init(exerciseId: e.id, name: e.name, kind: e.kind, sets: max(1, old.sets.count), repsLow: old.repsLow ?? 8, repsHigh: old.repsHigh ?? 12))
        (new.repsLow, new.repsHigh) = (old.repsLow, old.repsHigh)
        withAnimation(.snappy) { workout.exercises[i] = new }
    }
}

private struct ExerciseCard: View {
    @Binding var exercise: WorkoutExercise
    let records: [Int: PersonalRecord]
    let previous: [ExerciseSession]
    let info: Exercise?
    let isRunning: Bool
    let canMoveUp: Bool
    let canMoveDown: Bool
    let onMove: (Int) -> Void
    let onReplace: (Exercise) -> Void
    let onShow: () -> Void
    let onRemove: () -> Void
    @Environment(TrainingStore.self) private var training
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            title
            if let last = previous.last {
                Text("\(Format.day(last.date)): \(Format.sets(last.sets, last.kind))").font(.subheadline).foregroundStyle(Color.muted)
                    .accessibilityLabel("Letztes Mal, \(Format.day(last.date)): \(Format.sets(last.sets, last.kind))")
            } else {
                Text("Zum ersten Mal. Trag ein, was du schaffst.").font(.subheadline).foregroundStyle(Color.muted)
            }
            if isRunning { suggestion }
            let next = exercise.sets.firstIndex { !$0.done }
            VStack(spacing: 8) {
                if !size.isAccessibilitySize { columns }
                ForEach(Array(exercise.sets.indices), id: \.self) { i in
                    SetRow(exercise: exercise.name, kind: exercise.kind, number: i + 1, set: set(at: i), record: records[i], isNext: isRunning && i == next) {
                        withAnimation(.snappy) { _ = exercise.sets.remove(at: i) }
                    }
                }
            }
            Button("Satz hinzufügen", systemImage: "plus") { withAnimation(.snappy) { exercise.addSet() } }
                .buttonStyle(.textLink)
                .accessibilityLabel("Satz hinzufügen, \(exercise.name)")
        }
        .card(padding: 14)
    }

    private var title: some View {
        HStack(spacing: 8) {
            Button(action: onShow) { Text(exercise.name).font(.headline).multilineTextAlignment(.leading).frame(minHeight: 44).contentShape(.rect) }
                .buttonStyle(.row).accessibilityHint("Zeigt Verlauf und Beschreibung")
            Spacer(minLength: 0)
            Menu {
                Button("Verlauf und Beschreibung", systemImage: "chart.line.uptrend.xyaxis", action: onShow)
                if let other = info?.alternative.flatMap({ training.exercise($0) }), !exercise.sets.contains(where: \.done) {
                    Button("Ersetzen: \(other.name)", systemImage: "arrow.triangle.2.circlepath") { onReplace(other) }
                }
                if canMoveUp { Button("Nach oben", systemImage: "arrow.up") { onMove(-1) } }
                if canMoveDown { Button("Nach unten", systemImage: "arrow.down") { onMove(1) } }
                Button("Entfernen", systemImage: "trash", role: .destructive, action: onRemove)
            } label: { Image(systemName: "ellipsis").fontWeight(.bold).foregroundStyle(Color.muted).frame(width: 44, height: 44).contentShape(.rect) }
                .accessibilityLabel("\(exercise.name): Optionen")
        }
    }

    /// Nur ein Vorschlag. Ohne „Übernehmen“ bleiben die Werte vom letzten Mal stehen.
    @ViewBuilder private var suggestion: some View {
        if let p = TrainingLog.progression(previous, exercise: info, repsLow: exercise.repsLow ?? 8, repsHigh: exercise.repsHigh ?? 12), exercise.sets.contains(where: { !$0.done }) {
            let next = exercise.applying(p)
            if next != exercise || p.kind == .repeatFirst {
                VStack(alignment: .leading, spacing: 4) {
                    AdaptiveRow(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Label("Vorschlag", systemImage: "arrow.up.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.brandText)
                            Text(p.title).fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if next != exercise {
                            Button("Übernehmen") { withAnimation(.snappy) { exercise = next } }
                                .buttonStyle(.pill)
                                .accessibilityLabel("Vorschlag übernehmen, \(exercise.name)")
                        }
                    }
                    Text(p.reason).font(.footnote).foregroundStyle(Color.muted)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.tintSoft, in: .rect(cornerRadius: 14))
            }
        }
    }

    private var columns: some View {
        HStack(spacing: 6) {
            Text("Satz").frame(width: 40)
            ForEach(exercise.kind.columns, id: \.title) { Text($0.path == \.kg && Exercise.isAssisted(exercise.exerciseId) ? "kg Hilfe" : $0.title).frame(maxWidth: .infinity) }
            if exercise.kind != .cardio { Text("RIR").frame(width: 44) }
            Color.clear.frame(width: 52, height: 1)
        }
        .font(.footnote).foregroundStyle(Color.muted).lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    private func set(at i: Int) -> Binding<WorkoutSet> {
        Binding { i < exercise.sets.count ? exercise.sets[i] : WorkoutSet() } set: { if i < exercise.sets.count { exercise.sets[i] = $0 } }
    }
}

struct SetColumn {
    let title: String
    let spoken: String
    let range: ClosedRange<Double>
    let path: WritableKeyPath<WorkoutSet, Double?>

    static let kg = SetColumn(title: "kg", spoken: "Gewicht", range: 0...1000, path: \.kg)
    static let reps = SetColumn(title: "Wdh.", spoken: "Wiederholungen", range: 1...1000, path: \.reps)
    static let seconds = SetColumn(title: "Sek.", spoken: "Sekunden", range: 1...36_000, path: \.sec)
    static let minutes = SetColumn(title: "Min.", spoken: "Minuten", range: 0.1...1440, path: \.min)
    static let km = SetColumn(title: "km", spoken: "Kilometer", range: 0...1000, path: \.km)
}

extension ExerciseKind {
    var columns: [SetColumn] {
        switch self { case .weight: [.kg, .reps]; case .body: [.reps, .kg]; case .time: [.seconds, .kg]; case .cardio: [.minutes, .km] }
    }
}

private struct SetRow: View {
    let exercise: String
    let kind: ExerciseKind
    let number: Int
    @Binding var set: WorkoutSet
    let record: PersonalRecord?
    /// Der nächste offene Satz ist hervorgehoben.
    let isNext: Bool
    let onDelete: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let isDone = set.done && set.isComplete(kind)
        VStack(alignment: .leading, spacing: 4) {
            if size.isAccessibilitySize {
                // Bei sehr großer Schrift passt nicht alles in eine Zeile.
                VStack(alignment: .leading, spacing: 8) {
                    HStack { options; Spacer(); if kind != .cardio { rir }; check(isDone) }
                    ForEach(kind.columns, id: \.title) { c in
                        HStack { Text(c.title).font(.subheadline).foregroundStyle(Color.muted).frame(width: 90, alignment: .leading).accessibilityHidden(true); field(c, isDone) }
                    }
                }
                .padding(.bottom, 10)
            } else {
                HStack(spacing: 6) {
                    options
                    ForEach(kind.columns, id: \.title) { field($0, isDone) }
                    if kind != .cardio { rir }
                    check(isDone)
                }
            }
            if let record, isDone {
                Label(record.title, systemImage: "trophy.fill").font(.footnote.weight(.semibold)).foregroundStyle(Color.brandText).padding(.leading, size.isAccessibilitySize ? 0 : 46)
                    .transition(.scale(scale: 0.8, anchor: .leading).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: isDone)
        .sensoryFeedback(trigger: isDone) { _, now in now ? (record == nil ? SensoryFeedback.impact : SensoryFeedback.success) : nil }
    }

    private var options: some View {
        Menu {
            Button("Satz löschen", systemImage: "trash", role: .destructive, action: onDelete)
        } label: {
            Text("\(number)").font(.system(.headline, design: .rounded)).foregroundStyle(isNext ? Color.brandText : Color.muted)
                .minimumScaleFactor(0.6).lineLimit(1).frame(minWidth: 40, minHeight: 52).contentShape(.rect)
        }
        .accessibilityLabel("\(exercise) Satz \(number): Optionen")
    }

    private func field(_ c: SetColumn, _ isDone: Bool) -> some View {
        SetField(label: "\(exercise) Satz \(number) \(c.spoken)", value: Binding(get: { set[keyPath: c.path] }, set: { set[keyPath: c.path] = $0 }), range: c.range, isDone: isDone)
    }

    private func check(_ isDone: Bool) -> some View {
        Button {
            set.done = !isDone
            if set.done { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
        } label: {
            Image(systemName: "checkmark").font(.title3.bold()).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(isDone ? Color.onBrand : Color.brandText)
                .frame(width: 52, height: 52)
                .background(isDone ? Color.brand : Color.tintSoft, in: .rect(cornerRadius: 14))
                .overlay { if isNext && !isDone { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.brand, lineWidth: 2) } }
        }
        .buttonStyle(.row)
        .disabled(!set.isComplete(kind)).opacity(set.isComplete(kind) ? 1 : 0.45)
        .accessibilityLabel("\(exercise) Satz \(number) abhaken").accessibilityAddTraits(isDone ? .isSelected : [])
    }

    private var rirText: String { self.set.rir.map { "\($0)" } ?? "–" }

    /// Wie viele Wiederholungen wären noch gegangen? Freiwillig.
    private var rir: some View {
        Menu {
            Picker("Wie viele Wiederholungen wären noch gegangen?", selection: $set.rir) {
                Text("Keine Angabe").tag(Int?.none)
                ForEach(0...5, id: \.self) { Text($0 == 0 ? "0, mehr ging nicht" : $0 == 5 ? "5 oder mehr" : "\($0)").tag(Int?.some($0)) }
            }
            .pickerStyle(.inline)
        } label: {
            Text(size.isAccessibilitySize ? "RIR \(rirText)" : rirText).font(size.isAccessibilitySize ? .subheadline : .title3.weight(.medium)).foregroundStyle(set.rir == nil ? Color.muted : Color.ink)
                .lineLimit(1).padding(.horizontal, size.isAccessibilitySize ? 10 : 0)
                .frame(minWidth: 44, minHeight: 52)
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.outline) }
                .contentShape(.rect)
        }
        .accessibilityLabel("\(exercise) Satz \(number) RIR").accessibilityValue(set.rir.map { "\($0)" } ?? "Keine Angabe")
    }
}
