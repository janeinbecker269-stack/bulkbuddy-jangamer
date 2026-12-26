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

/// Training aus der Web-App. Die Oberfläche dafür folgt, die Daten gehen beim Umzug aber schon jetzt nicht verloren.
@Model
final class WorkoutRecord {
    var id: String
    var day: Int
    /// Vollständiges Training als JSON (Backup.Workout).
    var payload: Data
    init(id: String, day: Day, payload: Data) { (self.id, self.day, self.payload) = (id, day.number, payload) }
}

@Model
final class OwnExerciseRecord {
    var id: String
    var name: String
    var muscle: String
    var kind: String
    init(id: String, name: String, muscle: String, kind: String) { (self.id, self.name, self.muscle, self.kind) = (id, name, muscle, kind) }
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
