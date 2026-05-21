import Foundation
import SwiftData
import SwiftUI

enum SeedData {

    /// Idempotent. Runs on every launch.
    /// • Fresh install: creates UserPreferences, all exercises, all WorkoutDays + links.
    /// • Existing install: adds any missing exercises and any missing day → exercise links.
    /// Never touches the user's gym logs, settings, or sessions.
    static func ensureSeeded(context: ModelContext) {
        // Make sure UserPreferences exists
        let prefsDescriptor = FetchDescriptor<UserPreferences>()
        let existingPrefs = (try? context.fetch(prefsDescriptor)) ?? []
        if existingPrefs.isEmpty {
            context.insert(UserPreferences())
        }

        syncExercises(context: context)
        syncWorkoutDays(context: context)

        try? context.save()
    }

    // MARK: - Exercise library ----------------------------------------------

    /// Recommended set — these are auto-checked when starting a session.
    private static let recommendedSet: Set<String> = [
        // Glutes
        "Hip thrust machine", "Cable kickbacks", "Bulgarian split squats", "Abductor machine",
        // Hamstrings
        "Seated leg curl", "Dumbbell RDL", "Lying leg curl",
        // Quads
        "Goblet squats", "Reverse lunges", "Step-ups",
        // Inner / outer
        "Adductor machine", "Sumo squats", "Curtsy lunges",
        // Calves
        "Standing calf raises", "Seated calf raises",
        // Shoulders
        "Dumbbell lateral raises", "Rear delt fly",
        // Back
        "Assisted pull-ups", "Lat pulldown", "Face pulls", "Seated cable row",
        // Triceps
        "Rope pushdowns", "Dumbbell tricep kickbacks", "Single-arm cable pushdown",
        // Biceps
        "Hammer curls",
        // Core (floor)
        "Toe taps", "Reverse crunches", "Dead bugs", "Bird dogs",
        // Core (cable / machine)
        "Pallof press", "Cable crunches", "Cable woodchopper",
    ]

