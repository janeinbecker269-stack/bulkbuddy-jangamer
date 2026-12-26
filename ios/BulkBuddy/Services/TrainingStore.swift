import BulkBuddyCore
import Foundation
import SwiftData

/// Trainingsdaten für die Oberfläche. Jede Änderung landet zuerst in der Datenbank und erst dann hier.
@Observable
final class TrainingStore {
    /// Abgeschlossene Trainings, Grundlage für Vergleiche, Rekorde und Diagramme.
    private(set) var log = TrainingLog.empty
    /// Das laufende Training. Es übersteht auch das Schließen der App.
    private(set) var active: Workout?
    private(set) var plans: [TrainingPlan] = []
    private(set) var ownExercises: [Exercise] = []
    /// Ist das laufende Training gerade aufgeklappt?
    var showsActive = false

    @ObservationIgnored private let app: AppModel
    @ObservationIgnored private let context: ModelContext

    init(app: AppModel, context: ModelContext) {
        (self.app, self.context) = (app, context)
        reload()
    }

    /// Alles neu einlesen, z. B. nach einem Backup.
    func reload() {
        do {
            let all = try context.workouts()
            log = TrainingLog(all)
            active = all.last { !$0.finished }
            plans = try context.plans()
            ownExercises = try context.ownExercises()
        } catch {
            app.show("Deine Trainings konnten nicht geladen werden.")
        }
    }

    // MARK: Übungen

    func exercise(_ id: String) -> Exercise? { ownExercises.first { $0.id == id } ?? app.catalog?.training.byID[id] }
    var templates: [TrainingPlan] { app.catalog?.training.templates ?? [] }
    func find(_ query: String, muscle: Muscle?) -> [Exercise] { app.catalog?.training.find(query, muscle: muscle, own: ownExercises) ?? [] }

    @discardableResult
    func save(_ e: Exercise) -> Bool {
        guard app.write(context, { try context.store(e) }) else { return false }
        ownExercises = (ownExercises.filter { $0.id != e.id } + [e]).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return true
    }

    /// Vergangene Trainings bleiben erhalten, sie kennen Namen und Art selbst.
    func delete(_ e: Exercise) {
        guard app.write(context, { try context.deleteOwnExercise(e.id) }) else { return }
        ownExercises.removeAll { $0.id == e.id }
        app.show("\(e.name) gelöscht") { self.save(e) }
    }

    // MARK: Laufendes Training

    /// Ohne Plan beginnt ein leeres Training.
    func start(_ plan: TrainingPlan? = nil) { begin(Workout.start(plan ?? TrainingPlan(id: "", name: "Training", exercises: []), log: log, at: .now)) }
    func startAgain(_ w: Workout) { begin(w.repeated(at: .now)) }

    private func begin(_ w: Workout) {
        // Es läuft immer nur ein Training. Ein zweites würde das erste verdecken.
        if active == nil { update(w) }
        showsActive = active != nil
    }

    func update(_ w: Workout) { if app.write(context, { try context.store(w) }) { active = w } }

    /// Schließt das Training ab. nil, wenn kein Satz abgehakt ist oder das Speichern scheitert.
    func finish() -> Workout? {
        guard let done = active?.finish(at: .now), save(done) else { return nil }
        active = nil
        return done
    }

    func discard() {
        guard let w = active, app.write(context, { try context.deleteWorkout(w.id) }) else { return }
        (active, showsActive) = (nil, false)
        app.show("Training verworfen") { if self.active == nil { self.update(w) } }
    }

    // MARK: Vergangene Trainings

    @discardableResult
    func save(_ finished: Workout) -> Bool {
        guard app.write(context, { try context.store(finished) }) else { return false }
        log = TrainingLog(log.workouts.filter { $0.id != finished.id } + [finished])
        return true
    }

    func delete(_ w: Workout) {
        guard app.write(context, { try context.deleteWorkout(w.id) }) else { return }
        log = TrainingLog(log.workouts.filter { $0.id != w.id })
        app.show("Training gelöscht") { self.save(w) }
    }

    // MARK: Pläne

    @discardableResult
    func save(_ p: TrainingPlan) -> Bool {
        guard app.write(context, { try context.store(p) }) else { return false }
        if let i = plans.firstIndex(where: { $0.id == p.id }) { plans[i] = p } else { plans.append(p) }
        return true
    }

    func delete(_ p: TrainingPlan) {
        guard app.write(context, { try context.deletePlan(p.id) }) else { return }
        plans.removeAll { $0.id == p.id }
        app.show("\(p.name) gelöscht") { self.save(p) }
    }
}
