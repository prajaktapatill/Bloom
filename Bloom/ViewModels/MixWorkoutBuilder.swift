import Foundation
import SwiftData

/// Builds a sensibly-ordered full-body session from your favourite/recommended exercises.
/// Lower and Upper exercises alternate so it stays fun + cardio-friendly.
enum MixWorkoutBuilder {

    struct Preset {
        var lowerCount: Int = 3
        var upperCount: Int = 3
        var includeCore: Bool = true
        var coreCount: Int = 2
        var includeWarmup: Bool = true
        var includeCooldown: Bool = true
    }

    struct PlannedItem {
        let name: String
        let section: String
        let sets: Int
        let reps: Int
        /// Pull the matching Exercise from the library so we can copy category, form tips, etc.
        let category: ExerciseCategory
    }

    /// Curated lower-body picks in **workout flow order** —
    /// big compound → unilateral → accessory → isolation.
    static let lowerOrder: [String] = [
        "Hip thrust machine",
        "Goblet squats",
        "Bulgarian split squats",
        "Reverse lunges",
        "Cable kickbacks",
        "Seated leg curl",
        "Step-ups",
    ]

    /// Curated upper-body picks in flow order —
    /// big pull → shoulder → row → push/arms → rear-delt/posture.
    static let upperOrder: [String] = [
        "Lat pulldown",
        "Dumbbell lateral raises",
        "Seated cable row",
        "Hammer curls",
        "Rope pushdowns",
        "Face pulls",
        "Assisted pull-ups",
    ]

    /// Curated core picks — stability first, then a fun variation.
    static let coreOrder: [String] = [
        "Dead bugs",
        "Pallof press",
        "Bird dogs",
        "Cable crunches",
        "Hollow hold",
    ]

    /// Default cardio bookends for a full-body session.
    static let warmup = ("Rowing machine · 10 min", "Warm-up")
    static let cooldown = ("Treadmill · 10 min flat walk", "Cool-down")

    /// Look up an Exercise by name to get its category (for charts) and recommended tips.
    private static func category(for name: String, context: ModelContext) -> ExerciseCategory {
        let desc = FetchDescriptor<Exercise>(predicate: #Predicate { $0.name == name })
        return (try? context.fetch(desc).first)?.category ?? .cardio
    }

    static func build(preset: Preset, context: ModelContext) -> [PlannedItem] {
        var items: [PlannedItem] = []

        // Warmup
        if preset.includeWarmup {
            items.append(PlannedItem(
                name: warmup.0, section: warmup.1,
                sets: 1, reps: 0, category: .cardio
            ))
        }

        // Interleave lower + upper for a fun, varied flow
        let lowerN = max(0, min(preset.lowerCount, lowerOrder.count))
        let upperN = max(0, min(preset.upperCount, upperOrder.count))
        let rounds = max(lowerN, upperN)

        for i in 0..<rounds {
            if i < lowerN {
                let name = lowerOrder[i]
                items.append(PlannedItem(
                    name: name, section: "Lower Body",
                    sets: 3, reps: 12,
                    category: category(for: name, context: context)
                ))
            }
            if i < upperN {
                let name = upperOrder[i]
                items.append(PlannedItem(
                    name: name, section: "Upper Body",
                    sets: 3, reps: 12,
                    category: category(for: name, context: context)
                ))
            }
        }

        // Core
        if preset.includeCore {
            let coreN = max(0, min(preset.coreCount, coreOrder.count))
            for i in 0..<coreN {
                let name = coreOrder[i]
                items.append(PlannedItem(
                    name: name, section: "Core",
                    sets: 3, reps: 15,
                    category: category(for: name, context: context)
                ))
            }
        }

        // Cooldown
        if preset.includeCooldown {
            items.append(PlannedItem(
                name: cooldown.0, section: cooldown.1,
                sets: 1, reps: 0, category: .cardio
            ))
        }

        return items
    }
}
