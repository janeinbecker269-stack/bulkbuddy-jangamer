import Foundation

public enum Muscle: String, CaseIterable, Codable, Sendable, Identifiable {
    case chest = "Brust", back = "Rücken", shoulders = "Schultern", biceps = "Bizeps", triceps = "Trizeps", forearms = "Unterarme"
    case quads = "Quadrizeps", hamstrings = "Beinbeuger", glutes = "Gesäß", calves = "Waden", abs = "Bauch"
    case fullBody = "Ganzkörper", cardio = "Cardio"

    public var id: Self { self }

    /// Die Web-App fasst einige Gruppen zusammen. Nötig, damit Backups in beide Richtungen passen.
    public var webName: String {
        switch self { case .quads, .hamstrings: "Beine"; case .glutes: "Po"; default: rawValue }
    }
    public init?(webName: String) {
        switch webName {
        case "Beine": self = .quads
        case "Po": self = .glutes
        default: self.init(rawValue: webName)
        }
    }
}

/// Was pro Satz eingetragen wird.
public enum ExerciseKind: String, Codable, Sendable, CaseIterable {
    /// Gewicht × Wiederholungen
    case weight
    /// Wiederholungen, Zusatzgewicht möglich
    case body
    /// Haltezeit in Sekunden, Zusatzgewicht möglich
    case time
    /// Dauer in Minuten, Strecke möglich
    case cardio
}

public struct Exercise: Hashable, Sendable, Identifiable, Decodable {
    public let id: String
    public var name: String
    public var muscle: Muscle
    public var secondary: [Muscle]
    public var kind: ExerciseKind
    public var equipment: String?
    public var info: String?
    /// Kennung einer Übung, die dasselbe trainiert.
    public var alternative: String?
    public var aliases: [String]
    public var isOwn = false

    enum CodingKeys: String, CodingKey { case id, name, muscle, secondary, kind, equipment, info, alternative, aliases }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        muscle = try c.decode(Muscle.self, forKey: .muscle)
        secondary = try c.decodeIfPresent([Muscle].self, forKey: .secondary) ?? []
        kind = try c.decode(ExerciseKind.self, forKey: .kind)
        equipment = try c.decodeIfPresent(String.self, forKey: .equipment)
        info = try c.decodeIfPresent(String.self, forKey: .info)
        alternative = try c.decodeIfPresent(String.self, forKey: .alternative)
        aliases = try c.decodeIfPresent([String].self, forKey: .aliases) ?? []
    }

    public init(id: String, name: String, muscle: Muscle, kind: ExerciseKind, equipment: String? = nil, info: String? = nil, isOwn: Bool = true) {
        (self.id, self.name, self.muscle, self.kind, self.equipment, self.info, self.isOwn) = (id, name, muscle, kind, equipment, info, isOwn)
        (secondary, alternative, aliases) = ([], nil, [])
    }

    /// Bei Maschinen mit Unterstützung macht mehr Gewicht die Übung leichter.
    public static func isAssisted(_ id: String) -> Bool { id == "klimmzuge-mit-unterstutzung" || id == "dips-mit-unterstutzung" }
}

public struct WorkoutSet: Codable, Hashable, Sendable {
    public var done: Bool
    public var kg: Double?
    public var reps: Double?
    public var sec: Double?
    public var min: Double?
    public var km: Double?
    /// Wiederholungen, die noch möglich gewesen wären (Reps in Reserve).
    public var rir: Int?

    public init(done: Bool = false, kg: Double? = nil, reps: Double? = nil, sec: Double? = nil, min: Double? = nil, km: Double? = nil, rir: Int? = nil) {
        (self.done, self.kg, self.reps, self.sec, self.min, self.km, self.rir) = (done, kg, reps, sec, min, km, rir)
    }

    /// Reicht die Eingabe zum Abhaken? 0 kg ist erlaubt (leere Maschine), 0 Wiederholungen nicht.
    public func isComplete(_ kind: ExerciseKind) -> Bool {
        switch kind {
        case .weight: kg != nil && (reps ?? 0) > 0
        case .body: (reps ?? 0) > 0
        case .time: (sec ?? 0) > 0
        case .cardio: (min ?? 0) > 0
        }
    }

    /// Dieselben Werte als Vorgabe für ein neues Training.
    public var asTemplate: WorkoutSet {
        var s = self
        (s.done, s.rir) = (false, nil)
        return s
    }

    /// "34 kg × 9"
    public func text(_ kind: ExerciseKind) -> String {
        func n(_ v: Double?) -> String { NumberInput.text(v ?? 0) }
        let extra = (kg ?? 0) > 0 ? " + \(n(kg)) kg" : ""
        return switch kind {
        case .weight: "\(n(kg)) kg × \(n(reps))"
        case .body: "\(n(reps)) Wdh.\(extra)"
        case .time: "\(n(sec)) Sek.\(extra)"
        case .cardio: "\(n(min)) Min.\((km ?? 0) > 0 ? " · \(n(km)) km" : "")"
        }
    }
}

