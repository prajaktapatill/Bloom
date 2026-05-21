import Foundation
import SwiftData

// MARK: - Codable DTOs (snapshot of model state, version-tagged) ------------

struct BloomBackup: Codable {
    let app: String
    let version: Int
    let exportedAt: Date

    let preferences: PrefsDTO?
    let sessions: [SessionDTO]
    let moods: [MoodDTO]
    let customExercises: [CustomExerciseDTO]
}

struct PrefsDTO: Codable {
    let name: String
    let weeklyGoal: Int
    let preferredTheme: String
    let hasOnboarded: Bool
    let remindersEnabled: Bool
    let reminderHour: Int
    let reminderMinute: Int
    let healthKitEnabled: Bool
    let createdAt: Date
}

struct SessionDTO: Codable {
    let id: UUID
    let date: Date
    let dayNumber: Int
    let dayKindRaw: String
    let durationMinutes: Int
    let notes: String
    let moodRaw: Int?
    let energyRaw: Int?
    let sorenessNote: String
    let completedAt: Date?
    let exerciseLogs: [ExerciseLogDTO]
    let cardioLogs: [CardioLogDTO]
}

struct ExerciseLogDTO: Codable {
    let id: UUID
    let exerciseName: String
    let categoryRaw: String
    let sectionLabel: String
    let isCompleted: Bool
    let isSkipped: Bool
    let sets: Int
    let reps: Int
    let weight: Double
    let notes: String
    let orderIndex: Int
}

struct CardioLogDTO: Codable {
    let id: UUID
    let machine: String
    let durationMinutes: Int
    let intensity: String
    let kind: String
    let notes: String
}

struct MoodDTO: Codable {
    let id: UUID
    let date: Date
    let moodRaw: Int
    let energyRaw: Int
    let note: String
}

struct CustomExerciseDTO: Codable {
    let id: UUID
    let name: String
    let categoryRaw: String
    let formTips: String
    let notes: String
    let isFavorite: Bool
    let defaultSets: Int
    let defaultReps: Int
    let createdAt: Date
}

// MARK: - Service ----------------------------------------------------------

enum BloomBackupService {

