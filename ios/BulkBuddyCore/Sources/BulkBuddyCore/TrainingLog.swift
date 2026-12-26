import Foundation

/// Eine Übung an einem Trainingstag, nur mit abgehakten Sätzen.
public struct ExerciseSession: Hashable, Sendable, Identifiable {
    public let workoutID: String
    public let exerciseID: String
    public let date: Day
    public let kind: ExerciseKind
    public let sets: [WorkoutSet]
    public var id: String { workoutID }

    /// Vergleichbare Last. Bei Unterstützungsmaschinen ist weniger Gewicht die größere Leistung.
    func load(_ s: WorkoutSet) -> Double { Exercise.isAssisted(exerciseID) ? -(s.kg ?? 0) : s.kg ?? 0 }

    /// Zweites Merkmal nach dem Gewicht: Wiederholungen, Sekunden oder Minuten.
    static func amount(_ s: WorkoutSet, _ kind: ExerciseKind) -> Double {
        switch kind { case .weight, .body: s.reps ?? 0; case .time: s.sec ?? 0; case .cardio: s.min ?? 0 }
    }

    /// Meiste Last, bei Gleichstand mehr Wiederholungen. Bei Ausdauer erst Strecke, dann Dauer.
    public var best: WorkoutSet {
        sets.dropFirst().reduce(sets[0]) { a, b in rank(b) > rank(a) ? b : a }
    }
    private func rank(_ s: WorkoutSet) -> (Double, Double) { (kind == .cardio ? s.km ?? 0 : load(s), Self.amount(s, kind)) }

    public var topKg: Double { best.kg ?? 0 }
    /// Summe der Wiederholungen, Sekunden oder Minuten.
    public var totalAmount: Double { sets.reduce(0) { $0 + Self.amount($1, kind) } }
    public var totalKm: Double { sets.reduce(0) { $0 + ($1.km ?? 0) } }
    public var volume: Double { WorkoutExercise(exerciseId: exerciseID, name: "", kind: kind, sets: sets).volume }
    /// Geschätztes Maximum für eine Wiederholung nach Epley. Über 12 Wiederholungen zu ungenau.
    public var estimatedMax: Double? {
        guard kind == .weight, !Exercise.isAssisted(exerciseID) else { return nil }
        return sets.compactMap { s in
            guard let kg = s.kg, let r = s.reps, kg > 0, (1...12).contains(r) else { return nil }
            return r == 1 ? kg : kg * (1 + r / 30)
        }.max()
    }
}

public enum PersonalRecord: Hashable, Sendable {
    case weight, reps, duration, distance
}

public struct Comparison: Hashable, Sendable {
    public enum Verdict: Sendable { case better, same, worse }
    public let previous: ExerciseSession
    public let verdict: Verdict
    public let kgChange: Double
    /// Änderung der Wiederholungen (Sekunden, Minuten) im besten Satz.
    public let amountChange: Double
    public let volumeChange: Double
}

/// Vorschlag fürs nächste Mal. Wird nie von selbst übernommen.
public struct Progression: Hashable, Sendable {
    public enum Kind: Sendable { case moreWeight, moreReps, repeatFirst, lessWeight }
    public let kind: Kind
    public let sets: [WorkoutSet]
    public let title: String
    public let reason: String
}

public struct WeekStat: Hashable, Sendable, Identifiable {
    /// Montag
    public let start: Day
    public let volume: Double
    public let days: Int
    public var id: Day { start }
}

public struct MonthStat: Hashable, Sendable, Identifiable {
    public let start: Day
    public let days: Int
    public var id: Day { start }
}

public struct RecordEntry: Hashable, Sendable, Identifiable {
    public let exerciseID: String
    public let name: String
    public let kind: ExerciseKind
    public let set: WorkoutSet
    public let date: Day
    public var id: String { exerciseID }
}

