import Foundation
import SwiftData

@Model
final class UserPreferences {
    @Attribute(.unique) var id: UUID
    var name: String
    var weeklyGoal: Int           // target sessions per week
    var preferredTheme: String    // system, light, dark
    var hasOnboarded: Bool
    var remindersEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var healthKitEnabled: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String = "",
        weeklyGoal: Int = 5,
        preferredTheme: String = "system",
        hasOnboarded: Bool = false,
        remindersEnabled: Bool = false,
        reminderHour: Int = 8,
        reminderMinute: Int = 0,
        healthKitEnabled: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.weeklyGoal = weeklyGoal
        self.preferredTheme = preferredTheme
        self.hasOnboarded = hasOnboarded
        self.remindersEnabled = remindersEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.healthKitEnabled = healthKitEnabled
        self.createdAt = createdAt
    }
}

@Model
final class MoodEntry {
    @Attribute(.unique) var id: UUID
    var date: Date
    var moodRaw: Int
    var energyRaw: Int
    var note: String

    var mood: MoodLevel { MoodLevel(rawValue: moodRaw) ?? .ok }
    var energy: EnergyLevel { EnergyLevel(rawValue: energyRaw) ?? .medium }

    init(
        id: UUID = UUID(),
        date: Date = .now,
        mood: MoodLevel,
        energy: EnergyLevel,
        note: String = ""
    ) {
        self.id = id
        self.date = date
        self.moodRaw = mood.rawValue
        self.energyRaw = energy.rawValue
        self.note = note
    }
}
