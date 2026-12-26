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
        var expected = web
        expected.ownExercises[0].target = .shoulders // die App ergänzt die genaue Muskelgruppe
        #expect(try context.makeBackup() == expected)
    }

    @Test func deleteLeavesNothing() throws {
        try context.setGoal(targets, from: .today)
        try context.setWeight(70, on: .today)
        try context.setLastBackup(.today)
        try context.store(push("w", [60, 60]))
        try context.store(push("w", [60]).asPlan(id: "p"))
        try context.store(Exercise(id: "o", name: "Eigene", muscle: .back, kind: .weight))
        context.insert(EntryRecord(day: .today, meal: .lunch, foodID: "x", name: "Test", grams: 100, nutrients: Nutrients(kcal: 1, p: nil, f: nil, c: nil)))
        try context.commit()
        try context.deleteEverything()
        try context.commit()
        #expect(try context.makeBackup() == Backup())
        // Auch keine verwaisten Sätze oder Planübungen
        #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutExerciseRecord>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<PlanExerciseRecord>()) == 0)
    }

    @Test func changingTheAmountScalesTheEntry() {
        let e = EntryRecord(day: .today, meal: .lunch, foodID: "C133000", name: "Haferflocken", grams: 80, nutrients: Nutrients(kcal: 278.4, p: 10.56, f: nil, c: 42.64))
        let n = e.per100.scaled(toGrams: 40)
        #expect(abs(n.kcal - 139.2) < 1e-9)
        #expect(n.f == nil)
    }

    // MARK: Training

    private func push(_ id: String, _ weights: [Double], day: Day = .today, finished: Bool = true) -> Workout {
        Workout(id: id, date: day, name: "Push", finished: finished, exercises: [
            WorkoutExercise(exerciseId: "bankdrucken", name: "Bankdrücken", kind: .weight, sets: weights.map { WorkoutSet(done: true, kg: $0, reps: 8, rir: 2) }, repsLow: 6, repsHigh: 10),
            WorkoutExercise(exerciseId: "plank", name: "Plank", kind: .time, sets: [WorkoutSet(done: true, sec: 60)]),
        ], start: Date(timeIntervalSince1970: 1_800_000_000), end: Date(timeIntervalSince1970: 1_800_003_000))
    }

    @Test func workoutChangesAreSavedExactly() throws {
        var w = push("w", [60, 62.5, 65])
        try context.store(w)
        try context.commit()
        #expect(try context.workouts() == [w])

        // Satz löschen, ändern, hinzufügen; Übungen tauschen
        w.exercises[0].sets.remove(at: 0)
        w.exercises[0].sets[0].reps = 9
        w.exercises[1].addSet()
        w.exercises.swapAt(0, 1)
        try context.store(w)
        try context.commit()
        #expect(try context.workouts() == [w])

        w.exercises.removeFirst()
        try context.store(w)
        try context.commit()
        #expect(try context.workouts() == [w])
        #expect(try context.fetchCount(FetchDescriptor<WorkoutExerciseRecord>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 2)
    }

    @Test func plansKeepTheirPlace() throws {
        for id in ["a", "b", "c"] { try context.store(TrainingPlan(id: id, name: id, exercises: [.init(exerciseId: "x", name: "x", kind: .weight)])) }
        try context.commit()
        try context.store(TrainingPlan(id: "a", name: "neu", exercises: [.init(exerciseId: "y", name: "y", kind: .body, sets: 4), .init(exerciseId: "x", name: "x", kind: .weight)]))
        try context.commit()
        #expect(try context.plans().map(\.name) == ["neu", "b", "c"])
        #expect(try context.plans()[0].exercises.map(\.exerciseId) == ["y", "x"])
    }

    @Test func fromStartToFinish() throws {
        let store = TrainingStore(app: AppModel(), context: context)
        #expect(store.save(push("alt", [60], day: Day.today.adding(-7))))
        store.start(TrainingPlan(id: "p", name: "Push", exercises: [.init(exerciseId: "bankdrucken", name: "Bankdrücken", kind: .weight, sets: 2)]))
        var w = try #require(store.active)
        #expect(w.exercises[0].sets.map(\.kg) == [60, 60], "Werte vom letzten Mal, ohne Steigerung")
        #expect(store.finish() == nil, "Ohne abgehakten Satz gibt es nichts zu speichern")
        w.exercises[0].sets[0] = WorkoutSet(done: true, kg: 62.5, reps: 8)
        store.update(w)

        // App wird geschlossen und neu geöffnet
        let again = TrainingStore(app: AppModel(), context: context)
        #expect(again.active == w)
        let done = try #require(again.finish())
        #expect(again.active == nil && done.setCount == 1)
        #expect(again.log.records(in: done) == [0: [0: .weight]])
        #expect(try context.workouts().map(\.finished) == [true, true])

        again.delete(done)
        #expect(try context.workouts().map(\.id) == ["alt"])
    }

    @Test func threeYearsOfTrainingLoadFast() throws {
        for i in 0..<450 {
            var w = push("w\(i)", [60, 60, 60, 60], day: Day.today.adding(-i * 2))
            w.exercises = (0..<6).map { n in
                var e = w.exercises[0]
                e.exerciseId = "e\(n)"
                return e
            }
            try context.store(w)
        }
        try context.commit()
        let fresh = ModelContext(container)
        let clock = ContinuousClock()
        var log = TrainingLog.empty
        let time = try clock.measure { log = TrainingLog(try fresh.workouts()) }
        print("LADEZEIT 450 Trainings, 10800 Sätze: \(time)")
        #expect(log.workouts.count == 450)
        #expect(time < .seconds(10))
    }
}