/// Alle abgeschlossenen Trainings, fertig sortiert. Grundlage für Vergleiche, Rekorde und Diagramme.
/// Es wird nur gerechnet, was wirklich gespeichert ist.
public struct TrainingLog: Sendable {
    /// Älteste zuerst.
    public let workouts: [Workout]
    private let sessions: [String: [ExerciseSession]]
    private let names: [String: String]

    public static let empty = TrainingLog([])

    public init(_ all: [Workout]) {
        workouts = all.enumerated().filter(\.element.finished)
            .sorted { a, b in
                if a.element.date != b.element.date { return a.element.date < b.element.date }
                if let x = a.element.start, let y = b.element.start, x != y { return x < y }
                return a.offset < b.offset
            }
            .map(\.element)
        var found: [String: [ExerciseSession]] = [:]
        var names: [String: String] = [:]
        for w in workouts {
            // Steht eine Übung zweimal im selben Training, zählt sie als eine Einheit.
            var merged: [String: (kind: ExerciseKind, sets: [WorkoutSet])] = [:]
            for e in w.exercises {
                let done = e.sets.filter(\.done)
                guard !done.isEmpty else { continue }
                merged[e.exerciseId, default: (e.kind, [])].sets += done
                names[e.exerciseId] = e.name
            }
            for (id, m) in merged {
                found[id, default: []].append(ExerciseSession(workoutID: w.id, exerciseID: id, date: w.date, kind: m.kind, sets: m.sets))
            }
        }
        (sessions, self.names) = (found, names)
    }

    /// Älteste zuerst. Mit `before` nur die Einheiten vor diesem Training.
    public func sessions(of exerciseID: String, before workoutID: String? = nil) -> [ExerciseSession] {
        let all = sessions[exerciseID] ?? []
        guard let workoutID, let position = workouts.firstIndex(where: { $0.id == workoutID }) else { return all }
        let earlier = Set(workouts[..<position].map(\.id))
        return all.filter { earlier.contains($0.workoutID) }
    }

    // MARK: Rekorde

    /// Ist dieser Satz besser als alles davor? Ohne frühere Sätze gibt es nichts zu schlagen.
    public static func record(_ set: WorkoutSet, exerciseID: String, kind: ExerciseKind, after earlier: [WorkoutSet]) -> PersonalRecord? {
        guard !earlier.isEmpty, set.isComplete(kind) else { return nil }
        let amount = { ExerciseSession.amount($0, kind) }
        if kind == .cardio {
            let km = set.km ?? 0
            if km > 0, let far = earlier.compactMap(\.km).max(), km > far { return .distance }
            return amount(set) > earlier.map(amount).max()! ? .duration : nil
        }
        let sign: Double = Exercise.isAssisted(exerciseID) ? -1 : 1
        let load = { (s: WorkoutSet) in sign * (s.kg ?? 0) }
        if load(set) > earlier.map(load).max()! { return .weight }
        let sameOrHeavier = earlier.filter { load($0) >= load(set) }.map(amount).max()!
        return amount(set) > sameOrHeavier ? (kind == .time ? .duration : .reps) : nil
    }

    /// Rekorde in einem Training: Nummer der Übung → Nummer des Satzes → Art.
    public func records(in workout: Workout) -> [Int: [Int: PersonalRecord]] {
        var result: [Int: [Int: PersonalRecord]] = [:]
        var inThisWorkout: [String: [WorkoutSet]] = [:]
        for (i, e) in workout.exercises.enumerated() {
            let base = sessions(of: e.exerciseId, before: workout.id).flatMap(\.sets)
            guard !base.isEmpty else { continue }
            for (j, s) in e.sets.enumerated() where s.done {
                result[i, default: [:]][j] = Self.record(s, exerciseID: e.exerciseId, kind: e.kind, after: base + inThisWorkout[e.exerciseId, default: []])
                inThisWorkout[e.exerciseId, default: []].append(s)
            }
        }
        return result.filter { !$0.value.isEmpty }
    }

