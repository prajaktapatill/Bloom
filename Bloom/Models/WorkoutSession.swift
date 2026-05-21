import Foundation
import SwiftData

enum MoodLevel: Int, Codable, CaseIterable, Identifiable {
    case low = 1, meh = 2, ok = 3, good = 4, amazing = 5
    var id: Int { rawValue }

    var emoji: String {
        switch self {
        case .low: return "😔"
        case .meh: return "😐"
        case .ok: return "🙂"
        case .good: return "😊"
        case .amazing: return "✨"
        }
    }

    var label: String {
        switch self {
        case .low: return "Low"
        case .meh: return "Meh"
        case .ok: return "Okay"
        case .good: return "Good"
        case .amazing: return "Amazing"
        }
    }
}

enum EnergyLevel: Int, Codable, CaseIterable, Identifiable {
    case veryLow = 1, low = 2, medium = 3, high = 4, veryHigh = 5
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .veryLow: return "Very Low"
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .veryHigh: return "Very High"
        }
    }
}

@Model
final class WorkoutSession {
    @Attribute(.unique) var id: UUID
    var date: Date
    var dayNumber: Int
    var dayKindRaw: String
    var durationMinutes: Int
    var notes: String
    var moodRaw: Int?
    var energyRaw: Int?
    var sorenessNote: String
    var completedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseLog.session)
    var exerciseLogs: [ExerciseLog] = []

    @Relationship(deleteRule: .cascade, inverse: \CardioLog.session)
    var cardioLogs: [CardioLog] = []

    var dayKind: DayKind {
        DayKind(rawValue: dayKindRaw) ?? .rest
    }

    var mood: MoodLevel? {
        get { moodRaw.flatMap(MoodLevel.init(rawValue:)) }
        set { moodRaw = newValue?.rawValue }
    }

    var energy: EnergyLevel? {
        get { energyRaw.flatMap(EnergyLevel.init(rawValue:)) }
        set { energyRaw = newValue?.rawValue }
    }

    var dayStartKey: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    init(
        id: UUID = UUID(),
        date: Date = .now,
        dayNumber: Int,
        dayKind: DayKind,
        durationMinutes: Int = 0,
        notes: String = "",
        mood: MoodLevel? = nil,
        energy: EnergyLevel? = nil,
        sorenessNote: String = "",
        completedAt: Date? = nil
    ) {
        self.id = id
        self.date = date
        self.dayNumber = dayNumber
        self.dayKindRaw = dayKind.rawValue
        self.durationMinutes = durationMinutes
        self.notes = notes
        self.moodRaw = mood?.rawValue
        self.energyRaw = energy?.rawValue
        self.sorenessNote = sorenessNote
        self.completedAt = completedAt
    }
}

extension WorkoutSession {
    /// Minimum percent of exercises that must be checked off for a day
    /// to count toward streaks, weekly goal, and the monthly calendar.
    static let qualifyingThreshold: Double = 0.5

    var completionPercent: Double {
        let total = exerciseLogs.count
        guard total > 0 else { return 0 }
        let done = exerciseLogs.filter(\.isCompleted).count
        return Double(done) / Double(total)
    }

    /// True if this session counts as a "gym day".
    /// Either the user explicitly tapped Finish, or they completed ≥ 50% of exercises.
    var qualifiesAsActive: Bool {
        completedAt != nil || completionPercent >= Self.qualifyingThreshold
    }
}

@Model
final class ExerciseLog {
    @Attribute(.unique) var id: UUID
    var session: WorkoutSession?
    var exerciseName: String
    var categoryRaw: String
    var sectionLabel: String
    var isCompleted: Bool
    var isSkipped: Bool
    var sets: Int
    var reps: Int
    var weight: Double         // kg
    var notes: String
    var orderIndex: Int

    var category: ExerciseCategory {
        ExerciseCategory(rawValue: categoryRaw) ?? .glutes
    }

    init(
        id: UUID = UUID(),
        session: WorkoutSession? = nil,
        exerciseName: String,
        category: ExerciseCategory,
        sectionLabel: String,
        isCompleted: Bool = false,
        isSkipped: Bool = false,
        sets: Int = 3,
        reps: Int = 12,
        weight: Double = 0,
        notes: String = "",
        orderIndex: Int = 0
    ) {
        self.id = id
        self.session = session
        self.exerciseName = exerciseName
        self.categoryRaw = category.rawValue
        self.sectionLabel = sectionLabel
        self.isCompleted = isCompleted
        self.isSkipped = isSkipped
        self.sets = sets
        self.reps = reps
        self.weight = weight
        self.notes = notes
        self.orderIndex = orderIndex
    }
}

@Model
final class CardioLog {
    @Attribute(.unique) var id: UUID
    var session: WorkoutSession?
    var machine: String
    var durationMinutes: Int
    var intensity: String      // light, moderate, intervals
    var kind: String           // warm-up, cooldown, main
    var notes: String

    init(
        id: UUID = UUID(),
        session: WorkoutSession? = nil,
        machine: String,
        durationMinutes: Int = 0,
        intensity: String = "moderate",
        kind: String = "main",
        notes: String = ""
    ) {
        self.id = id
        self.session = session
        self.machine = machine
        self.durationMinutes = durationMinutes
        self.intensity = intensity
        self.kind = kind
        self.notes = notes
    }
}
