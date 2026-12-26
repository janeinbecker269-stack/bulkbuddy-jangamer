import Foundation
import SwiftData

/// Erste Version des Datenbankschemas. Spätere Änderungen bekommen eine neue Version
/// und einen Eintrag im Migrationsplan, damit Updates keine Nutzerdaten verlieren.
nonisolated enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [ProfileRecord.self, GoalRecord.self, EntryRecord.self, OwnFoodRecord.self, WeightRecord.self, WorkoutRecord.self, OwnExerciseRecord.self, SavedMealRecord.self, MetaRecord.self]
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
            return try ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: config)
        }
    }
}

#if DEBUG
/// Nur für automatische Tests: eigener Speicherort, auf Wunsch frisch geleert.
enum TestSupport {
    static var storeURL: URL? {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-uitest") else { return nil }
        let folder = URL.temporaryDirectory.appending(path: "uitest")
        if args.contains("-reset") { try? FileManager.default.removeItem(at: folder) }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "test.store")
    }
}
#endif