    static func makeBackup(context: ModelContext) -> BloomBackup {
        let prefs = (try? context.fetch(FetchDescriptor<UserPreferences>()))?.first
        let prefsDTO = prefs.map {
            PrefsDTO(
                name: $0.name, weeklyGoal: $0.weeklyGoal,
                preferredTheme: $0.preferredTheme, hasOnboarded: $0.hasOnboarded,
                remindersEnabled: $0.remindersEnabled,
                reminderHour: $0.reminderHour, reminderMinute: $0.reminderMinute,
                healthKitEnabled: $0.healthKitEnabled, createdAt: $0.createdAt
            )
        }

        let sessions = ((try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []).map { s in
            SessionDTO(
                id: s.id, date: s.date, dayNumber: s.dayNumber,
                dayKindRaw: s.dayKindRaw, durationMinutes: s.durationMinutes,
                notes: s.notes, moodRaw: s.moodRaw, energyRaw: s.energyRaw,
                sorenessNote: s.sorenessNote, completedAt: s.completedAt,
                exerciseLogs: s.exerciseLogs.map { log in
                    ExerciseLogDTO(
                        id: log.id, exerciseName: log.exerciseName,
                        categoryRaw: log.categoryRaw, sectionLabel: log.sectionLabel,
                        isCompleted: log.isCompleted, isSkipped: log.isSkipped,
                        sets: log.sets, reps: log.reps, weight: log.weight,
                        notes: log.notes, orderIndex: log.orderIndex
                    )
                },
                cardioLogs: s.cardioLogs.map { c in
                    CardioLogDTO(
                        id: c.id, machine: c.machine,
                        durationMinutes: c.durationMinutes,
                        intensity: c.intensity, kind: c.kind, notes: c.notes
                    )
                }
            )
        }

        let moods = ((try? context.fetch(FetchDescriptor<MoodEntry>())) ?? []).map { m in
            MoodDTO(id: m.id, date: m.date, moodRaw: m.moodRaw, energyRaw: m.energyRaw, note: m.note)
        }

        let custom = ((try? context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.isCustom }))) ?? []).map { ex in
            CustomExerciseDTO(
                id: ex.id, name: ex.name, categoryRaw: ex.categoryRaw,
                formTips: ex.formTips, notes: ex.notes,
                isFavorite: ex.isFavorite,
                defaultSets: ex.defaultSets, defaultReps: ex.defaultReps,
                createdAt: ex.createdAt
            )
        }

        return BloomBackup(
            app: "P'sGym!", version: 1, exportedAt: .now,
            preferences: prefsDTO, sessions: sessions, moods: moods, customExercises: custom
        )
    }

    static func exportData(context: ModelContext) throws -> Data {
        let backup = makeBackup(context: context)
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(backup)
    }

    static func writeToTempFile(context: ModelContext) throws -> URL {
        let data = try exportData(context: context)
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("PsGym-backup-\(f.string(from: .now)).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    /// Imports a backup. New session/exercise IDs that aren't already in the DB are inserted.
    /// Existing matching IDs are skipped (so import is safe to run multiple times).
    /// - Returns: number of newly imported sessions.
    @discardableResult
    static func importData(_ data: Data, context: ModelContext) throws -> Int {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        let backup = try dec.decode(BloomBackup.self, from: data)

        // Restore prefs if there is one (overwrite name/goal etc.)
        if let p = backup.preferences {
            let existing = (try? context.fetch(FetchDescriptor<UserPreferences>()))?.first
            if let prefs = existing {
                prefs.name = p.name
                prefs.weeklyGoal = p.weeklyGoal
                prefs.preferredTheme = p.preferredTheme
                prefs.hasOnboarded = true
                prefs.remindersEnabled = p.remindersEnabled
                prefs.reminderHour = p.reminderHour
                prefs.reminderMinute = p.reminderMinute
                prefs.healthKitEnabled = p.healthKitEnabled
            } else {
                let prefs = UserPreferences(
                    name: p.name, weeklyGoal: p.weeklyGoal,
                    preferredTheme: p.preferredTheme,
                    hasOnboarded: true,
                    remindersEnabled: p.remindersEnabled,
                    reminderHour: p.reminderHour, reminderMinute: p.reminderMinute,
                    healthKitEnabled: p.healthKitEnabled,
                    createdAt: p.createdAt
                )
                context.insert(prefs)
            }
        }

        // Index existing session IDs to avoid duplicates
        let existingSessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
        let existingSessionIDs = Set(existingSessions.map(\.id))

        var newCount = 0
        for s in backup.sessions where !existingSessionIDs.contains(s.id) {
            guard let dayKind = DayKind(rawValue: s.dayKindRaw) else { continue }
            let session = WorkoutSession(
                id: s.id, date: s.date,
                dayNumber: s.dayNumber, dayKind: dayKind,
                durationMinutes: s.durationMinutes, notes: s.notes,
                mood: s.moodRaw.flatMap(MoodLevel.init(rawValue:)),
                energy: s.energyRaw.flatMap(EnergyLevel.init(rawValue:)),
                sorenessNote: s.sorenessNote, completedAt: s.completedAt
            )
            context.insert(session)

            for log in s.exerciseLogs {
                let category = ExerciseCategory(rawValue: log.categoryRaw) ?? .glutes
                let l = ExerciseLog(
                    id: log.id, session: session,
                    exerciseName: log.exerciseName, category: category,
                    sectionLabel: log.sectionLabel,
                    isCompleted: log.isCompleted, isSkipped: log.isSkipped,
                    sets: log.sets, reps: log.reps, weight: log.weight,
                    notes: log.notes, orderIndex: log.orderIndex
                )
                context.insert(l)
            }
            for c in s.cardioLogs {
                let cardio = CardioLog(
                    id: c.id, session: session, machine: c.machine,
                    durationMinutes: c.durationMinutes, intensity: c.intensity,
                    kind: c.kind, notes: c.notes
                )
                context.insert(cardio)
            }
            newCount += 1
        }

        // Moods
        let existingMoods = (try? context.fetch(FetchDescriptor<MoodEntry>())) ?? []
        let existingMoodIDs = Set(existingMoods.map(\.id))
        for m in backup.moods where !existingMoodIDs.contains(m.id) {
            let mood = MoodLevel(rawValue: m.moodRaw) ?? .ok
            let energy = EnergyLevel(rawValue: m.energyRaw) ?? .medium
            let entry = MoodEntry(id: m.id, date: m.date, mood: mood, energy: energy, note: m.note)
            context.insert(entry)
        }

        // Custom exercises
        let existingExercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let existingNames = Set(existingExercises.map(\.name))
        for ex in backup.customExercises where !existingNames.contains(ex.name) {
            let category = ExerciseCategory(rawValue: ex.categoryRaw) ?? .glutes
            let exercise = Exercise(
                id: ex.id, name: ex.name, category: category,
                formTips: ex.formTips, notes: ex.notes,
                isFavorite: ex.isFavorite,
                defaultSets: ex.defaultSets, defaultReps: ex.defaultReps,
                isCustom: true, createdAt: ex.createdAt
            )
            context.insert(exercise)
        }

        try? context.save()
        return newCount
    }
}
