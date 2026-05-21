import Foundation
import SwiftData

struct WeeklySummary {
    let startDate: Date
    let endDate: Date
    let sessionsCount: Int
    let goal: Int
    let sessionsByDayKey: [String: WorkoutSession]
    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(sessionsCount) / Double(goal), 1)
    }
}

struct MonthSummary {
    let monthDate: Date
    let totalSessions: Int
    let breakdown: [String: Int]      // dayKind -> count
    let dailyKeys: Set<String>
}

enum StatsCalculator {

    static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func dayKey(_ date: Date) -> String {
        dayKeyFormatter.string(from: Calendar.current.startOfDay(for: date))
    }

    // MARK: - Streak

    static func currentStreak(sessions: [WorkoutSession]) -> Int {
        let qualified = sessions.filter(\.qualifiesAsActive)
        let activeKeys = Set(qualified.map { dayKey($0.date) })
        guard !activeKeys.isEmpty else { return 0 }

        var streak = 0
        var cursor = Calendar.current.startOfDay(for: .now)
        // If today not logged, still let yesterday count
        if !activeKeys.contains(dayKey(cursor)) {
            cursor = Calendar.current.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        while activeKeys.contains(dayKey(cursor)) {
            streak += 1
            cursor = Calendar.current.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        return streak
    }

    static func bestStreak(sessions: [WorkoutSession]) -> Int {
        let qualified = sessions.filter(\.qualifiesAsActive)
        let keys = qualified.map { dayKey($0.date) }.sorted()
        guard !keys.isEmpty else { return 0 }
        var best = 1, cur = 1
        let formatter = dayKeyFormatter
        for i in 1..<keys.count {
            guard
                let prev = formatter.date(from: keys[i - 1]),
                let curD = formatter.date(from: keys[i])
            else { continue }
            let diff = Calendar.current.dateComponents([.day], from: prev, to: curD).day ?? 0
            if diff == 1 {
                cur += 1
                best = max(best, cur)
            } else if diff > 1 {
                cur = 1
            }
        }
        return best
    }

    // MARK: - Week

    static func currentWeek(now: Date = .now) -> (start: Date, end: Date, days: [Date]) {
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: now)
        let weekday = cal.component(.weekday, from: startOfToday)
        // Monday-first
        let offset = (weekday + 5) % 7
        let monday = cal.date(byAdding: .day, value: -offset, to: startOfToday)!
        let days = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }
        let end = cal.date(byAdding: .day, value: 6, to: monday)!
        return (monday, end, days)
    }

    static func weeklySummary(sessions: [WorkoutSession], goal: Int) -> WeeklySummary {
        let (start, end, _) = currentWeek()
        let cal = Calendar.current
        let weekSessions = sessions
            .filter(\.qualifiesAsActive)
            .filter { cal.isDate($0.date, equalTo: start, toGranularity: .weekOfYear) }
        var byDay: [String: WorkoutSession] = [:]
        for s in weekSessions { byDay[dayKey(s.date)] = s }
        return WeeklySummary(
            startDate: start, endDate: end,
            sessionsCount: weekSessions.count,
            goal: goal,
            sessionsByDayKey: byDay
        )
    }

    static func monthSummary(sessions: [WorkoutSession], monthDate: Date) -> MonthSummary {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: monthDate)
        let filtered = sessions
            .filter(\.qualifiesAsActive)
            .filter {
                let c = cal.dateComponents([.year, .month], from: $0.date)
                return c.year == comps.year && c.month == comps.month
            }
        var breakdown: [String: Int] = [:]
        var keys: Set<String> = []
        for s in filtered {
            breakdown[s.dayKindRaw, default: 0] += 1
            keys.insert(dayKey(s.date))
        }
        return MonthSummary(monthDate: monthDate, totalSessions: filtered.count, breakdown: breakdown, dailyKeys: keys)
    }

    // MARK: - Usage

    static func upperLowerSplit(sessions: [WorkoutSession]) -> (upper: Int, lower: Int, athletic: Int, fun: Int, mix: Int) {
        var u = 0, l = 0, a = 0, f = 0, m = 0
        for s in sessions where s.qualifiesAsActive {
            switch s.dayKind {
            case .upperBodyA, .upperBodyB: u += 1
            case .lowerBodyA, .lowerBodyB: l += 1
            case .athletic:    a += 1
            case .funMovement: f += 1
            case .mixWorkout:  m += 1
            case .rest:        break
            }
        }
        return (u, l, a, f, m)
    }

    static func mostUsedExercises(sessions: [WorkoutSession], limit: Int = 5) -> [(name: String, count: Int)] {
        var counts: [String: Int] = [:]
        for s in sessions {
            for log in s.exerciseLogs where log.isCompleted {
                counts[log.exerciseName, default: 0] += 1
            }
        }
        return counts.sorted { $0.value > $1.value }.prefix(limit).map { ($0.key, $0.value) }
    }

    static func cardioUsage(sessions: [WorkoutSession]) -> [(machine: String, minutes: Int)] {
        var byMachine: [String: Int] = [:]
        for s in sessions {
            for c in s.cardioLogs {
                byMachine[c.machine, default: 0] += c.durationMinutes
            }
        }
        return byMachine.sorted { $0.value > $1.value }.map { ($0.key, $0.value) }
    }
}

// MARK: - Quotes

enum Quotes {
    static let pool: [String] = [
        "Strong + soft. You can be both.",
        "Consistency over intensity.",
        "Show up, even softly.",
        "Recovery is part of the result.",
        "Move because you love your body.",
        "Lean. Feminine. Athletic. Sustainable.",
        "The goal is forever, not a season.",
        "Slow and steady sculpts.",
        "You don't have to earn rest.",
        "Build the body, build the discipline.",
    ]

    static func today() -> String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 0
        return pool[day % pool.count]
    }
}
