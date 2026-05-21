import Foundation
import SwiftData

enum ExerciseCategory: String, Codable, CaseIterable, Identifiable {
    case glutes = "Glutes"
    case hamstrings = "Hamstrings"
    case quads = "Quads"
    case innerThighs = "Inner Thighs"
    case outerThighs = "Outer Thighs"
    case calves = "Calves"
    case back = "Back / Posture"
    case shoulders = "Shoulders"
    case triceps = "Triceps"
    case biceps = "Biceps"
    case chest = "Chest"
    case lowerAbs = "Lower Abs"
    case coreStability = "Core Stability"
    case waist = "Waist Tightening"
    case athleticCore = "Athletic Core"
    case cardio = "Cardio"

    var id: String { rawValue }

    var group: ExerciseGroup {
        switch self {
        case .glutes, .hamstrings, .quads, .innerThighs, .outerThighs, .calves: return .lowerBody
        case .back, .shoulders, .triceps, .biceps, .chest: return .upperBody
        case .lowerAbs, .coreStability, .waist, .athleticCore: return .core
        case .cardio: return .cardio
        }
    }

    var symbol: String {
        switch self {
        case .glutes: return "figure.barre"
        case .hamstrings: return "figure.run"
        case .quads: return "figure.strengthtraining.functional"
        case .innerThighs, .outerThighs: return "figure.flexibility"
        case .calves: return "figure.walk"
        case .back: return "figure.cooldown"
        case .shoulders: return "figure.boxing"
        case .triceps, .biceps: return "dumbbell.fill"
        case .chest: return "heart.fill"
        case .lowerAbs, .coreStability, .waist, .athleticCore: return "figure.core.training"
        case .cardio: return "heart.text.square"
        }
    }
}

enum ExerciseGroup: String, Codable, CaseIterable, Identifiable {
    case lowerBody = "Lower Body"
    case upperBody = "Upper Body"
    case core = "Core"
    case cardio = "Cardio"
    var id: String { rawValue }
}

@Model
final class Exercise {
    @Attribute(.unique) var id: UUID
    var name: String
    var categoryRaw: String
    var formTips: String
    var notes: String
    var isFavorite: Bool
    var isRecommended: Bool
    var defaultSets: Int
    var defaultReps: Int
    var isCustom: Bool
    var createdAt: Date

    var category: ExerciseCategory {
        get { ExerciseCategory(rawValue: categoryRaw) ?? .glutes }
        set { categoryRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        category: ExerciseCategory,
        formTips: String = "",
        notes: String = "",
        isFavorite: Bool = false,
        isRecommended: Bool = false,
        defaultSets: Int = 3,
        defaultReps: Int = 12,
        isCustom: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.categoryRaw = category.rawValue
        self.formTips = formTips
        self.notes = notes
        self.isFavorite = isFavorite
        self.isRecommended = isRecommended
        self.defaultSets = defaultSets
        self.defaultReps = defaultReps
        self.isCustom = isCustom
        self.createdAt = createdAt
    }
}
