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

    public struct Workout: Codable, Equatable, Sendable {
        public struct Exercise: Codable, Equatable, Sendable {
            public var exerciseId: String
            public var name: String
            public var kind: ExerciseKind
            public var sets: [Set]
        }
        public struct Set: Codable, Equatable, Sendable {
            public var done: Bool
            public var kg: Double?
            public var reps: Double?
            public var sec: Double?
            public var min: Double?
            public var km: Double?
        }
        public var id: String
        public var date: Day
        public var name: String
        public var finished: Bool
        public var exercises: [Exercise]
        public init(id: String, date: Day, name: String, finished: Bool, exercises: [Exercise]) {
            (self.id, self.date, self.name, self.finished, self.exercises) = (id, date, name, finished, exercises)
        }
    }

    public struct OwnExercise: Codable, Equatable, Sendable {
        public var id: String
        public var name: String
        public var muscle: String
        public var kind: ExerciseKind
        public init(id: String, name: String, muscle: String, kind: ExerciseKind) { (self.id, self.name, self.muscle, self.kind) = (id, name, muscle, kind) }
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

    public enum ExerciseKind: String, Codable, Sendable { case weight, body, time, cardio }

    public var version = 1
    public var profile: Profile?
    public var goals: [Goal] = []
    public var entries: [Entry] = []
    public var ownFoods: [OwnFood] = []
    public var weights: [WeightPoint] = []
    public var workouts: [Workout] = []
    public var ownExercises: [OwnExercise] = []
    public var savedMeals: [SavedMeal] = []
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
    enum CodingKeys: String, CodingKey { case version, profile, goals, entries, ownFoods, weights, workouts, ownExercises, savedMeals, lastBackup }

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
                text(w.id) && text(w.name) && w.exercises.allSatisfy { e in
                    text(e.exerciseId) && text(e.name) && e.sets.allSatisfy { s in [s.kg, s.reps, s.sec, s.min, s.km].allSatisfy { $0.map { (0...100_000).contains($0) } ?? true } }
                }
            }
            && ownExercises.allSatisfy { text($0.id) && text($0.name) }
            && savedMeals.allSatisfy { m in
                text(m.id) && text(m.name) && !m.items.isEmpty && m.items.allSatisfy { text($0.foodId) && text($0.name) && (0.1...10_000).contains($0.grams) && ok($0.nutrients) }
            }
            && unique(savedMeals.map(\.id)) && unique(entries.map(\.id)) && unique(ownFoods.map(\.id)) && unique(workouts.map(\.id)) && unique(ownExercises.map(\.id))
    }
}
