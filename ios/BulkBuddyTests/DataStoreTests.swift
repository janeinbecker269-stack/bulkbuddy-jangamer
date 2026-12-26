import BulkBuddyCore
import Foundation
import SwiftData
import Testing
@testable import BulkBuddy

/// Prüft die Datenbank: Speichern, Ersetzen, Umzug und Löschen.
@MainActor
@Suite struct DataStoreTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        let schema = Schema(versionedSchema: SchemaV1.self)
        container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private func day(_ s: String) -> Day { Day(s)! }
    private let targets = Targets(kcal: 2980, p: 125, f: 65, c: 474)

    @Test func oneGoalAndOneWeightPerDay() throws {
        try context.setGoal(targets, from: day("2026-12-25"))
        try context.setGoal(Targets(kcal: 3200, p: 130, f: 70, c: 500), from: day("2026-12-25"))
        try context.setGoal(targets, from: day("2026-12-26"))
        try context.setWeight(70.54, on: day("2026-12-25"))
        try context.setWeight(71, on: day("2026-12-25"))
        try context.commit()
        let b = try context.makeBackup()
        #expect(b.goals.map(\.targets.kcal) == [3200, 2980])
        #expect(b.weights == [WeightPoint(date: day("2026-12-25"), kg: 71)])
    }

    @Test func moveFromWebAppKeepsEverything() throws {
        let json = """
        {"version":1,"profile":{"sex":"f","birthYear":2007,"heightCm":170,"activity":"high","pace":"fast"},
        "goals":[{"kcal":2600,"p":110,"f":55,"c":416,"from":"2026-12-20"}],
        "entries":[
          {"id":"a","date":"2026-12-24","meal":"breakfast","foodId":"C133000","name":"Haferflocken","grams":80,"nutrients":{"kcal":278.4,"p":10.56,"f":5.36,"c":42.64}},
          {"id":"b","date":"2026-12-24","meal":"dinner","foodId":"foto","name":"Pizza","grams":350,"nutrients":{"kcal":900,"p":null,"f":null,"c":null},"estimated":true}],
        "ownFoods":[{"id":"own-1","name":"Whey","per100":{"kcal":380,"p":75,"f":6,"c":7},"barcode":"3017620422003","fromOpenFoodFacts":true}],
        "weights":[{"date":"2026-12-24","kg":62.4}],
        "workouts":[{"id":"w","date":"2026-12-23","name":"Push","finished":true,"exercises":[{"exerciseId":"x","name":"Bankdrücken","kind":"weight","sets":[{"done":true,"kg":40,"reps":10}]}]}],
        "ownExercises":[{"id":"o","name":"Landmine","muscle":"Schultern","kind":"weight"}],
        "savedMeals":[{"id":"m","name":"Shake","items":[{"foodId":"M111300","name":"Vollmilch","grams":300,"nutrients":{"kcal":195,"p":10,"f":null,"c":14}}]}],"lastBackup":null}
        """
        let web = try Backup.parse(Data(json.utf8))
        try context.setWeight(99, on: day("2026-01-01")) // wird ersetzt
        try context.restore(web)
        try context.commit()
        #expect(try context.makeBackup() == web)
    }

    @Test func deleteLeavesNothing() throws {
        try context.setGoal(targets, from: .today)
        try context.setWeight(70, on: .today)
        try context.setLastBackup(.today)
        context.insert(EntryRecord(day: .today, meal: .lunch, foodID: "x", name: "Test", grams: 100, nutrients: Nutrients(kcal: 1, p: nil, f: nil, c: nil)))
        try context.commit()
        try context.deleteEverything()
        try context.commit()
        #expect(try context.makeBackup() == Backup())
    }

    @Test func changingTheAmountScalesTheEntry() {
        let e = EntryRecord(day: .today, meal: .lunch, foodID: "C133000", name: "Haferflocken", grams: 80, nutrients: Nutrients(kcal: 278.4, p: 10.56, f: nil, c: 42.64))
        let n = e.per100.scaled(toGrams: 40)
        #expect(abs(n.kcal - 139.2) < 1e-9)
        #expect(n.f == nil)
    }
}