    /// Bester Satz je Übung, zuletzt aufgestellte zuerst.
    public var bestSets: [RecordEntry] {
        sessions.compactMap { id, list -> RecordEntry? in
            guard let kind = list.last?.kind else { return nil }
            let everything = ExerciseSession(workoutID: "", exerciseID: id, date: list[0].date, kind: kind, sets: list.flatMap(\.sets))
            let best = everything.best
            let date = list.first { $0.sets.contains { $0.kg == best.kg && ExerciseSession.amount($0, kind) == ExerciseSession.amount(best, kind) && $0.km == best.km } }?.date ?? list[0].date
            return RecordEntry(exerciseID: id, name: names[id] ?? "", kind: kind, set: best, date: date)
        }
        .sorted { $0.date != $1.date ? $0.date > $1.date : $0.name < $1.name }
    }

    // MARK: Vergleich und Steigerung

    public static func compare(_ now: ExerciseSession, with previous: ExerciseSession) -> Comparison {
        let (a, b) = (now.best, previous.best)
        let kg = (a.kg ?? 0) - (b.kg ?? 0)
        let load = now.kind == .cardio ? (a.km ?? 0) - (b.km ?? 0) : now.load(a) - now.load(b)
        let amount = ExerciseSession.amount(a, now.kind) - ExerciseSession.amount(b, now.kind)
        let volume = now.volume - previous.volume
        let decisive = [load, amount, volume].first { $0 != 0 } ?? 0
        return Comparison(previous: previous, verdict: decisive > 0 ? .better : decisive < 0 ? .worse : .same, kgChange: kg, amountChange: amount, volumeChange: volume)
    }

    /// Doppelte Progression: erst mehr Wiederholungen, dann mehr Gewicht.
    public static func progression(_ history: [ExerciseSession], exercise: Exercise?, repsLow: Int = 8, repsHigh: Int = 12) -> Progression? {
        guard let last = history.last, last.kind != .cardio else { return nil }
        let (low, high) = (Double(repsLow), Double(max(repsLow, repsHigh)))
        var sets = last.sets.map(\.asTemplate)
        let n = NumberInput.text

        if last.kind == .time {
            guard let i = sets.indices.min(by: { (sets[$0].sec ?? 0) < (sets[$1].sec ?? 0) }) else { return nil }
            sets[i].sec = (sets[i].sec ?? 0) + 5
            return Progression(kind: .moreReps, sets: sets, title: "Satz \(i + 1): \(sets[i].text(.time))", reason: "5 Sekunden länger halten als beim letzten Mal.")
        }

        let assisted = Exercise.isAssisted(last.exerciseID)
        let top = last.topKg
        let work = sets.indices.filter { (sets[$0].kg ?? 0) == top }
        let reps = { (i: Int) in sets[i].reps ?? 0 }
        let atLimit = work.contains { last.sets[$0].rir == 0 }
        let step = step(for: exercise)
        let hasWeight = last.kind == .weight || top > 0

        if work.allSatisfy({ reps($0) >= high }), hasWeight, top > 0 {
            if atLimit {
                return Progression(kind: .repeatFirst, sets: sets, title: "Gleiches Gewicht wiederholen", reason: "Alle Sätze haben \(repsHigh) Wiederholungen, aber einer ging bis ans Limit (RIR 0). Schaff es noch einmal mit etwas Reserve.")
            }
            let next = assisted ? max(0, top - step) : top + step
            for i in work { (sets[i].kg, sets[i].reps) = (next, low) }
            return Progression(kind: .moreWeight, sets: sets, title: "\(n(next)) kg × \(repsLow)", reason: "Alle Sätze mit \(n(top)) kg haben \(repsHigh) Wiederholungen erreicht. \(assisted ? "Weniger Unterstützung" : "Mehr Gewicht") ist möglich.")
        }

        if hasWeight, top > step, history.count >= 2, !assisted {
            let before = history[history.count - 2]
            let tooHeavy = { (s: ExerciseSession) in s.topKg >= top && s.sets.filter { ($0.kg ?? 0) == s.topKg }.allSatisfy { ($0.reps ?? 0) < low } }
            if tooHeavy(last), tooHeavy(before) {
                for i in work { (sets[i].kg, sets[i].reps) = (top - step, low) }
                return Progression(kind: .lessWeight, sets: sets, title: "\(n(top - step)) kg × \(repsLow)", reason: "Zweimal hintereinander unter \(repsLow) Wiederholungen. Mit etwas weniger Gewicht baust du sauberer auf.")
            }
        }

        guard let i = work.min(by: { reps($0) < reps($1) }) else { return nil }
        sets[i].reps = reps(i) + 1
        return Progression(kind: .moreReps, sets: sets, title: "Satz \(i + 1): \(sets[i].text(last.kind))",
                           reason: reps(i) > high ? "Eine Wiederholung mehr als beim letzten Mal." : "Eine Wiederholung mehr. Schaffen alle Sätze \(repsHigh), kommt mehr Gewicht dazu.")
    }