public struct WorkoutExercise: Codable, Hashable, Sendable {
    public var exerciseId: String
    /// Name und Art stehen im Training selbst, damit alte Trainings lesbar bleiben, auch wenn die Übung gelöscht wird.
    public var name: String
    public var kind: ExerciseKind
    public var sets: [WorkoutSet]
    /// Angestrebter Wiederholungsbereich aus dem Plan.
    public var repsLow: Int?
    public var repsHigh: Int?

    public init(exerciseId: String, name: String, kind: ExerciseKind, sets: [WorkoutSet], repsLow: Int? = nil, repsHigh: Int? = nil) {
        (self.exerciseId, self.name, self.kind, self.sets, self.repsLow, self.repsHigh) = (exerciseId, name, kind, sets, repsLow, repsHigh)
    }

    /// Bewegtes Gewicht der abgehakten Sätze.
    public var volume: Double {
        guard kind == .weight, !Exercise.isAssisted(exerciseId) else { return 0 }
        return sets.reduce(0) { $0 + ($1.done ? ($1.kg ?? 0) * ($1.reps ?? 0) : 0) }
    }
}

public struct Workout: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var date: Day
    public var name: String
    public var finished: Bool
    public var exercises: [WorkoutExercise]
    /// Sekunden seit 1970. Trainings aus der Web-App haben keine Uhrzeit.
    public var start: Double?
    public var end: Double?

    public init(id: String, date: Day, name: String, finished: Bool, exercises: [WorkoutExercise], start: Date? = nil, end: Date? = nil) {
        (self.id, self.date, self.name, self.finished, self.exercises) = (id, date, name, finished, exercises)
        (self.start, self.end) = (start?.timeIntervalSince1970, end?.timeIntervalSince1970)
    }

    public var startDate: Date? { start.map { Date(timeIntervalSince1970: $0) } }
    public var endDate: Date? { end.map { Date(timeIntervalSince1970: $0) } }
    public var minutes: Int? {
        guard let start, let end, end > start else { return nil }
        return max(1, Int(((end - start) / 60).rounded()))
    }
    public var volume: Double { exercises.reduce(0) { $0 + $1.volume } }
    public var setCount: Int { exercises.reduce(0) { $0 + $1.sets.count(where: \.done) } }
}

public struct TrainingPlan: Codable, Hashable, Sendable, Identifiable {
    public struct Item: Codable, Hashable, Sendable {
        public var exerciseId: String
        public var name: String
        public var kind: ExerciseKind
        public var sets: Int
        public var repsLow: Int
        public var repsHigh: Int
        public init(exerciseId: String, name: String, kind: ExerciseKind, sets: Int = 3, repsLow: Int = 8, repsHigh: Int = 12) {
            (self.exerciseId, self.name, self.kind, self.sets, self.repsLow, self.repsHigh) = (exerciseId, name, kind, sets, repsLow, repsHigh)
        }
    }
    public var id: String
    public var name: String
    public var hint: String?
    public var exercises: [Item]
    public init(id: String, name: String, hint: String? = nil, exercises: [Item]) { (self.id, self.name, self.hint, self.exercises) = (id, name, hint, exercises) }
}

/// Mitgelieferte Übungen und Vorlagen.
public struct ExerciseCatalog: Sendable {
    public let exercises: [Exercise]
    public let byID: [String: Exercise]
    public let templates: [TrainingPlan]

    static func load() throws -> ExerciseCatalog {
        let list = try Catalog.decode([Exercise].self, "exercises")
        return ExerciseCatalog(exercises: list, byID: Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) }), templates: try Catalog.decode([TrainingPlan].self, "plans"))
    }

    /// Bei gleich guten Treffern gilt die Reihenfolge im Katalog: gängige Übungen zuerst, eigene ganz vorn.
    public func find(_ query: String, muscle: Muscle? = nil, own: [Exercise] = []) -> [Exercise] {
        let tokens = FoodSearch.normalize(query).split(separator: " ").map(String.init)
        return (own + exercises).enumerated().compactMap { i, e -> (e: Exercise, score: Int, i: Int)? in
            guard muscle == nil || e.muscle == muscle else { return nil }
            guard let first = tokens.first else { return (e, 0, i) }
            let name = FoodSearch.normalize(e.name)
            let compact = name.replacingOccurrences(of: " ", with: "")
            let rest = FoodSearch.normalize((e.aliases + [e.muscle.rawValue, e.equipment ?? ""]).joined(separator: " "))
            guard tokens.allSatisfy({ name.contains($0) || compact.contains($0) || rest.contains($0) }) else { return nil }
            return (e, (name.hasPrefix(first) ? 2 : 0) + (tokens.allSatisfy { name.contains($0) } ? 1 : 0), i)
        }
        .sorted { $0.score != $1.score ? $0.score > $1.score : $0.i < $1.i }
        .map(\.e)
    }
}
