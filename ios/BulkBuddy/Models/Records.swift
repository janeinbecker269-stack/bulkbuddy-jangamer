import BulkBuddyCore
import Foundation
import SwiftData

// Tage stehen als fortlaufende Nummer in der Datenbank (Day.number). So lassen sie sich
// schnell filtern und hängen nicht von Uhrzeit oder Zeitzone ab.

@Model
final class ProfileRecord {
    var sex: String
    var birthYear: Int
    var heightCm: Double
    var activity: String
    var pace: String

    init(_ p: Profile) {
        (sex, birthYear, heightCm, activity, pace) = (p.sex.rawValue, p.birthYear, p.heightCm, p.activity.rawValue, p.pace.rawValue)
    }

    var value: Profile {
        Profile(sex: Sex(rawValue: sex) ?? .m, birthYear: birthYear, heightCm: heightCm, activity: Activity(rawValue: activity) ?? .medium, pace: Pace(rawValue: pace) ?? .calm)
    }
}

/// Tagesziel ab einem bestimmten Tag. Vergangene Tage behalten ihr altes Ziel.
@Model
final class GoalRecord {
    var fromDay: Int
    var kcal: Double
    var protein: Double
    var fat: Double
    var carbs: Double

    init(_ g: Goal) {
        (fromDay, kcal, protein, fat, carbs) = (g.from.number, g.targets.kcal, g.targets.p, g.targets.f, g.targets.c)
    }

    var value: Goal { Goal(from: Day(number: fromDay), targets: Targets(kcal: kcal, p: protein, f: fat, c: carbs)) }
}

/// Tagebucheintrag mit den Nährwerten der gegessenen Menge. Er ändert sich nie von selbst,
/// auch wenn das Lebensmittel später geändert oder gelöscht wird.
@Model
final class EntryRecord {
    #Index<EntryRecord>([\.day], [\.createdAt])

    var id: String
    var day: Int
    var meal: String
    var foodID: String
    var name: String
    var grams: Double
    var kcal: Double
    var protein: Double?
    var fat: Double?
    var carbs: Double?
    var isEstimate: Bool
    var createdAt: Date

    init(id: String = UUID().uuidString, day: Day, meal: Meal, foodID: String, name: String, grams: Double, nutrients n: Nutrients, isEstimate: Bool = false, createdAt: Date = .now) {
        (self.id, self.day, self.meal, self.foodID, self.name, self.grams) = (id, day.number, meal.rawValue, foodID, name, grams)
        (kcal, protein, fat, carbs) = (n.kcal, n.p, n.f, n.c)
        (self.isEstimate, self.createdAt) = (isEstimate, createdAt)
    }

    var mealValue: Meal { Meal(rawValue: meal) ?? .snack }
    var nutrients: Nutrients {
        get { Nutrients(kcal: kcal, p: protein, f: fat, c: carbs) }
        set { (kcal, protein, fat, carbs) = (newValue.kcal, newValue.p, newValue.f, newValue.c) }
    }
    /// Zurückgerechnet auf 100 g, um die Menge später ändern zu können.
    var per100: Nutrients { nutrients.scaled(toGrams: 10_000 / grams) }

    /// Unabhängige Kopie, um ein Löschen rückgängig zu machen.
    func copy() -> EntryRecord {
        EntryRecord(id: id, day: Day(number: day), meal: mealValue, foodID: foodID, name: name, grams: grams, nutrients: nutrients, isEstimate: isEstimate, createdAt: createdAt)
    }
}

@Model
final class OwnFoodRecord {
    var id: String
    var name: String
    var kcal: Double
    var protein: Double?
    var fat: Double?
    var carbs: Double?
    var barcode: String?
    var isFromOpenFoodFacts: Bool

    init(id: String = "own-\(UUID().uuidString)", name: String, per100 n: Nutrients, barcode: String? = nil, isFromOpenFoodFacts: Bool = false) {
        (self.id, self.name, self.barcode, self.isFromOpenFoodFacts) = (id, name, barcode, isFromOpenFoodFacts)
        (kcal, protein, fat, carbs) = (n.kcal, n.p, n.f, n.c)
    }

    var per100: Nutrients {
        get { Nutrients(kcal: kcal, p: protein, f: fat, c: carbs) }
        set { (kcal, protein, fat, carbs) = (newValue.kcal, newValue.p, newValue.f, newValue.c) }
    }
    var food: Food { Food(id: id, name: name, per100: per100, isOwn: true) }
}

@Model
final class WeightRecord {
    var day: Int
    var kg: Double
    init(day: Day, kg: Double) { (self.day, self.kg) = (day.number, kg) }
    var value: WeightPoint { WeightPoint(date: Day(number: day), kg: kg) }
}

// Training: Ein Training hat Übungen, eine Übung hat Sätze. SwiftData merkt sich bei Listen
// keine Reihenfolge, deshalb steht sie in `position`. Rekorde und Statistik werden nicht
// gespeichert, sondern immer aus den Sätzen berechnet.

@Model
final class WorkoutRecord {
    #Index<WorkoutRecord>([\.id], [\.day])

