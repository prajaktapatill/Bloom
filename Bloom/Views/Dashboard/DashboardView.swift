import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutDay.orderIndex) private var days: [WorkoutDay]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @Query private var prefsList: [UserPreferences]

    @State private var showActiveSheet = false
    @State private var activeSession: WorkoutSession?
    @State private var showMixSheet = false

    private var prefs: UserPreferences { prefsList.first ?? UserPreferences() }

    private var todayDay: WorkoutDay? {
        let weekday = Calendar.current.component(.weekday, from: .now) // 1=Sun, 7=Sat
        // Sun=Rest, Mon=Day1, Tue=Day2, Wed=Day3, Thu=Day4, Fri=Day5, Sat=Mix (nil → mix card)
        let mapping: [Int?] = [7, 1, 2, 3, 4, 5, nil]
        guard let target = mapping[weekday - 1] else { return nil }
        return days.first { $0.dayNumber == target }
    }

    private var isSaturday: Bool {
        Calendar.current.component(.weekday, from: .now) == 7
    }

    private var streak: Int { StatsCalculator.currentStreak(sessions: sessions) }
    private var weeklySummary: WeeklySummary {
        StatsCalculator.weeklySummary(sessions: sessions, goal: prefs.weeklyGoal)
    }
    private var lastSession: WorkoutSession? {
        sessions.first { $0.qualifiesAsActive }
    }
    private var todaySession: WorkoutSession? {
        sessions.first { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerView
                    todayCard
                    mixWorkoutButton
                    quickStatsRow
                    weeklyAttendance
                    if let last = lastSession {
                        lastWorkoutCard(last)
                    }
                    quoteCard
                    Spacer(minLength: 8)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(backgroundGradient.ignoresSafeArea())
            .navigationTitle("P'sGym!")
            .navigationBarTitleDisplayMode(.large)
            .sheet(item: $activeSession) { session in
                ActiveWorkoutView(session: session)
            }
            .sheet(isPresented: $showMixSheet) {
                MixWorkoutSheet { session in
                    // After the picker dismisses, present the active workout
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        activeSession = session
                    }
                }
            }
        }
    }

    var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Theme.mistyRose.opacity(0.4),
                Color(.systemBackground)
            ],
            startPoint: .top, endPoint: .center
        )
    }

    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting)
                .font(.bloomTitle)
            Text(prefs.name.isEmpty ? "Glad you're here today." : "\(prefs.name), glad you're here today.")
                .font(.bloomCaption)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        switch h {
        case 5..<12: return "Good morning ✨"
        case 12..<17: return "Good afternoon 🌸"
        case 17..<22: return "Good evening 🌙"
        default: return "Hi there 💫"
        }
    }

    @ViewBuilder var todayCard: some View {
        if let day = todayDay {
            NavigationLink {
                WorkoutDetailView(day: day)
            } label: {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TODAY'S WORKOUT")
                                .font(.bloomLabel)
                                .foregroundStyle(.white.opacity(0.9))
                            Text(day.kind.rawValue)
                                .font(.bloomTitle)
                                .foregroundStyle(.white)
                            Text(day.subtitle)
                                .font(.bloomCaption)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        Spacer()
                        if todaySession?.qualifiesAsActive == true {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white)
                        }
                    }

                    if !day.targets.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(day.targets.prefix(4), id: \.self) { t in
                                Text(t)
                                    .font(.bloomLabel)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(Color.white.opacity(0.22), in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }
                    }

                    HStack {
                        Image(systemName: "play.fill")
                        Text(todaySession == nil ? "Start workout" : "Continue workout")
                            .font(.bloomHeadline)
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, 12).padding(.horizontal, 14)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Theme.dayGradient(day.dayNumber))
                )
                .bloomShadow()
            }
            .buttonStyle(.plain)
            .simultaneousGesture(TapGesture().onEnded {
                // tap title to navigate; start button handled by NavigationLink already
            })
        } else {
            // Saturday — no scheduled workout. Promote Mix Workout instead.
            flexDayCard
        }
    }

    /// Card shown on Saturday — there's no scheduled workout, so we suggest Mix.
    var flexDayCard: some View {
        Button {
            showMixSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("FLEX DAY · SATURDAY")
                            .font(.bloomLabel)
                            .foregroundStyle(.white.opacity(0.9))
                        Text("Mix Workout")
                            .font(.bloomTitle)
                            .foregroundStyle(.white)
                        Text("Pick your sets — we'll order it for you.")
                            .font(.bloomCaption)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.system(size: 26))
                        .foregroundStyle(.white)
                }
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start Mix Workout").font(.bloomHeadline)
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .foregroundStyle(.white)
                .padding(.vertical, 12).padding(.horizontal, 14)
                .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.mixGradient)
            )
            .bloomShadow()
        }
        .buttonStyle(.plain)
    }

    /// Always-available shortcut to start a custom full-body session.
    /// Hidden on Saturday since the main today card already promotes it.
    @ViewBuilder var mixWorkoutButton: some View {
        if !isSaturday {
            Button {
                showMixSheet = true
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().fill(Theme.mixColor.opacity(0.18)).frame(width: 44, height: 44)
                        Image(systemName: "sparkles")
                            .foregroundStyle(Theme.mixColor)
                            .font(.system(size: 18, weight: .semibold))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Or, start a Mix Workout").font(.bloomHeadline)
                        Text("Full-body. Pick your sets. We'll order it.")
                            .font(.bloomCaption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
                .bloomCard()
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                        .stroke(Theme.mixColor.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    var quickStatsRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(Theme.peach)
                StreakBadge(streak: streak, compact: false)
                Text(streak == 1 ? "day streak" : "day streak")
                    .font(.bloomCaption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bloomCard()

            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "calendar").foregroundStyle(Theme.lavenderDeep)
                Text("\(weeklySummary.sessionsCount)/\(prefs.weeklyGoal)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("this week")
                    .font(.bloomCaption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bloomCard()
        }
    }

    var weeklyAttendance: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("This week", subtitle: weekRange)
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { idx in
                    weekDot(idx)
                }
            }
            .padding(.horizontal, 4)
        }
        .bloomCard()
    }

    private var weekRange: String {
        let (s, e, _) = StatsCalculator.currentWeek()
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return "\(f.string(from: s)) – \(f.string(from: e))"
    }

    private func weekDot(_ idx: Int) -> some View {
        let (start, _, _) = StatsCalculator.currentWeek()
        let date = Calendar.current.date(byAdding: .day, value: idx, to: start)!
        let key = StatsCalculator.dayKey(date)
        let active = weeklySummary.sessionsByDayKey[key] != nil
        let isToday = Calendar.current.isDateInToday(date)
        let labels = ["M","T","W","T","F","S","S"]

        return VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(active ? Theme.dayColor(for: weeklySummary.sessionsByDayKey[key]?.dayNumber ?? 1) : Color(.tertiarySystemFill))
                    .frame(width: 32, height: 32)
                if isToday {
                    Circle()
                        .stroke(Theme.lavenderDeep, lineWidth: 1.5)
                        .frame(width: 32, height: 32)
                }
                if active {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Text("\(Calendar.current.component(.day, from: date))")
                        .font(.bloomCaption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(labels[idx]).font(.bloomLabel).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    func lastWorkoutCard(_ session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader("Last workout")
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.dayKind.rawValue).font(.bloomHeadline)
                    Text(session.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.bloomCaption).foregroundStyle(.secondary)
                }
                Spacer()
                let done = session.exerciseLogs.filter(\.isCompleted).count
                let total = session.exerciseLogs.count
                ProgressRing(progress: total == 0 ? 0 : Double(done) / Double(total))
                    .frame(width: 44, height: 44)
                    .overlay {
                        Text("\(done)/\(total)")
                            .font(.bloomLabel)
                    }
            }
        }
        .bloomCard()
    }

    var quoteCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "quote.opening").foregroundStyle(Theme.lavenderDeep)
            Text(Quotes.today())
                .font(.bloomBody.italic())
                .foregroundStyle(.primary)
            Text("— Today's reminder")
                .font(.bloomCaption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bloomCard()
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .stroke(Theme.lavenderDeep.opacity(0.25), lineWidth: 1)
        )
    }
}

#Preview {
    DashboardView()
        .modelContainer(AppContainer.makeContainer(inMemory: true))
}