    private static let exerciseLibrary: [(String, ExerciseCategory, String)] = [
        // GLUTES
        ("Hip thrust machine",        .glutes, "Drive through heels. Squeeze at top for 1-2 seconds."),
        ("Smith machine hip thrust",  .glutes, "Bench at shoulder height. Slow controlled tempo."),
        ("Cable kickbacks",           .glutes, "Lean slightly forward. Focus on glute squeeze, not range."),
        ("Glute drive machine",       .glutes, "Posterior pelvic tilt at the top. Avoid arching lower back."),
        ("Abductor machine",          .glutes, "Lean slightly forward to bias side glutes."),
        ("Adductor machine",          .glutes, "Slow eccentric. Don't slam back."),
        ("Bulgarian split squats",    .glutes, "Front foot far enough that knee tracks over mid-foot."),
        ("Step-ups",                  .glutes, "Drive through the heel of the elevated foot."),
        ("Frog pumps",                .glutes, "Heels together, knees out wide. Squeeze glutes hard."),
        ("Single-leg glute bridge",   .glutes, "Keep hips square. Don't tilt to one side."),
        ("Sumo dumbbell squats",      .glutes, "Wide stance, toes out. Push knees out."),
        ("Dumbbell glute bridge",     .glutes, "Rib down, ab brace, squeeze top."),
        ("Reverse lunges",            .glutes, "Step back into a long stride. Front knee 90°."),

        // HAMSTRINGS
        ("Dumbbell RDL",              .hamstrings, "Soft knee bend. Hinge at hips, dumbbells close to shins."),
        ("Seated leg curl",           .hamstrings, "Full range. Controlled tempo."),
        ("Lying leg curl",            .hamstrings, "Don't let hips lift off the pad."),
        ("Cable pull-throughs",       .hamstrings, "Hip hinge, not a squat. Long arms."),
        ("Romanian deadlift (RDL)",   .hamstrings, "Bar/dumbbells stay close. Feel the stretch in hamstrings."),

        // QUADS
        ("Goblet squats",             .quads, "Chest tall, elbows under the bell. Heels grounded."),
        ("Smith machine squats",      .quads, "Feet slightly forward for quad bias."),
        ("Walking lunges",            .quads, "Long stride. Step through, not down."),
        ("Curtsy lunges",             .quads, "Cross behind. Front foot stays planted."),
        ("Leg press",                 .quads, "Feet high & wide for glutes; low & narrow for quads."),
        ("Side lunges",               .quads, "Sit back into the bent leg. Other leg stays straight."),

        // INNER THIGHS
        ("Sumo squats",               .innerThighs, "Wide stance, toes flared 45°. Drop straight down."),
        ("Cable adduction",           .innerThighs, "Slow tempo. Don't swing."),

        // OUTER THIGHS
        ("Cable lateral leg raises",  .outerThighs, "Slight forward lean. Lead with the heel."),
        ("Side walks with band",      .outerThighs, "Band above knees. Stay low, small steps."),

        // CALVES
        ("Standing calf raises",      .calves, "Full stretch at the bottom. Pause at the top."),
        ("Seated calf raises",        .calves, "Targets soleus. Slow controlled reps."),
        ("Jump rope",                 .calves, "Light bounces on balls of feet."),
        ("Pogo jumps",                .calves, "Stiff legs. All ankle, minimal knee bend."),

        // SHOULDERS
        ("Dumbbell lateral raises",   .shoulders, "Lead with elbows. Slight forward lean."),
        ("Cable lateral raises",      .shoulders, "Constant tension. Smooth tempo."),
        ("Machine shoulder press",    .shoulders, "Don't shrug. Keep ribs down."),
        ("Rear delt fly",             .shoulders, "Light weight. Squeeze shoulder blades together."),
        ("Rear delt machine",         .shoulders, "Slow eccentric. Pause at the back."),
        ("Arnold press (light)",      .shoulders, "Rotate as you press. Light weight, smooth motion."),

        // BACK
        ("Lat pulldown",              .back, "Pull to upper chest. Lead with elbows."),
        ("Wide-grip lat pulldown",    .back, "Wider grip biases upper lats. Drive elbows down."),
        ("Assisted pull-ups",         .back, "Initiate with the lats, not biceps."),
        ("Seated cable row",          .back, "Sit tall. Pull to lower ribs. Elbows close."),
        ("Chest-supported row",       .back, "Body braced. Pure row motion."),
        ("T-bar row",                 .back, "Neutral grip. Pull to lower chest. Squeeze shoulder blades."),
        ("Face pulls",                .back, "Pull to forehead. External rotation at the end."),
        ("Reverse pec deck",          .back, "Light weight. Feel the rear delts."),
        ("Straight-arm pulldown",     .back, "Focus on lats. Slight bend in elbows."),
        ("Single-arm dumbbell row",   .back, "Pull to hip. Don't rotate the torso."),
        ("Cable face pulls",          .back, "Rope at face height. Pull apart at the finish."),
        ("Inverted row (smith)",      .back, "Heels down, body straight. Pull chest to bar."),
        ("Bent-over dumbbell row",    .back, "Flat back, hinge forward. Both arms pull together."),

        // TRICEPS
        ("Rope pushdowns",            .triceps, "Elbows pinned to sides. Spread the rope at the bottom."),
        ("Dumbbell tricep kickbacks", .triceps, "Upper arm parallel to the floor. Hinge at the elbow."),
        ("Overhead tricep extension", .triceps, "Both hands on one dumbbell. Elbows in."),
        ("Single-arm cable pushdown", .triceps, "Slight lean. Full extension."),
        ("Bench dips",                .triceps, "Elbows back, not flared. Lower under control."),
        ("Dumbbell skull crushers",   .triceps, "Lower toward forehead. Elbows stable."),
        ("Close-grip dumbbell press", .triceps, "Dumbbells touching. Elbows tucked."),
        ("Cable overhead extension",  .triceps, "Rope behind head. Long full stretch."),
        ("Diamond push-ups",          .triceps, "Hands together. Elbows in. Modify on knees if needed."),
        ("Tricep dip machine",        .triceps, "Lean slightly forward. Controlled down, drive up."),
        ("Reverse-grip pushdown",     .triceps, "Underhand grip. Elbows pinned. Squeeze at the bottom."),

        // BICEPS
        ("Hammer curls",              .biceps, "Neutral grip. Don't swing."),
        ("Cable curls",               .biceps, "Constant tension. Squeeze at the top."),
        ("Incline dumbbell curls",    .biceps, "Bench at 60°. Full stretch at the bottom."),
        ("Alternating dumbbell curls",.biceps, "Pause briefly. No body english."),

        // CHEST (optional)
        ("Incline push-ups",          .chest, "Hands on bench. Body straight. Slow down."),
        ("Chest press machine (light)", .chest, "Light weight. Just for balance."),
        ("Pec deck / chest fly (light)", .chest, "Light weight. Big stretch, gentle squeeze."),

        // CORE — LOWER ABS (more options for lower-belly focus)
        ("Toe taps",                  .lowerAbs, "Lower back stays pressed into the floor."),
        ("Reverse crunches",          .lowerAbs, "Lift hips, not legs. Slow control."),
        ("Leg raises",                .lowerAbs, "Posterior pelvic tilt. Don't arch."),
        ("Hanging knee raises",       .lowerAbs, "Drive knees up. Don't swing."),
        ("Flutter kicks",             .lowerAbs, "Small fast pulses. Lower back glued down."),
        ("Scissor kicks",             .lowerAbs, "Cross legs over each other. Low and slow."),
        ("Heel taps",                 .lowerAbs, "Lift shoulders. Tap heels alternately."),
        ("V-ups",                     .lowerAbs, "Reach for toes. Slow down on the way back."),
        ("Bent-knee leg raises",      .lowerAbs, "Easier variation. Keep knees bent at 90°."),
        ("Stability ball knee tucks", .lowerAbs, "Plank position, ball under shins. Pull knees in."),
        ("Bicycle (slow)",            .lowerAbs, "Pause at each side. Elbow to opposite knee."),
        ("Lying windshield wipers",   .lowerAbs, "Side-to-side knees. Shoulders stay flat."),

        // CORE — STABILITY
        ("Dead bugs",                 .coreStability, "Opposite arm + leg. Ribs down throughout."),
        ("Bird dogs",                 .coreStability, "Reach long. Don't tilt hips."),
        ("Plank",                     .coreStability, "Glutes squeezed. Don't sag."),
        ("Side plank",                .coreStability, "Stack feet. Hips lifted high."),
        ("Pallof press",              .coreStability, "Resist rotation. Cable doesn't move you."),
        ("Hollow hold",               .coreStability, "Lower back pressed down. Long, controlled."),

        // CORE via MACHINES / CABLES (these go into machine sections of the day)
        ("Cable crunches",            .coreStability, "Kneel facing cable. Round upper back. Crunch to thighs."),
        ("Cable woodchopper",         .athleticCore, "High to low diagonal. Pivot the back foot."),
        ("Cable reverse woodchopper", .athleticCore, "Low to high. Drive through the core."),
        ("Rope crunches",             .coreStability, "Rope at face height. Crunch down, don't pull."),
        ("Ab wheel rollout",          .coreStability, "Brace hard. Short range first. Stop before sagging."),
        ("Hanging leg raises",        .coreStability, "Knees high. Don't swing. Squeeze at the top."),

        // CORE — WAIST + ATHLETIC
        ("Plank shoulder taps",       .waist, "Hips don't shift. Slow taps."),
        ("Bicycle crunches",          .athleticCore, "Slow + intentional. Elbow to knee."),
        ("Russian twists",            .athleticCore, "Pause at each side. Skip if SI pain."),
        ("Mountain climbers",         .athleticCore, "Knee under chest. Stay light on feet."),
        ("Cross-body knee drives",    .athleticCore, "Engage obliques on each rep."),
        ("Side bends with dumbbell",  .waist, "Light weight. Slow. Avoid if SI flares."),

        // CARDIO
        ("Treadmill",                 .cardio, "Walk on incline 8-12% at 3-4 mph for fat loss."),
        ("Elliptical",                .cardio, "Push and pull. Even resistance. Tall posture."),
        ("Stairmaster",               .cardio, "Don't lean on the handles. Step crisp."),
        ("Rowing machine",            .cardio, "Legs → core → arms. Reverse on return."),
        ("Cycling",                   .cardio, "Light recovery pace. Spin, don't grind."),
        ("Jump rope",                 .cardio, "Light wrist flicks. Stay on balls of feet."),
        ("Battle ropes",              .cardio, "Stay in athletic stance. Big arm waves."),
    ]