    /// Kleinster sinnvoller Gewichtssprung.
    static func step(for exercise: Exercise?) -> Double {
        guard let exercise else { return 2.5 }
        if exercise.equipment?.hasPrefix("Kurzhantel") == true { return 2 }
        let heavyLegs = [Muscle.quads, .hamstrings, .glutes].contains(exercise.muscle) && ["Langhantel", "Maschine", "Multipresse"].contains(exercise.equipment ?? "")
        return heavyLegs ? 5 : 2.5
    }

    // MARK: Statistik

    public var trainingDays: Set<Day> { Set(workouts.map(\.date)) }

    /// Volumen und Trainingstage je Woche, ohne Lücken. Beginnt frühestens mit dem ersten Training.
    public func weeks(_ count: Int, until today: Day) -> [WeekStat] {
        guard let first = workouts.first?.date else { return [] }
        let last = today.weekStart
        let start = max(first.weekStart, last.adding(-7 * (count - 1)))
        guard start <= last else { return [] }
        let grouped = Dictionary(grouping: workouts, by: \.date.weekStart)
        return stride(from: start.number, through: last.number, by: 7).map { n in
            let list = grouped[Day(number: n)] ?? []
            return WeekStat(start: Day(number: n), volume: list.reduce(0) { $0 + $1.volume }, days: Set(list.map(\.date)).count)
        }
    }

    public func months(_ count: Int, until today: Day) -> [MonthStat] {
        guard let first = workouts.first?.date else { return [] }
        let grouped = Dictionary(grouping: trainingDays, by: \.monthStart)
        var month = today.monthStart
        var result: [MonthStat] = []
        while result.count < count, month >= first.monthStart {
            result.append(MonthStat(start: month, days: grouped[month]?.count ?? 0))
            month = month.adding(-1).monthStart
        }
        return result.reversed()
    }

    /// Trainingstage pro Woche im Schnitt der letzten 28 Tage. Wer erst kürzer trainiert, wird nur an dieser Zeit gemessen.
    public func daysPerWeek(until today: Day) -> Double? {
        guard let first = workouts.first?.date, first <= today else { return nil }
        let span = min(28, max(7, today.number - first.number + 1))
        let days = trainingDays.count { $0 <= today && $0.number > today.number - span }
        return Double(days) / (Double(span) / 7)
    }
}

extension Day {
    /// Montag derselben Woche.
    public var weekStart: Day { adding(-(((number + 3) % 7 + 7) % 7)) }
    public var monthStart: Day { adding(1 - day) }
}

extension Workout {
    /// Neue Übung: Die Werte vom letzten Mal stehen als Vorgabe da und müssen abgehakt werden.
    public static func exercise(id: String, name: String, kind: ExerciseKind, log: TrainingLog, plan: TrainingPlan.Item? = nil) -> WorkoutExercise {
        var sets = log.sessions(of: id).last?.sets.map(\.asTemplate) ?? []
        if let count = plan?.sets, count > 0 {
            sets = Array(sets.prefix(count))
            while sets.count < count { sets.append(sets.last ?? WorkoutSet()) }
        }
        if sets.isEmpty { sets = [WorkoutSet()] }
        return WorkoutExercise(exerciseId: id, name: name, kind: kind, sets: sets, repsLow: plan?.repsLow, repsHigh: plan?.repsHigh)
    }

