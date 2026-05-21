import SwiftUI
import SwiftData
import Charts

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @Query private var prefsList: [UserPreferences]
    @Query(sort: \WorkoutDay.dayNumber) private var allDays: [WorkoutDay]

    @State private var monthDate: Date = .now
    @State private var presentedSession: WorkoutSession?
    @State private var datePicker: PickDate?
    @State private var showLogPastSheet = false

    private var prefs: UserPreferences { prefsList.first ?? UserPreferences() }
    private var store: WorkoutSessionStore { WorkoutSessionStore(context: context) }

    var monthSummary: MonthSummary {
        StatsCalculator.monthSummary(sessions: sessions, monthDate: monthDate)
    }
    var streak: Int { StatsCalculator.currentStreak(sessions: sessions) }
    var best: Int { StatsCalculator.bestStreak(sessions: sessions) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    statsGrid
                    logPastWorkoutButton
                    calendarCard
                    splitChartCard
                    mostUsedCard
                    cardioUsageCard
                    recentSessionsCard
                }
                .padding()
            }
            .navigationTitle("Progress")
            .background(
                LinearGradient(colors: [Theme.mistyRose.opacity(0.3), Color(.systemBackground)],
                               startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            )
            .sheet(item: $presentedSession) { session in
                ActiveWorkoutView(session: session)
            }
            .sheet(item: $datePicker) { pd in
                PickDayKindSheet(
                    date: pd.date,
                    allDays: allDays,
                    onPick: { day in
                        let session = store.startOrGet(day: day, date: pd.date)
                        datePicker = nil
                        // After the picker dismisses, present the new session.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            presentedSession = session
                        }
                    }
                )
            }
            .sheet(isPresented: $showLogPastSheet) {
                LogPastWorkoutSheet(onContinue: { date in
                    showLogPastSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        let key = StatsCalculator.dayKey(date)
                        if let existing = sessions.first(where: { StatsCalculator.dayKey($0.date) == key }) {
                            presentedSession = existing
                        } else {
                            datePicker = PickDate(date: date)
                        }
                    }
                })
            }
        }
    }

    // MARK: - Calendar tap

    private func handleCalendarTap(_ date: Date) {
        let startOfTapped = Calendar.current.startOfDay(for: date)
        let startOfToday = Calendar.current.startOfDay(for: .now)
        if startOfTapped > startOfToday { return }  // ignore future
        let key = StatsCalculator.dayKey(date)
        if let existing = sessions.first(where: { StatsCalculator.dayKey($0.date) == key }) {
            presentedSession = existing
        } else {
            datePicker = PickDate(date: date)
        }
    }

    // MARK: - Sections

    var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatTile(value: "\(sessions.count)", label: "Total sessions", color: Theme.lavenderDeep, icon: "calendar.badge.checkmark")
            StatTile(value: "\(streak)", label: "Current streak", color: Theme.peach, icon: "flame.fill")
            StatTile(value: "\(monthSummary.totalSessions)", label: "This month", color: Theme.sage, icon: "leaf.fill")
            StatTile(value: "\(best)", label: "Best streak", color: Theme.blushDeep, icon: "crown.fill")
        }
    }

    var logPastWorkoutButton: some View {
        Button {
            showLogPastSheet = true
        } label: {
            HStack {
                Image(systemName: "calendar.badge.plus").foregroundStyle(.white)
                Text("Log a past workout").font(.bloomHeadline).foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.8))
            }
            .padding(14)
            .background(Theme.primaryGradient)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
            .bloomShadow()
        }
        .buttonStyle(.plain)
    }

    var calendarCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { changeMonth(-1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(monthDate.formatted(.dateTime.year().month(.wide)))
                    .font(.bloomHeadline)
                Spacer()
                Button { changeMonth(1) } label: { Image(systemName: "chevron.right") }
            }
            CalendarHeatmapView(
                month: monthDate,
                activeDates: monthSummary.dailyKeys,
                dayColors: dayColorsMap(sessions: sessions),
                onSelect: handleCalendarTap
            )
            HStack(spacing: 6) {
                Image(systemName: "hand.tap").font(.system(size: 11)).foregroundStyle(.secondary)
                Text("Tap any date to view or log that day's session")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            }
            .padding(.top, 4)
        }
        .bloomCard()
    }

    private func dayColorsMap(sessions: [WorkoutSession]) -> [String: Color] {
        var map: [String: Color] = [:]
        for s in sessions {
            map[StatsCalculator.dayKey(s.date)] = Theme.dayColor(for: s.dayNumber)
        }
        return map
    }

    var splitChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Body split")
            let split = StatsCalculator.upperLowerSplit(sessions: sessions)
            let total = split.upper + split.lower + split.athletic + split.fun + split.mix
            if total == 0 {
                Text("Train a few sessions to see your split.")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            } else {
                Chart {
                    BarMark(x: .value("Type", "Lower"), y: .value("Count", split.lower))
                        .foregroundStyle(Theme.blushDeep)
                    BarMark(x: .value("Type", "Upper"), y: .value("Count", split.upper))
                        .foregroundStyle(Theme.lavenderDeep)
                    BarMark(x: .value("Type", "Mix"), y: .value("Count", split.mix))
                        .foregroundStyle(Theme.mixColor)
                    BarMark(x: .value("Type", "Athletic"), y: .value("Count", split.athletic))
                        .foregroundStyle(Theme.peach)
                    if split.fun > 0 {
                        BarMark(x: .value("Type", "Fun"), y: .value("Count", split.fun))
                            .foregroundStyle(Theme.sage)
                    }
                }
                .frame(height: 180)
            }
        }
        .bloomCard()
    }

    var mostUsedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("Most used exercises")
            let top = StatsCalculator.mostUsedExercises(sessions: sessions, limit: 5)
            if top.isEmpty {
                Text("Complete some exercises to see this.")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            } else {
                ForEach(top, id: \.name) { item in
                    HStack {
                        Text(item.name).font(.bloomBody)
                        Spacer()
                        Text("\(item.count)×")
                            .font(.bloomCaption).foregroundStyle(Theme.lavenderDeep)
                    }
                    .padding(.vertical, 4)
                    if item.name != top.last?.name { Divider() }
                }
            }
        }
        .bloomCard()
    }

    var cardioUsageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("Cardio usage")
            let cardio = StatsCalculator.cardioUsage(sessions: sessions)
            if cardio.isEmpty {
                Text("Log some cardio to see this.")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            } else {
                Chart {
                    ForEach(cardio, id: \.machine) { item in
                        BarMark(x: .value("Min", item.minutes), y: .value("Machine", item.machine))
                            .foregroundStyle(Theme.lavenderDeep.gradient)
                    }
                }
                .frame(height: CGFloat(cardio.count * 40 + 30))
            }
        }
        .bloomCard()
    }

    var recentSessionsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeader("Recent sessions")
                Spacer()
                Text("\(sessions.count) total")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            }
            if sessions.isEmpty {
                Text("Your first workout is waiting.")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            } else {
                ForEach(sessions.prefix(12)) { s in
                    Button {
                        presentedSession = s
                    } label: {
                        HStack {
                            Rectangle().fill(Theme.dayColor(for: s.dayNumber))
                                .frame(width: 4)
                                .cornerRadius(2)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.dayKind.rawValue).font(.bloomBody).foregroundStyle(.primary)
                                Text(s.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.bloomCaption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            let done = s.exerciseLogs.filter(\.isCompleted).count
                            let total = s.exerciseLogs.count
                            if total > 0 {
                                Text("\(done)/\(total)")
                                    .font(.bloomLabel).foregroundStyle(.secondary)
                            }
                            if let m = s.mood { Text(m.emoji) }
                            if s.qualifiesAsActive {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.sage)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    if s.id != sessions.prefix(12).last?.id { Divider() }
                }
            }
        }
        .bloomCard()
    }

    func changeMonth(_ offset: Int) {
        if let next = Calendar.current.date(byAdding: .month, value: offset, to: monthDate) {
            monthDate = next
        }
    }
}