    /// Add any exercise that's in the library but not yet in the DB.
    private static func syncExercises(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let existingNames = Set(existing.map(\.name))

        for (name, category, tip) in exerciseLibrary where !existingNames.contains(name) {
            let ex = Exercise(
                name: name, category: category, formTips: tip,
                isRecommended: recommendedSet.contains(name),
                defaultSets: category == .cardio ? 1 : 3,
                defaultReps: category == .cardio ? 0 : 12
            )
            context.insert(ex)
        }

        // Make sure `isRecommended` is accurate even on previously-seeded exercises.
        for ex in existing where recommendedSet.contains(ex.name) && !ex.isRecommended {
            ex.isRecommended = true
        }
    }

    // MARK: - Workout days ---------------------------------------------------

    private struct DaySpec {
        let dayNumber: Int
        let kind: DayKind
        let subtitle: String
        let targets: [String]
        let orderIndex: Int
        let warmupMachine: String?
        let warmupDuration: String?
        let cooldownMachine: String?
        let cooldownDuration: String?
        let cardioOptions: [String]
        let mobilityWarmup: [String]
        let cooldownStretches: [String]
        /// Section name → (all exercise names, recommended exercise names)
        let sections: [(name: String, all: [String], recommended: [String])]
    }

    private static var daySpecs: [DaySpec] {
        [
            DaySpec(
                dayNumber: 1, kind: .lowerBodyA,
                subtitle: "Glutes + Hamstrings",
                targets: ["Glutes", "Hamstrings", "Lower Abs", "Core Stability"],
                orderIndex: 0,
                warmupMachine: "Elliptical", warmupDuration: "10 min",
                cooldownMachine: "Cycling", cooldownDuration: "10 min easy spin",
                cardioOptions: [
                    "Warm-up: Elliptical · 10 min",
                    "Warm-up alt: Treadmill incline walk · 10 min",
                    "Warm-up alt: Stationary bike · 10 min",
                    "Cool-down: Cycling · 10 min easy",
                    "Cool-down alt: Treadmill flat walk · 10 min",
                ],
                mobilityWarmup: ["Hip mobility", "Glute activation", "Leg swings"],
                cooldownStretches: ["Hamstrings", "Glutes", "Hip flexors"],
                sections: [
                    ("Glutes",
                     ["Hip thrust machine","Cable kickbacks","Bulgarian split squats","Abductor machine","Glute drive machine","Smith machine hip thrust"],
                     ["Hip thrust machine","Cable kickbacks","Bulgarian split squats","Abductor machine"]),
                    ("Hamstrings",
                     ["Seated leg curl","Dumbbell RDL","Lying leg curl"],
                     ["Seated leg curl","Dumbbell RDL","Lying leg curl"]),
                    ("Core (Floor)",
                     ["Toe taps","Reverse crunches","Heel taps","Dead bugs","Bird dogs"],
                     ["Toe taps","Reverse crunches","Dead bugs","Bird dogs"]),
                    ("Core (Cable & Machine)",
                     ["Pallof press","Cable crunches","Hanging knee raises"],
                     ["Pallof press","Cable crunches"]),
                ]
            ),

            DaySpec(
                dayNumber: 2, kind: .upperBodyA,
                subtitle: "Back + Shoulders + Arms",
                targets: ["Posture", "Back", "Shoulders", "Lean Arms"],
                orderIndex: 1,
                warmupMachine: "Rowing machine", warmupDuration: "10 min",
                cooldownMachine: "Treadmill", cooldownDuration: "10 min flat walk",
                cardioOptions: [
                    "Warm-up: Rowing machine · 10 min",
                    "Warm-up alt: Stairmaster · 10 min light",
                    "Warm-up alt: Treadmill incline walk · 10 min",
                    "Cool-down: Treadmill flat walk · 10 min",
                    "Cool-down alt: Stationary bike · 10 min easy",
                ],
                mobilityWarmup: ["Arm circles", "Band pull-aparts", "Shoulder mobility"],
                cooldownStretches: ["Chest", "Upper back", "Shoulders"],
                sections: [
                    ("Back / Posture",
                     ["Assisted pull-ups","Lat pulldown","Face pulls","Seated cable row","Chest-supported row","Reverse pec deck"],
                     ["Assisted pull-ups","Lat pulldown","Face pulls","Seated cable row"]),
                    ("Shoulders",
                     ["Dumbbell lateral raises","Rear delt fly","Cable lateral raises","Machine shoulder press"],
                     ["Dumbbell lateral raises","Rear delt fly"]),
                    ("Biceps",
                     ["Hammer curls","Cable curls","Incline dumbbell curls"],
                     ["Hammer curls"]),
                    ("Triceps",
                     ["Rope pushdowns","Dumbbell tricep kickbacks","Single-arm cable pushdown"],
                     ["Rope pushdowns","Dumbbell tricep kickbacks"]),
                    ("Core (Floor)",
                     ["Dead bugs","Bird dogs","Plank"],
                     ["Dead bugs","Bird dogs"]),
                    ("Core (Cable & Machine)",
                     ["Pallof press","Cable woodchopper"],
                     ["Pallof press"]),
                ]
            ),

            DaySpec(
                dayNumber: 3, kind: .athletic,
                subtitle: "Stamina + Fat Loss + Core",
                targets: ["Stamina", "Fat Loss", "Conditioning", "Athletic Core"],
                orderIndex: 2,
                warmupMachine: "Rowing machine", warmupDuration: "10 min",
                cooldownMachine: "Treadmill", cooldownDuration: "10 min easy walk",
                cardioOptions: [
                    "Warm-up: Rowing machine · 10 min",
                    "Warm-up alt: Jump rope · 10 min (2 min on / 30 sec rest)",
                    "Warm-up alt: Stairmaster · 10 min light",
                    "Cool-down: Treadmill walk · 10 min",
                    "Cool-down alt: Stationary bike · 10 min easy",
                ],
                mobilityWarmup: ["Dynamic stretches", "Light rowing"],
                cooldownStretches: ["Hamstrings", "Hip flexors", "Upper back"],
                sections: [
                    ("Athletic Circuit",
                     ["Stairmaster","Rowing machine","Treadmill","Jump rope","Battle ropes"],
                     ["Stairmaster","Rowing machine","Treadmill","Battle ropes"]),
                    ("Core (Floor)",
                     ["Dead bugs","Bicycle crunches","Mountain climbers","Flutter kicks","Plank"],
                     ["Dead bugs","Mountain climbers"]),
                    ("Core (Cable & Machine)",
                     ["Cable woodchopper","Cable reverse woodchopper","Pallof press"],
                     ["Cable woodchopper","Pallof press"]),
                ]
            ),

            DaySpec(
                dayNumber: 4, kind: .lowerBodyB,
                subtitle: "Leg Sculpting + Glutes",
                targets: ["Glutes", "Thighs", "Inner/Outer Thighs", "Calves"],
                orderIndex: 3,
                warmupMachine: "Elliptical", warmupDuration: "10 min",
                cooldownMachine: "Cycling", cooldownDuration: "10 min easy spin",
                cardioOptions: [
                    "Warm-up: Elliptical · 10 min",
                    "Warm-up alt: Stationary bike · 10 min",
                    "Warm-up alt: Treadmill incline walk · 10 min",
                    "Cool-down: Cycling · 10 min easy",
                    "Cool-down alt: Slow treadmill walk · 10 min",
                ],
                mobilityWarmup: ["Hip mobility", "Glute activation", "Leg swings"],
                cooldownStretches: ["Hamstrings", "Glutes", "Hip flexors"],
                sections: [
                    ("Quads / Thighs",
                     ["Goblet squats","Reverse lunges","Step-ups","Leg press","Walking lunges","Curtsy lunges","Side lunges"],
                     ["Goblet squats","Reverse lunges","Step-ups"]),
                    ("Inner Thighs",
                     ["Adductor machine","Sumo squats","Cable adduction"],
                     ["Adductor machine","Sumo squats"]),
                    ("Outer Thighs / Side Glutes",
                     ["Abductor machine","Curtsy lunges","Cable lateral leg raises","Side walks with band"],
                     ["Abductor machine","Curtsy lunges"]),
                    ("Calves",
                     ["Standing calf raises","Seated calf raises","Jump rope","Pogo jumps"],
                     ["Standing calf raises","Seated calf raises"]),
                    ("Core (Floor)",
                     ["Toe taps","Reverse crunches","V-ups","Scissor kicks","Dead bugs"],
                     ["Toe taps","Reverse crunches","Dead bugs"]),
                    ("Core (Cable & Machine)",
                     ["Cable crunches","Pallof press","Hanging leg raises"],
                     ["Cable crunches"]),
                ]
            ),

            DaySpec(
                dayNumber: 5, kind: .upperBodyB,
                subtitle: "Posture + Definition",
                targets: ["Upper Back", "Shoulders", "Arms", "Posture", "Core"],
                orderIndex: 4,
                warmupMachine: "Rowing machine", warmupDuration: "10 min",
                cooldownMachine: "Treadmill", cooldownDuration: "10 min flat walk",
                cardioOptions: [
                    "Warm-up: Rowing machine · 10 min",
                    "Warm-up alt: Stairmaster · 10 min light",
                    "Warm-up alt: Treadmill incline walk · 10 min",
                    "Cool-down: Treadmill flat walk · 10 min",
                    "Cool-down alt: Stationary bike · 10 min easy",
                ],
                mobilityWarmup: ["Arm circles", "Band pull-aparts", "Shoulder mobility"],
                cooldownStretches: ["Chest", "Upper back", "Shoulders"],
                sections: [
                    ("Back / Posture",
                     ["Lat pulldown","Wide-grip lat pulldown","Cable face pulls","Chest-supported row","T-bar row",
                      "Straight-arm pulldown","Single-arm dumbbell row","Bent-over dumbbell row","Reverse pec deck","Inverted row (smith)"],
                     ["Lat pulldown","Cable face pulls","T-bar row","Chest-supported row","Straight-arm pulldown"]),
                    ("Shoulders",
                     ["Dumbbell lateral raises","Cable lateral raises","Rear delt fly","Rear delt machine","Arnold press (light)"],
                     ["Dumbbell lateral raises","Rear delt fly"]),
                    ("Triceps",
                     ["Rope pushdowns","Single-arm cable pushdown","Overhead tricep extension","Cable overhead extension",
                      "Reverse-grip pushdown","Dumbbell tricep kickbacks","Diamond push-ups","Bench dips","Dumbbell skull crushers","Tricep dip machine"],
                     ["Rope pushdowns","Single-arm cable pushdown","Cable overhead extension","Tricep dip machine"]),
                    ("Biceps",
                     ["Hammer curls","Cable curls","Incline dumbbell curls"],
                     ["Hammer curls","Cable curls"]),
                    ("Light Chest (Optional)",
                     ["Incline push-ups","Chest press machine (light)","Pec deck / chest fly (light)"],
                     ["Incline push-ups"]),
                    ("Core (Floor)",
                     ["Dead bugs","Bird dogs","Plank","Side plank","Hollow hold","Bicycle (slow)"],
                     ["Dead bugs","Bird dogs"]),
                    ("Core (Cable & Machine)",
                     ["Pallof press","Cable woodchopper","Cable crunches"],
                     ["Pallof press","Cable woodchopper"]),
                ]
            ),

            DaySpec(
                dayNumber: 7, kind: .rest,
                subtitle: "Recovery = Results",
                targets: ["Recovery", "Rest"],
                orderIndex: 6,
                warmupMachine: nil, warmupDuration: nil,
                cooldownMachine: nil, cooldownDuration: nil,
                cardioOptions: ["Optional slow walk"],
                mobilityWarmup: [],
                cooldownStretches: [],
                sections: []
            ),
        ]
    }

