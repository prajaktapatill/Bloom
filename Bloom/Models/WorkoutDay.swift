import Foundation
import SwiftData

enum DayKind: String, Codable {
    case lowerBodyA = "Lower Body A"
    case upperBodyA = "Upper Body A"
    case athletic = "Athletic Day"
    case lowerBodyB = "Lower Body B"
    case upperBodyB = "Upper Body B"
    case funMovement = "Fun Movement"   // deprecated — kept for old sessions
    case rest = "Rest Day"
    case mixWorkout = "Mix Workout"

    var isRest: Bool { self == .rest }
    var isFun: Bool { self == .funMovement }
    var isMix: Bool { self == .mixWorkout }
}

@Model
final class WorkoutDay {
    @Attribute(.unique) var id: UUID
    var dayNumber: Int           // 1...7
    var kindRaw: String
    var subtitle: String
    var targets: [String]
    var colorHex: String
    var orderIndex: Int

    // Cardio guidance
    var warmupMachine: String?
    var warmupDuration: String?
    var cooldownMachine: String?
    var cooldownDuration: String?
    var cardioOptions: [String]
    var mobilityWarmup: [String]
    var cooldownStretches: [String]

    @Relationship(deleteRule: .cascade, inverse: \WorkoutDayExercise.day)
    var exerciseLinks: [WorkoutDayExercise] = []

    var kind: DayKind {
        get { DayKind(rawValue: kindRaw) ?? .rest }
        set { kindRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        dayNumber: Int,
        kind: DayKind,
        subtitle: String,
        targets: [String],
        colorHex: String,
        orderIndex: Int,
        warmupMachine: String? = nil,
        warmupDuration: String? = nil,
        cooldownMachine: String? = nil,
        cooldownDuration: String? = nil,
        cardioOptions: [String] = [],
        mobilityWarmup: [String] = [],
        cooldownStretches: [String] = []
    ) {
        self.id = id
        self.dayNumber = dayNumber
        self.kindRaw = kind.rawValue
        self.subtitle = subtitle
        self.targets = targets
        self.colorHex = colorHex
        self.orderIndex = orderIndex
        self.warmupMachine = warmupMachine
        self.warmupDuration = warmupDuration
        self.cooldownMachine = cooldownMachine
        self.cooldownDuration = cooldownDuration
        self.cardioOptions = cardioOptions
        self.mobilityWarmup = mobilityWarmup
        self.cooldownStretches = cooldownStretches
    }
}

@Model
final class WorkoutDayExercise {
    @Attribute(.unique) var id: UUID
    var day: WorkoutDay?
    var exercise: Exercise?
    var orderIndex: Int
    var sectionLabel: String      // e.g. "Glutes", "Hamstrings"
    var isRecommended: Bool

    init(
        id: UUID = UUID(),
        day: WorkoutDay? = nil,
        exercise: Exercise? = nil,
        orderIndex: Int,
        sectionLabel: String,
        isRecommended: Bool = false
    ) {
        self.id = id
        self.day = day
        self.exercise = exercise
        self.orderIndex = orderIndex
        self.sectionLabel = sectionLabel
        self.isRecommended = isRecommended
    }
}