// MARK: - Sheets ------------------------------------------------------------

/// Identifiable wrapper so we can drive `.sheet(item:)` with a Date.
struct PickDate: Identifiable {
    let date: Date
    var id: TimeInterval { date.timeIntervalSince1970 }
}

/// First step — pick which past date to log.
struct LogPastWorkoutSheet: View {
    let onContinue: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var date: Date = Date.now.addingTimeInterval(-86400) // default to yesterday

    var body: some View {
        NavigationStack {
            Form {
                Section("Which day did you train?") {
                    DatePicker(
                        "Date",
                        selection: $date,
                        in: Date.distantPast...Date.now,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                }
                Section {
                    Button {
                        onContinue(date)
                    } label: {
                        HStack {
                            Image(systemName: "arrow.right.circle.fill")
                            Text("Continue").bold()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle("Log past workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

/// Second step — given a date, pick which workout day kind (Day 1-7).
struct PickDayKindSheet: View {
    let date: Date
    let allDays: [WorkoutDay]
    let onPick: (WorkoutDay) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Logging for") {
                    HStack {
                        Image(systemName: "calendar").foregroundStyle(Theme.lavenderDeep)
                        Text(date.formatted(date: .complete, time: .omitted))
                    }
                }
                Section("Which workout did you do?") {
                    ForEach(allDays) { day in
                        Button {
                            onPick(day)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Theme.dayColor(for: day.dayNumber))
                                    .frame(width: 14, height: 14)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Day \(day.dayNumber) — \(day.kind.rawValue)")
                                        .font(.bloomBody).foregroundStyle(.primary)
                                    Text(day.subtitle)
                                        .font(.bloomCaption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Pick day type")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Back") { dismiss() }
                }
            }
        }
    }
}
