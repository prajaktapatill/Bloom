# Bloom 🌸

A clean, feminine, minimal iPhone fitness app for personal gym tracking.
Built with **SwiftUI + SwiftData**. Lean strength, consistent habits, sustainable joy.

> **Not** a bodybuilding or powerlifting app.
> Built for: lean feminine athletic body, flatter stomach, glute shaping,
> posture improvement, fat loss, and habit tracking.

---

## ✨ Features

- **Dashboard** — today's workout card, streak, weekly attendance, last session, quote
- **Workout Plans** — 7-day system, target muscles, cardio & cooldown for each
- **Exercise Library** — categorized exercises, form tips, favorites, custom add
- **Active Workout** — tap-to-complete, sets/reps/weight, skip, reorder, add exercises
- **Cardio Timer** — built-in timer with machine + intensity + warmup/main/cooldown
- **History / Progress** — monthly calendar heatmap, streaks, body-split chart, most-used exercises, cardio usage
- **Mood & Notes** — daily mood/energy/notes with history
- **Settings** — name, weekly goal, theme (system/light/dark), reminders, Apple Health toggle
- **Onboarding** — 3-step setup
- **Offline-first** — all data local via SwiftData

---

## 📁 Project Structure

```
Bloom/
├── BloomApp.swift                 # @main + RootView + MainTabView
├── Models/
│   ├── Exercise.swift             # ExerciseCategory, ExerciseGroup
│   ├── WorkoutDay.swift           # DayKind, WorkoutDayExercise link
│   ├── WorkoutSession.swift       # ExerciseLog, CardioLog, MoodLevel, EnergyLevel
│   └── UserPreferences.swift      # MoodEntry
├── ViewModels/
│   ├── StatsCalculator.swift      # streaks, weekly/monthly summaries, charts
│   └── WorkoutSessionStore.swift  # session CRUD + toggling
├── Theme/
│   └── Theme.swift                # colors, gradients, typography, bloomCard()
├── Components/
│   ├── ProgressRing.swift
│   ├── SectionHeader.swift        # Pill, Tag, EmptyStateView
│   ├── PrimaryButton.swift        # PressableButtonStyle
│   ├── ExerciseRow.swift
│   ├── StreakBadge.swift          # StatTile
│   └── CalendarHeatmap.swift
├── Views/
│   ├── Dashboard/DashboardView.swift
│   ├── Workouts/
│   │   ├── WorkoutPlansView.swift
│   │   ├── WorkoutDetailView.swift
│   │   └── ActiveWorkoutView.swift    # + AddExerciseSheet, CardioTimerSheet
│   ├── Library/ExerciseLibraryView.swift  # + ExerciseDetail, AddCustom
│   ├── History/HistoryView.swift
│   ├── Notes/NotesMoodView.swift
│   ├── Settings/SettingsView.swift
│   └── Onboarding/OnboardingView.swift
└── Persistence/
    ├── AppContainer.swift         # ModelContainer setup
    └── SeedData.swift             # preloaded days + exercises
```

---

## 🏗️ Architecture

- **SwiftUI** views, `@Model` SwiftData persistence, `@Observable` view stores
- **MVVM**: Views observe `@Query` / `@Bindable` models; logic in `WorkoutSessionStore` & `StatsCalculator`
- **Single ModelContainer** initialized at app launch (`AppContainer.makeContainer`)
- **Seed data** auto-loaded the first time the app opens

---

## 🎨 Design

Soft, calming, feminine. Apple Health-inspired.

| Token | Color |
|-------|-------|
| Blush | `#F5C9D6` / `#E8A4B8` |
| Lavender | `#C9B6E4` / `#A78BCF` |
| Peach | `#F8C9A4` |
| Sage | `#B8D4C0` |
| Cream | `#FBF5EE` |

Each day has its own color (rose, lavender, peach, sage, blue, gold, neutral).

Typography: rounded SF, 11-34pt scale (`Font.bloomDisplay` … `Font.bloomLabel`).

---

## 🛠 Setup

1. Open Xcode → **File → New → Project → iOS App**
   - Product name: `Bloom`
   - Interface: SwiftUI · Storage: SwiftData
2. Replace the generated app folder with this `Bloom/` directory
3. Drag the folders into Xcode (preserve group structure)
4. Set deployment target ≥ **iOS 17.0** (SwiftData requires it)
5. Build & run on simulator or device

The app will:
- Run onboarding the first time
- Seed all 7 days + the exercise library
- Persist everything locally — no account required

---

## 🚀 Future Scalability

| Phase | Idea |
|------|------|
| **v1.1** | HealthKit workout writing (`HKWorkout` for each session) |
| | Home Screen widget — today's workout + streak |
| | Local notifications for reminders |
| **v1.2** | Custom workout builder (drag exercises into custom days) |
| | Rest-between-sets timer (long-press exercise → timer) |
| | Photo progress journal (private) |
| **v1.3** | CloudKit sync between devices |
| | Apple Watch companion — quick check-off on the wrist |
| | Live Activity for active workout duration |
| **v2.0** | Friends / accountability circle (TestFlight closed beta) |
| | AI form-tip personalization based on mood + soreness |
| | Pose-detection check (Vision framework) for select moves |

---

## 💡 App Name Ideas

| Name | Vibe |
|------|------|
| **Bloom** | Soft growth, feminine — *primary recommendation* |
| **Lithe** | Slim, supple, elegant strength |
| **Verve** | Lively, feminine energy |
| **Halo** | Wellness glow |
| **Mira** | "Wonder / behold" — minimal & gentle |
| **Petal Strong** | Soft outside, strong inside |
| **Lumen** | Light, calm |
| **Glow Routine** | Habit + wellness focus |
| **Daisy Fit** | Playful, feminine |
| **Stride & Soft** | Athletic but gentle |

---

## 🎨 Icon Concepts

1. **Bloom petal** — a single soft-blush petal forming a "B" curve on cream
2. **Sprouting heart** — leaf + heart hybrid in lavender gradient
3. **Sunrise ring** — concentric rings (like progress) in blush→peach gradient
4. **Crescent + dot** — minimalist moon and sparkle in cream + lavender
5. **Soft barbell** — a rounded, friendly dumbbell illustration in blush
6. **Geometric tulip** — single-stroke tulip outline, looks like a flame from far

Pair with the gradient `#E8A4B8 → #A78BCF` on cream `#FBF5EE`.

---

Made with 💖 for sustainable strength.