    public static func start(_ plan: TrainingPlan, log: TrainingLog, at now: Date, id: String = UUID().uuidString) -> Workout {
        Workout(id: id, date: Day(now), name: plan.name, finished: false,
                exercises: plan.exercises.map { exercise(id: $0.exerciseId, name: $0.name, kind: $0.kind, log: log, plan: $0) }, start: now)
    }

    public func repeated(at now: Date, id: String = UUID().uuidString) -> Workout {
        Workout(id: id, date: Day(now), name: name, finished: false, exercises: exercises.map { e in
            var e = e
            e.sets = e.sets.map(\.asTemplate)
            return e
        }, start: now)
    }

    /// Als Plan speichern: Übungen und Satzzahl bleiben, jede Übung kommt einmal vor.
    public func asPlan(id: String = UUID().uuidString) -> TrainingPlan {
        var seen = Set<String>()
        return TrainingPlan(id: id, name: name, exercises: exercises.filter { seen.insert($0.exerciseId).inserted }.map {
            .init(exerciseId: $0.exerciseId, name: $0.name, kind: $0.kind, sets: max(1, $0.sets.count), repsLow: $0.repsLow ?? 8, repsHigh: $0.repsHigh ?? 12)
        })
    }
}

extension Workout {
    /// Sätze, die eingetragen, aber nicht abgehakt sind. Sie gehen beim Beenden verloren, deshalb vorher nachfragen.
    public var openSets: Int { exercises.reduce(0) { n, e in n + e.sets.count { !$0.done && $0.isComplete(e.kind) } } }

    /// Behält nur abgehakte, vollständige Sätze. nil, wenn nichts übrig bleibt.
    public func cleaned() -> Workout? {
        var w = self
        w.exercises = exercises.compactMap { e in
            var e = e
            e.sets = e.sets.filter { $0.done && $0.isComplete(e.kind) }
            return e.sets.isEmpty ? nil : e
        }
        return w.exercises.isEmpty ? nil : w
    }

    /// Verlegt den Beginn. Die Dauer bleibt gleich.
    public mutating func move(to newStart: Date) {
        let s = newStart.timeIntervalSince1970
        if let start, let end { self.end = s + (end - start) }
        (start, date) = (s, Day(newStart))
    }

    public func finish(at now: Date) -> Workout? {
        guard var w = cleaned() else { return nil }
        (w.finished, w.end) = (true, now.timeIntervalSince1970)
        return w
    }
}

extension WorkoutExercise {
    /// Übernimmt einen Vorschlag. Schon abgehakte Sätze bleiben, wie sie sind.
    public func applying(_ p: Progression) -> WorkoutExercise {
        var e = self
        for (i, s) in p.sets.enumerated() {
            if i >= e.sets.count { e.sets.append(s) } else if !e.sets[i].done { e.sets[i] = s }
        }
        return e
    }

    /// Neuer Satz mit den Werten des letzten.
    public mutating func addSet() { sets.append(sets.last?.asTemplate ?? WorkoutSet()) }
}

extension TrainingPlan {
    /// Ordnet nach Muskelgruppe. Innerhalb einer Gruppe bleibt die Reihenfolge.
    public mutating func sortByMuscle(_ muscle: (String) -> Muscle?) {
        let order = Dictionary(uniqueKeysWithValues: Muscle.allCases.enumerated().map { ($1, $0) })
        exercises = exercises.enumerated()
            .map { (key: muscle($1.exerciseId).flatMap { order[$0] } ?? .max, i: $0, item: $1) }
            .sorted { ($0.key, $0.i) < ($1.key, $1.i) }
            .map(\.item)
    }
}
