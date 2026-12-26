import Foundation

/// Austauschformat zwischen Web-App und iOS-App, Version 1.
/// Beide Apps lesen und schreiben dieselbe Datei.
public struct Backup: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var id: String
        public var date: Day
        public var meal: Meal
        public var foodId: String
        public var name: String
        public var grams: Double
        public var nutrients: Nutrients
        public var estimated: Bool?
        public init(id: String, date: Day, meal: Meal, foodId: String, name: String, grams: Double, nutrients: Nutrients, estimated: Bool?) {
            (self.id, self.date, self.meal, self.foodId, self.name, self.grams, self.nutrients, self.estimated) = (id, date, meal, foodId, name, grams, nutrients, estimated)
        }
    }

    public struct OwnFood: Codable, Equatable, Sendable {
        public var id: String
        public var name: String
        public var per100: Nutrients
        public var barcode: String?
        public var fromOpenFoodFacts: Bool?
        public init(id: String, name: String, per100: Nutrients, barcode: String?, fromOpenFoodFacts: Bool?) {
            (self.id, self.name, self.per100, self.barcode, self.fromOpenFoodFacts) = (id, name, per100, barcode, fromOpenFoodFacts)
        }
    }

    public struct OwnExercise: Codable, Equatable, Sendable {
        public var id: String
        public var name: String
        /// Muskelgruppe mit dem Namen der Web-App ("Beine", "Po").
        public var muscle: String
        public var kind: ExerciseKind
        /// Genaue Muskelgruppe der iPhone-App.
        public var target: Muscle?
        public var equipment: String?
        public var info: String?

        public init(_ e: Exercise) {
            (id, name, muscle, kind, target, equipment, info) = (e.id, e.name, e.muscle.webName, e.kind, e.muscle, e.equipment, e.info)
        }
        public var exercise: Exercise {
            Exercise(id: id, name: name, muscle: target ?? Muscle(webName: muscle) ?? .fullBody, kind: kind, equipment: equipment, info: info)
        }
    }

    /// Selbst zusammengestellte Mahlzeit. Neu in der iPhone-App, ältere Dateien und die Web-App kennen sie nicht.
    public struct SavedMeal: Codable, Equatable, Hashable, Sendable, Identifiable {
        public struct Item: Codable, Equatable, Hashable, Sendable {
            public var foodId: String
            public var name: String
            public var grams: Double
            public var nutrients: Nutrients
            public init(foodId: String, name: String, grams: Double, nutrients: Nutrients) {
                (self.foodId, self.name, self.grams, self.nutrients) = (foodId, name, grams, nutrients)
            }
        }
        public var id: String
        public var name: String
        public var items: [Item]
        public init(id: String, name: String, items: [Item]) { (self.id, self.name, self.items) = (id, name, items) }
    }

    public var version = 1
    public var profile: Profile?
    public var goals: [Goal] = []
    public var entries: [Entry] = []
    public var ownFoods: [OwnFood] = []
    public var weights: [WeightPoint] = []
    public var workouts: [Workout] = []
    public var ownExercises: [OwnExercise] = []
    public var savedMeals: [SavedMeal] = []
    public var plans: [TrainingPlan] = []
    public var lastBackup: Day?

    public init() {}
}

public enum BackupError: LocalizedError, Equatable {
    case notABackup, otherVersion, damaged, noGoal
    public var errorDescription: String? {
        switch self {
        case .notABackup: "Das ist keine BulkBuddy-Datei."
        case .otherVersion: "Diese Datei stammt aus einer anderen Version von BulkBuddy."
        case .damaged: "Die Datei ist beschädigt oder unvollständig."
        case .noGoal: "In dieser Datei ist noch kein Tagesziel gespeichert."
        }
    }
}