    private static func syncWorkoutDays(context: ModelContext) {
        var existingDays = (try? context.fetch(FetchDescriptor<WorkoutDay>())) ?? []

        // Remove Day 6 (Fun Movement) — it was retired in favor of the anytime Mix Workout.
        // We delete only the *template* — past sessions with dayKind=.funMovement are untouched.
        let validNumbers = Set(daySpecs.map(\.dayNumber))
        for day in existingDays where !validNumbers.contains(day.dayNumber) {
            context.delete(day)
        }
        existingDays = existingDays.filter { validNumbers.contains($0.dayNumber) }

        let byNumber: [Int: WorkoutDay] = Dictionary(uniqueKeysWithValues: existingDays.map { ($0.dayNumber, $0) })

        for spec in daySpecs {
            let day: WorkoutDay
            if let existing = byNumber[spec.dayNumber] {
                day = existing
                // Refresh cardio metadata so older installs pick up the new cool-down etc.
                day.warmupMachine = spec.warmupMachine
                day.warmupDuration = spec.warmupDuration
                day.cooldownMachine = spec.cooldownMachine
                day.cooldownDuration = spec.cooldownDuration
                day.cardioOptions = spec.cardioOptions
                day.mobilityWarmup = spec.mobilityWarmup
                day.cooldownStretches = spec.cooldownStretches
                day.subtitle = spec.subtitle
                day.targets = spec.targets
                day.orderIndex = spec.orderIndex
            } else {
                day = WorkoutDay(
                    dayNumber: spec.dayNumber, kind: spec.kind,
                    subtitle: spec.subtitle, targets: spec.targets,
                    colorHex: Theme.dayColors[max(0, spec.dayNumber - 1) % Theme.dayColors.count].hexString,
                    orderIndex: spec.orderIndex,
                    warmupMachine: spec.warmupMachine, warmupDuration: spec.warmupDuration,
                    cooldownMachine: spec.cooldownMachine, cooldownDuration: spec.cooldownDuration,
                    cardioOptions: spec.cardioOptions,
                    mobilityWarmup: spec.mobilityWarmup,
                    cooldownStretches: spec.cooldownStretches
                )
                context.insert(day)
            }

            // Existing links keyed by exercise name + section.
            let existingKeys: Set<String> = Set(day.exerciseLinks.compactMap { link in
                guard let ex = link.exercise else { return nil }
                return "\(link.sectionLabel)::\(ex.name)"
            })

            var nextIdx = (day.exerciseLinks.map(\.orderIndex).max() ?? -1) + 1
            for section in spec.sections {
                for name in section.all {
                    let key = "\(section.name)::\(name)"
                    if existingKeys.contains(key) { continue }
                    guard let ex = exerciseByName(name, context: context) else { continue }
                    let link = WorkoutDayExercise(
                        day: day, exercise: ex,
                        orderIndex: nextIdx,
                        sectionLabel: section.name,
                        isRecommended: section.recommended.contains(name)
                    )
                    context.insert(link)
                    nextIdx += 1
                }
            }
        }
    }

    private static func exerciseByName(_ name: String, context: ModelContext) -> Exercise? {
        let desc = FetchDescriptor<Exercise>(predicate: #Predicate { $0.name == name })
        return (try? context.fetch(desc))?.first
    }
}
