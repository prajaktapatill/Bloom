import Foundation
import SwiftData
import SwiftUI

@Observable
final class WorkoutSessionStore {
    var context: ModelContext
    init(context: ModelContext) { self.context = context }

    // MARK: - Today's session

    func session(for date: Date = .now) -> WorkoutSession? {
        let key = StatsCalculator.dayKey(date)
        let allDescriptor = FetchDescriptor<WorkoutSession>()
        let all = (try? context.fetch(allDescriptor)) ?? []
        return all.first { StatsCalculator.dayKey($0.date) == key }
    }

    @discardableResult
    func startOrGet(day: WorkoutDay, date: Date = .now) -> WorkoutSession {
        if let existing = session(for: date) {
            // Backfill warmup/cooldown if missing on an existing session.
            ensureWarmupAndCooldown(session: existing, day: day)
            return existing
        }
        let s = WorkoutSession(
            date: Calendar.current.startOfDay(for: date),
            dayNumber: day.dayNumber,
            dayKind: day.kind
        )
        context.insert(s)

        var idx = 0
        // 1) Warmup section as a checkable item
        if let warmupName = warmupItemName(for: day) {
            let log = ExerciseLog(
                session: s, exerciseName: warmupName, category: .cardio,
                sectionLabel: "Warm-up", sets: 1, reps: 0, orderIndex: idx
            )
            context.insert(log)
            idx += 1
        }

        // 2) Recommended exercise links
        let sortedLinks = day.exerciseLinks.sorted { $0.orderIndex < $1.orderIndex }
        for link in sortedLinks where link.isRecommended {
            guard let ex = link.exercise else { continue }
            let log = ExerciseLog(
                session: s, exerciseName: ex.name, category: ex.category,
                sectionLabel: link.sectionLabel,
                sets: ex.defaultSets, reps: ex.defaultReps, orderIndex: idx
            )
            context.insert(log)
            idx += 1
        }

        // 3) Cooldown section
        if let cooldownName = cooldownItemName(for: day) {
            let log = ExerciseLog(
                session: s, exerciseName: cooldownName, category: .cardio,
                sectionLabel: "Cool-down", sets: 1, reps: 0, orderIndex: idx
            )
            context.insert(log)
            idx += 1
        }

        try? context.save()
        return s
    }

    /// Add warmup/cooldown logs to an already-existing session if the user
    /// last opened it before this version. Safe to call repeatedly.
    func ensureWarmupAndCooldown(session: WorkoutSession, day: WorkoutDay) {
        let hasWarmup = session.exerciseLogs.contains { $0.sectionLabel == "Warm-up" }
        let hasCooldown = session.exerciseLogs.contains { $0.sectionLabel == "Cool-down" }
        if !hasWarmup, let warmupName = warmupItemName(for: day) {
            let minIdx = (session.exerciseLogs.map(\.orderIndex).min() ?? 0) - 1
            let log = ExerciseLog(
                session: session, exerciseName: warmupName, category: .cardio,
                sectionLabel: "Warm-up", sets: 1, reps: 0, orderIndex: minIdx
            )
            context.insert(log)
        }
        if !hasCooldown, let cooldownName = cooldownItemName(for: day) {
            let maxIdx = (session.exerciseLogs.map(\.orderIndex).max() ?? 0) + 1
            let log = ExerciseLog(
                session: session, exerciseName: cooldownName, category: .cardio,
                sectionLabel: "Cool-down", sets: 1, reps: 0, orderIndex: maxIdx
            )
            context.insert(log)
        }
        if !hasWarmup || !hasCooldown {
            try? context.save()
        }
    }

    private func warmupItemName(for day: WorkoutDay) -> String? {
        if let machine = day.warmupMachine, let duration = day.warmupDuration {
            return "\(machine) · \(duration)"
        }
        if let first = day.cardioOptions.first {
            return "\(first) · 5 min warm-up"
        }
        return nil
    }

    private func cooldownItemName(for day: WorkoutDay) -> String? {
        if let machine = day.cooldownMachine, let duration = day.cooldownDuration {
            return "\(machine) · \(duration)"
        }
        // Sensible default if a day has only warmup defined
        if day.warmupMachine != nil {
            return "Light walk · 5–10 min"
        }
        return nil
    }

    func complete(_ session: WorkoutSession) {
        session.completedAt = .now
        try? context.save()
    }

    func delete(_ session: WorkoutSession) {
        context.delete(session)
        try? context.save()
    }

    func toggleCompletion(log: ExerciseLog) {
        log.isCompleted.toggle()
        if log.isCompleted { log.isSkipped = false }
        try? context.save()
    }

    func skip(log: ExerciseLog) {
        log.isSkipped.toggle()
        if log.isSkipped { log.isCompleted = false }
        try? context.save()
    }

    func addExercise(to session: WorkoutSession, exercise: Exercise, section: String) {
        let nextIdx = (session.exerciseLogs.map(\.orderIndex).max() ?? -1) + 1
        let log = ExerciseLog(
            session: session,
            exerciseName: exercise.name,
            category: exercise.category,
            sectionLabel: section,
            sets: exercise.defaultSets,
            reps: exercise.defaultReps,
            orderIndex: nextIdx
        )
        context.insert(log)
        try? context.save()
    }

    func removeExercise(log: ExerciseLog) {
        context.delete(log)
        try? context.save()
    }

    func move(logs: [ExerciseLog], from source: IndexSet, to destination: Int) {
        var arr = logs
        arr.move(fromOffsets: source, toOffset: destination)
        for (i, log) in arr.enumerated() { log.orderIndex = i }
        try? context.save()
    }

    // MARK: - Mix Workout

    /// Find today's Mix Workout session if it already exists.
    func mixSession(for date: Date = .now) -> WorkoutSession? {
        let key = StatsCalculator.dayKey(date)
        let all = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
        return all.first {
            StatsCalculator.dayKey($0.date) == key && $0.dayKind == .mixWorkout
        }
    }

    /// Create or return today's Mix Workout. Auto-fills exercises from the
    /// MixWorkoutBuilder using the chosen set counts.
    @discardableResult
    func startMixSession(preset: MixWorkoutBuilder.Preset, date: Date = .now) -> WorkoutSession {
        if let existing = mixSession(for: date) { return existing }
        let session = WorkoutSession(
            date: Calendar.current.startOfDay(for: date),
            dayNumber: 8,
            dayKind: .mixWorkout
        )
        context.insert(session)

        let items = MixWorkoutBuilder.build(preset: preset, context: context)
        for (idx, item) in items.enumerated() {
            let log = ExerciseLog(
                session: session,
                exerciseName: item.name,
                category: item.category,
                sectionLabel: item.section,
                sets: item.sets,
                reps: item.reps,
                orderIndex: idx
            )
            context.insert(log)
        }
        try? context.save()
        return session
    }

    // MARK: - Cardio

    func addCardio(to session: WorkoutSession, machine: String, durationMinutes: Int, intensity: String, kind: String) {
        let c = CardioLog(
            session: session, machine: machine,
            durationMinutes: durationMinutes, intensity: intensity, kind: kind
        )
        context.insert(c)
        try? context.save()
    }

    func removeCardio(_ log: CardioLog) {
        context.delete(log)
        try? context.save()
    }
}