extension Backup {
    enum CodingKeys: String, CodingKey { case version, profile, goals, entries, ownFoods, weights, workouts, ownExercises, savedMeals, plans, lastBackup }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        profile = try c.decode(Profile?.self, forKey: .profile)
        goals = try c.decode([Goal].self, forKey: .goals)
        entries = try c.decode([Entry].self, forKey: .entries)
        ownFoods = try c.decode([OwnFood].self, forKey: .ownFoods)
        weights = try c.decode([WeightPoint].self, forKey: .weights)
        // Backups der ersten Web-Version kennen noch kein Training.
        workouts = try c.decodeIfPresent([Workout].self, forKey: .workouts) ?? []
        ownExercises = try c.decodeIfPresent([OwnExercise].self, forKey: .ownExercises) ?? []
        savedMeals = try c.decodeIfPresent([SavedMeal].self, forKey: .savedMeals) ?? []
        plans = try c.decodeIfPresent([TrainingPlan].self, forKey: .plans) ?? []
        lastBackup = try c.decode(Day?.self, forKey: .lastBackup)
    }

    /// Leere Werte ausdrücklich als null, das verlangt die Prüfung der Web-App.
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(version, forKey: .version)
        try c.encode(profile, forKey: .profile)
        try c.encode(goals, forKey: .goals)
        try c.encode(entries, forKey: .entries)
        try c.encode(ownFoods, forKey: .ownFoods)
        try c.encode(weights, forKey: .weights)
        try c.encode(workouts, forKey: .workouts)
        try c.encode(ownExercises, forKey: .ownExercises)
        try c.encode(savedMeals, forKey: .savedMeals)
        try c.encode(plans, forKey: .plans)
        try c.encode(lastBackup, forKey: .lastBackup)
    }

    public func data() throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try e.encode(self)
    }

    /// Liest und prüft eine fremde Datei vollständig, bevor sie die App berührt.
    public static func parse(_ data: Data) throws -> Backup {
        struct Head: Decodable { let version: Int }
        guard let head = try? JSONDecoder().decode(Head.self, from: data) else { throw BackupError.notABackup }
        guard head.version == 1 else { throw BackupError.otherVersion }
        guard let b = try? JSONDecoder().decode(Backup.self, from: data), b.isPlausible else { throw BackupError.damaged }
        guard !b.goals.isEmpty else { throw BackupError.noGoal }
        return b
    }

    private var isPlausible: Bool {
        func text(_ s: String) -> Bool { !s.isEmpty && s.utf16.count <= 300 }
        func ok(_ n: Nutrients) -> Bool { (0...100_000).contains(n.kcal) && [n.p, n.f, n.c].allSatisfy { $0.map { (0...20_000).contains($0) } ?? true } }
        func unique(_ ids: [String]) -> Bool { Swift.Set(ids).count == ids.count }
        return (profile.map { (1900...2100).contains($0.birthYear) && (100...250).contains($0.heightCm) } ?? true)
            && goals.allSatisfy { (500...10_000).contains($0.targets.kcal) && [$0.targets.p, $0.targets.f, $0.targets.c].allSatisfy { (0...2000).contains($0) } }
            && entries.allSatisfy { text($0.id) && text($0.foodId) && text($0.name) && (0.1...10_000).contains($0.grams) && ok($0.nutrients) }
            && ownFoods.allSatisfy { text($0.id) && text($0.name) && ok($0.per100) }
            && weights.allSatisfy { (20...400).contains($0.kg) }
            && workouts.allSatisfy { w in
                text(w.id) && text(w.name) && [w.start, w.end].allSatisfy { (0...10_000_000_000).contains($0 ?? 0) } && w.exercises.allSatisfy { e in
                    text(e.exerciseId) && text(e.name) && e.sets.allSatisfy { s in [s.kg, s.reps, s.sec, s.min, s.km].allSatisfy { $0.map { (0...100_000).contains($0) } ?? true } && (0...20).contains(s.rir ?? 0) }
                }
            }
            && ownExercises.allSatisfy { text($0.id) && text($0.name) }
            && savedMeals.allSatisfy { m in
                text(m.id) && text(m.name) && !m.items.isEmpty && m.items.allSatisfy { text($0.foodId) && text($0.name) && (0.1...10_000).contains($0.grams) && ok($0.nutrients) }
            }
            && plans.allSatisfy { p in
                text(p.id) && text(p.name) && p.exercises.allSatisfy { text($0.exerciseId) && text($0.name) && (1...50).contains($0.sets) && (1...1000).contains($0.repsLow) && ($0.repsLow...1000).contains($0.repsHigh) }
            }
            && unique(plans.map(\.id)) && unique(savedMeals.map(\.id)) && unique(entries.map(\.id)) && unique(ownFoods.map(\.id)) && unique(workouts.map(\.id)) && unique(ownExercises.map(\.id))
    }
}