    var id: String
    var day: Int
    var name: String
    var isFinished: Bool
    /// Fehlt bei Trainings aus der Web-App.
    var startedAt: Date?
    var endedAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \WorkoutExerciseRecord.workout) var exercises: [WorkoutExerciseRecord] = []

    init(_ w: Workout) {
        (id, day, name, isFinished, startedAt, endedAt) = (w.id, w.date.number, w.name, w.finished, w.startDate, w.endDate)
    }

    func update(_ w: Workout) {
        (day, name, isFinished, startedAt, endedAt) = (w.date.number, w.name, w.finished, w.startDate, w.endDate)
    }

    var value: Workout {
        Workout(id: id, date: Day(number: day), name: name, finished: isFinished,
                exercises: exercises.sorted { $0.position < $1.position }.map(\.value), start: startedAt, end: endedAt)
    }
}

@Model
final class WorkoutExerciseRecord {
    var position: Int
    var exerciseID: String
    /// Name und Art bleiben im Training stehen, auch wenn eine eigene Übung später gelöscht wird.
    var name: String
    var kind: String
    var repsLow: Int?
    var repsHigh: Int?
    var workout: WorkoutRecord?
    @Relationship(deleteRule: .cascade, inverse: \SetRecord.exercise) var sets: [SetRecord] = []

    init(_ e: WorkoutExercise, position: Int) {
        self.position = position
        (exerciseID, name, kind, repsLow, repsHigh) = (e.exerciseId, e.name, e.kind.rawValue, e.repsLow, e.repsHigh)
    }

    func update(_ e: WorkoutExercise, position: Int) {
        self.position = position
        (exerciseID, name, kind, repsLow, repsHigh) = (e.exerciseId, e.name, e.kind.rawValue, e.repsLow, e.repsHigh)
    }

    var value: WorkoutExercise {
        WorkoutExercise(exerciseId: exerciseID, name: name, kind: ExerciseKind(rawValue: kind) ?? .weight,
                        sets: sets.sorted { $0.position < $1.position }.map(\.value), repsLow: repsLow, repsHigh: repsHigh)
    }
}

@Model
final class SetRecord {
    var position: Int
    var isDone: Bool
    var kg: Double?
    var reps: Double?
    var seconds: Double?
    var minutes: Double?
    var km: Double?
    var rir: Int?
    var exercise: WorkoutExerciseRecord?

    init(_ s: WorkoutSet, position: Int) {
        self.position = position
        (isDone, kg, reps, seconds, minutes, km, rir) = (s.done, s.kg, s.reps, s.sec, s.min, s.km, s.rir)
    }

    func update(_ s: WorkoutSet) {
        (isDone, kg, reps, seconds, minutes, km, rir) = (s.done, s.kg, s.reps, s.sec, s.min, s.km, s.rir)
    }

    var value: WorkoutSet { WorkoutSet(done: isDone, kg: kg, reps: reps, sec: seconds, min: minutes, km: km, rir: rir) }
}

@Model
final class PlanRecord {
    var id: String
    var name: String
    var position: Int
    @Relationship(deleteRule: .cascade, inverse: \PlanExerciseRecord.plan) var exercises: [PlanExerciseRecord] = []

    init(id: String, name: String, position: Int) { (self.id, self.name, self.position) = (id, name, position) }

    var value: TrainingPlan { TrainingPlan(id: id, name: name, exercises: exercises.sorted { $0.position < $1.position }.map(\.value)) }
}

@Model
final class PlanExerciseRecord {
    var position: Int
    var exerciseID: String
    var name: String
    var kind: String
    var sets: Int
    var repsLow: Int
    var repsHigh: Int
    var plan: PlanRecord?

    init(_ x: TrainingPlan.Item, position: Int) {
        self.position = position
        (exerciseID, name, kind, sets, repsLow, repsHigh) = (x.exerciseId, x.name, x.kind.rawValue, x.sets, x.repsLow, x.repsHigh)
    }

    var value: TrainingPlan.Item {
        .init(exerciseId: exerciseID, name: name, kind: ExerciseKind(rawValue: kind) ?? .weight, sets: sets, repsLow: repsLow, repsHigh: repsHigh)
    }
}

@Model
final class OwnExerciseRecord {
    var id: String
    var name: String
    var muscle: String
    var kind: String
    var equipment: String?
    var info: String?

    init(_ e: Exercise) {
        (id, name, muscle, kind, equipment, info) = (e.id, e.name, e.muscle.rawValue, e.kind.rawValue, e.equipment, e.info)
    }

    func update(_ e: Exercise) {
        (name, muscle, kind, equipment, info) = (e.name, e.muscle.rawValue, e.kind.rawValue, e.equipment, e.info)
    }

    var value: Exercise {
        Exercise(id: id, name: name, muscle: Muscle(rawValue: muscle) ?? .fullBody, kind: ExerciseKind(rawValue: kind) ?? .weight, equipment: equipment, info: info)
    }
}

/// Selbst zusammengestellte Mahlzeit mit den Nährwerten vom Zeitpunkt des Speicherns.
@Model
final class SavedMealRecord {
    var id: String
    var name: String
    /// Zutaten als JSON ([Backup.SavedMeal.Item]).
    var payload: Data

    init(_ meal: Backup.SavedMeal) throws {
        (id, name, payload) = (meal.id, meal.name, try JSONEncoder().encode(meal.items))
    }

    var value: Backup.SavedMeal {
        Backup.SavedMeal(id: id, name: name, items: (try? JSONDecoder().decode([Backup.SavedMeal.Item].self, from: payload)) ?? [])
    }
}

/// Einzelne Merker, die zu den Nutzerdaten gehören.
@Model
final class MetaRecord {
    var lastBackupDay: Int?
    init(lastBackupDay: Int?) { self.lastBackupDay = lastBackupDay }
}
