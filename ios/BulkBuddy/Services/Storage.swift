import BulkBuddyCore
import SwiftData
import UIKit

/// Erste Version des Datenbankschemas. Spätere Änderungen bekommen eine neue Version
/// und einen Eintrag im Migrationsplan, damit Updates keine Nutzerdaten verlieren.
nonisolated enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [ProfileRecord.self, GoalRecord.self, EntryRecord.self, OwnFoodRecord.self, SavedMealRecord.self, WeightRecord.self, MetaRecord.self,
         WorkoutRecord.self, WorkoutExerciseRecord.self, SetRecord.self, PlanRecord.self, PlanExerciseRecord.self, OwnExerciseRecord.self]
    }
}

nonisolated enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum Storage {
    static func open() -> Result<ModelContainer, Error> {
        Result {
            let schema = Schema(versionedSchema: SchemaV1.self)
            // Gesundheitsnahe Daten bleiben auf dem Gerät: keine iCloud-Synchronisierung.
            var config = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
            #if DEBUG
            if let url = TestSupport.storeURL { config = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none) }
            #endif
            // Der Ordner fehlt beim allerersten Start.
            try FileManager.default.createDirectory(at: config.url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let container = try ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: config)
            #if DEBUG
            try TestSupport.prepare(container.mainContext)
            #endif
            return container
        }
    }
}

#if DEBUG
/// Nur für automatische Tests: eigener Speicherort, auf Wunsch frisch geleert.
enum TestSupport {
    static var isActive: Bool { ProcessInfo.processInfo.arguments.contains("-uitest") }

    static var storeURL: URL? {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-uitest") else { return nil }
        let folder = URL.temporaryDirectory.appending(path: "uitest")
        if args.contains("-reset") { try? FileManager.default.removeItem(at: folder) }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "test.store")
    }

    /// Schaltet Animationen ab und legt auf Wunsch ausgedachte Beispieldaten an.
    static func prepare(_ context: ModelContext) throws {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-uitest") else { return }
        UIView.setAnimationsEnabled(false)
        guard args.contains("-seed"), args.contains("-reset") else { return }
        var b = Backup()
        b.profile = Profile(sex: .m, birthYear: 2000, heightCm: 180, activity: .medium, pace: .calm)
        b.goals = [Goal(from: Day.today.adding(-40), targets: Targets(kcal: 2980, p: 125, f: 65, c: 474))]
        b.weights = (1...40).map { WeightPoint(date: Day.today.adding(-$0), kg: 71 - Double($0) * 0.05 + Double($0 % 3) * 0.2) }
        b.workouts = sampleWorkouts
        try context.restore(b)
        try context.commit()
    }

    /// Acht Wochen Push-Training, alle 4 Tage, zuletzt vor 4 Tagen. Nur für Tests, nie in der fertigen App.
    static var sampleWorkouts: [Workout] {
        (1...14).reversed().map { i in
            let n = Double(14 - i)
            let start = Calendar.current.date(bySettingHour: 18, minute: 5, second: 0, of: Day.today.adding(-4 * i).date())!
            func sets(_ kg: Double, _ reps: [Double]) -> [WorkoutSet] { reps.map { WorkoutSet(done: true, kg: kg, reps: $0) } }
            let up = (n / 3).rounded(.down)
            let extra = n.truncatingRemainder(dividingBy: 3)
            return Workout(id: "test-\(i)", date: Day(start), name: "Push", finished: true, exercises: [
                WorkoutExercise(exerciseId: "bankdrucken", name: "Bankdrücken", kind: .weight, sets: sets(60 + up * 2.5, [8 + extra, 8 + extra, 7 + extra]), repsLow: 6, repsHigh: 10),
                WorkoutExercise(exerciseId: "kurzhantel-schragbankdrucken", name: "Kurzhantel-Schrägbankdrücken", kind: .weight, sets: i == 1 ? sets(34, [9, 8]) + sets(32, [8]) : sets(24 + up * 2, [8 + extra, 8 + extra, 8])),
            ], start: start, end: start.addingTimeInterval(3120 + n * 60))
        }
    }
}
#endif
