import BulkBuddyCore
import Foundation
import SwiftData

/// Alle Schreibzugriffe an einer Stelle. Gelesen wird in den Ansichten über @Query.
extension ModelContext {
    /// Speichert sofort. Schlägt das fehl, werden die Änderungen zurückgenommen, damit die Anzeige nicht lügt.
    func commit() throws {
        do { try save() } catch {
            rollback()
            throw error
        }
    }

    func setGoal(_ targets: Targets, from day: Day) throws {
        let n = day.number
        for old in try fetch(FetchDescriptor<GoalRecord>(predicate: #Predicate { $0.fromDay == n })) { delete(old) }
        insert(GoalRecord(Goal(from: day, targets: targets)))
    }

    func setProfile(_ profile: Profile) throws {
        for old in try fetch(FetchDescriptor<ProfileRecord>()) { delete(old) }
        insert(ProfileRecord(profile))
    }

    /// Ein Wert pro Tag, der letzte zählt.
    func setWeight(_ kg: Double, on day: Day) throws {
        let n = day.number
        for old in try fetch(FetchDescriptor<WeightRecord>(predicate: #Predicate { $0.day == n })) { delete(old) }
        insert(WeightRecord(day: day, kg: (kg * 10).rounded() / 10))
    }

    func setLastBackup(_ day: Day) throws {
        for old in try fetch(FetchDescriptor<MetaRecord>()) { delete(old) }
        insert(MetaRecord(lastBackupDay: day.number))
    }

    func makeBackup() throws -> Backup {
        var b = Backup()
        b.profile = try fetch(FetchDescriptor<ProfileRecord>()).first?.value
        b.goals = try fetch(FetchDescriptor<GoalRecord>(sortBy: [SortDescriptor(\.fromDay)])).map(\.value)
        b.entries = try fetch(FetchDescriptor<EntryRecord>(sortBy: [SortDescriptor(\.createdAt)])).map {
            .init(id: $0.id, date: Day(number: $0.day), meal: $0.mealValue, foodId: $0.foodID, name: $0.name, grams: $0.grams, nutrients: $0.nutrients, estimated: $0.isEstimate ? true : nil)
        }
        b.ownFoods = try fetch(FetchDescriptor<OwnFoodRecord>()).map {
            .init(id: $0.id, name: $0.name, per100: $0.per100, barcode: $0.barcode, fromOpenFoodFacts: $0.isFromOpenFoodFacts ? true : nil)
        }
        b.weights = try fetch(FetchDescriptor<WeightRecord>(sortBy: [SortDescriptor(\.day)])).map(\.value)
        b.workouts = try workouts()
        b.ownExercises = try ownExercises().map { .init($0) }
        b.plans = try plans()
        b.savedMeals = try fetch(FetchDescriptor<SavedMealRecord>(sortBy: [SortDescriptor(\.name)])).map(\.value)
        b.lastBackup = try fetch(FetchDescriptor<MetaRecord>()).first?.lastBackupDay.map { Day(number: $0) }
        return b
    }

    /// Ersetzt alle Daten durch das (bereits geprüfte) Backup.
    func restore(_ b: Backup) throws {
        try deleteEverything()
        if let p = b.profile { insert(ProfileRecord(p)) }
        for g in b.goals { insert(GoalRecord(g)) }
        // Die Datei kennt keine Uhrzeiten. Die Reihenfolge bleibt über fortlaufende Zeitstempel erhalten.
        let start = Date.now.addingTimeInterval(-Double(b.entries.count))
        for (i, e) in b.entries.enumerated() {
            insert(EntryRecord(id: e.id, day: e.date, meal: e.meal, foodID: e.foodId, name: e.name, grams: e.grams, nutrients: e.nutrients, isEstimate: e.estimated ?? false, createdAt: start.addingTimeInterval(Double(i))))
        }
        for f in b.ownFoods { insert(OwnFoodRecord(id: f.id, name: f.name, per100: f.per100, barcode: f.barcode, isFromOpenFoodFacts: f.fromOpenFoodFacts ?? false)) }
        for w in b.weights { insert(WeightRecord(day: w.date, kg: w.kg)) }
        for w in b.workouts { insertNew(w) }
        for x in b.ownExercises { insert(OwnExerciseRecord(x.exercise)) }
        for (i, p) in b.plans.enumerated() { insertNew(p, position: i) }
        for m in b.savedMeals { insert(try SavedMealRecord(m)) }
        insert(MetaRecord(lastBackupDay: b.lastBackup?.number))
    }

    func deleteEverything() throws {
        func clear<T: PersistentModel>(_ type: T.Type) throws { for x in try fetch(FetchDescriptor<T>()) { delete(x) } }
        try clear(ProfileRecord.self)
        try clear(GoalRecord.self)
        try clear(EntryRecord.self)
        try clear(OwnFoodRecord.self)
        try clear(WeightRecord.self)
        // Übungen und Sätze hängen am Training bzw. Plan und werden mit gelöscht.
        try clear(WorkoutRecord.self)
        try clear(PlanRecord.self)
        try clear(OwnExerciseRecord.self)
        try clear(SavedMealRecord.self)
        try clear(MetaRecord.self)
    }
}

// MARK: Training

extension ModelContext {
    /// Alle Trainings, älteste zuerst.
    func workouts() throws -> [Workout] {
        // Sätze und Übungen vorab in einem Rutsch laden, sonst fragt SwiftData für jedes Training einzeln nach.
        let sets = try fetch(FetchDescriptor<SetRecord>())
        let exercises = try fetch(FetchDescriptor<WorkoutExerciseRecord>())
        return try withExtendedLifetime((sets, exercises)) {
            try fetch(FetchDescriptor<WorkoutRecord>(sortBy: [SortDescriptor(\.day), SortDescriptor(\.startedAt)])).map(\.value)
        }
    }

    func plans() throws -> [TrainingPlan] { try fetch(FetchDescriptor<PlanRecord>(sortBy: [SortDescriptor(\.position)])).map(\.value) }
    func ownExercises() throws -> [Exercise] { try fetch(FetchDescriptor<OwnExerciseRecord>(sortBy: [SortDescriptor(\.name)])).map(\.value) }

    private func record(workout id: String) throws -> WorkoutRecord? { try fetch(FetchDescriptor<WorkoutRecord>(predicate: #Predicate { $0.id == id })).first }

    private func insertNew(_ w: Workout) {
        let record = WorkoutRecord(w)
        insert(record)
        for (i, e) in w.exercises.enumerated() { insertNew(e, position: i, in: record) }
    }

    private func insertNew(_ e: WorkoutExercise, position: Int, in workout: WorkoutRecord) {
        let record = WorkoutExerciseRecord(e, position: position)
        insert(record)
        record.workout = workout
        for (i, s) in e.sets.enumerated() { insertNew(s, position: i, in: record) }
    }

    private func insertNew(_ s: WorkoutSet, position: Int, in exercise: WorkoutExerciseRecord) {
        let record = SetRecord(s, position: position)
        insert(record)
        record.exercise = exercise
    }

    /// Legt das Training an oder gleicht das gespeicherte ab. Geschrieben wird nur, was sich geändert hat.
    func store(_ w: Workout) throws {
        guard let record = try record(workout: w.id) else { return insertNew(w) }
        let old = record.exercises.sorted { $0.position < $1.position }
        record.update(w)
        for (i, e) in w.exercises.enumerated() {
            guard i < old.count else { insertNew(e, position: i, in: record); continue }
            let x = old[i]
            let oldSets = x.sets.sorted { $0.position < $1.position }
            x.update(e, position: i)
            for (j, s) in e.sets.enumerated() {
                if j >= oldSets.count { insertNew(s, position: j, in: x) } else {
                    oldSets[j].position = j
                    if oldSets[j].value != s { oldSets[j].update(s) }
                }
            }
            for s in oldSets.dropFirst(e.sets.count) { delete(s) }
        }
        for x in old.dropFirst(w.exercises.count) { delete(x) }
    }

    func deleteWorkout(_ id: String) throws { if let r = try record(workout: id) { delete(r) } }

    private func insertNew(_ p: TrainingPlan, position: Int) {
        let record = PlanRecord(id: p.id, name: p.name, position: position)
        insert(record)
        for (i, x) in p.exercises.enumerated() {
            let item = PlanExerciseRecord(x, position: i)
            insert(item)
            item.plan = record
        }
    }

    /// Ein geänderter Plan behält seinen Platz in der Liste, neue kommen ans Ende.
    func store(_ p: TrainingPlan) throws {
        let all = try fetch(FetchDescriptor<PlanRecord>())
        let old = all.first { $0.id == p.id }
        let position = old?.position ?? (all.map(\.position).max() ?? -1) + 1
        if let old { delete(old) }
        insertNew(p, position: position)
    }

    func deletePlan(_ id: String) throws {
        for r in try fetch(FetchDescriptor<PlanRecord>(predicate: #Predicate { $0.id == id })) { delete(r) }
    }

    func store(_ e: Exercise) throws {
        let id = e.id
        if let old = try fetch(FetchDescriptor<OwnExerciseRecord>(predicate: #Predicate { $0.id == id })).first { old.update(e) } else { insert(OwnExerciseRecord(e)) }
    }

    func deleteOwnExercise(_ id: String) throws {
        for r in try fetch(FetchDescriptor<OwnExerciseRecord>(predicate: #Predicate { $0.id == id })) { delete(r) }
    }
}

extension EntryRecord {
    var asItem: Backup.SavedMeal.Item { .init(foodId: foodID, name: name, grams: grams, nutrients: nutrients) }
}

extension AppModel {
    /// Trägt mehrere Lebensmittel auf einmal ein, mit einem gemeinsamen Rückgängig.
    @discardableResult
    func add(_ items: [Backup.SavedMeal.Item], as title: String, day: Day, meal: Meal, in context: ModelContext) -> Bool {
        let start = Date.now
        let records = items.enumerated().map { i, x in
            EntryRecord(day: day, meal: meal, foodID: x.foodId, name: x.name, grams: x.grams, nutrients: x.nutrients, createdAt: start.addingTimeInterval(Double(i) / 1000))
        }
        let ids = Set(records.map(\.id))
        let number = day.number
        guard write(context, { records.forEach(context.insert) }) else { return false }
        show("\(title) eingetragen") {
            self.write(context) {
                for e in try context.fetch(FetchDescriptor<EntryRecord>(predicate: #Predicate { $0.day == number })) where ids.contains(e.id) { context.delete(e) }
            }
        }
        return true
    }

    /// Führt eine Änderung aus und speichert sie. Fehler werden angezeigt statt verschluckt.
    @discardableResult
    func write(_ context: ModelContext, _ change: () throws -> Void) -> Bool {
        do {
            try change()
            try context.commit()
            return true
        } catch {
            context.rollback()
            show("Das konnte nicht gespeichert werden. Ist noch Speicher frei?")
            return false
        }
    }
}
