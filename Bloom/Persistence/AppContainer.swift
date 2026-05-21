import Foundation
import SwiftData

enum AppContainer {

    static let schema = Schema([
        Exercise.self,
        WorkoutDay.self,
        WorkoutDayExercise.self,
        WorkoutSession.self,
        ExerciseLog.self,
        CardioLog.self,
        MoodEntry.self,
        UserPreferences.self,
    ])

    static func makeContainer(inMemory: Bool = false) -> ModelContainer {
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            let context = ModelContext(container)
            SeedData.ensureSeeded(context: context)
            // Snapshot ALL data to Documents on every launch — survives any rebuild
            // as long as the bundle ID stays the same.
            AutoBackup.saveSnapshot(context: context)
            return container
        } catch {
            // Last-resort recovery: if SwiftData fails to open the store, try to
            // start clean and let the user restore from auto-backup in Settings.
            print("⚠️ ModelContainer init failed: \(error)")
            do {
                let freshConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                let mem = try ModelContainer(for: schema, configurations: [freshConfig])
                let ctx = ModelContext(mem)
                SeedData.ensureSeeded(context: ctx)
                return mem
            } catch {
                fatalError("Failed to create ModelContainer (recovery also failed): \(error)")
            }
        }
    }
}
