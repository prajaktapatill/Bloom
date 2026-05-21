import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    let day: WorkoutDay
    @Environment(\.modelContext) private var context
    @State private var showActiveSheet = false

    var groupedLinks: [(String, [WorkoutDayExercise])] {
        let sorted = day.exerciseLinks.sorted { $0.orderIndex < $1.orderIndex }
        var groups: [(String, [WorkoutDayExercise])] = []
        for link in sorted {
            if let i = groups.firstIndex(where: { $0.0 == link.sectionLabel }) {
                groups[i].1.append(link)
            } else {
                groups.append((link.sectionLabel, [link]))
            }
        }
        return groups
    }

    private var color: Color { Theme.dayColor(for: day.dayNumber) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if !day.kind.isRest {
                    cardioCard
                }

                ForEach(groupedLinks, id: \.0) { section, links in
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(section, subtitle: "Pick \(suggestion(for: section, count: links.count))")
                        VStack(spacing: 0) {
                            ForEach(links) { link in
                                if let ex = link.exercise {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 6) {
                                                Text(ex.name).font(.bloomBody)
                                                if link.isRecommended {
                                                    Image(systemName: "star.fill")
                                                        .font(.system(size: 10))
                                                        .foregroundStyle(color)
                                                }
                                            }
                                            if !ex.formTips.isEmpty {
                                                Text(ex.formTips)
                                                    .font(.bloomCaption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(2)
                                            }
                                        }
                                        Spacer()
                                    }
                                    .padding(.vertical, 10)
                                    if link.id != links.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .bloomCard()
                    }
                }

                if day.kind.isRest {
                    EmptyStateView(icon: "moon.zzz.fill", title: "Rest Day",
                                   message: "No punishment cardio.\nRecovery is part of your results.")
                } else if !day.kind.isFun {
                    PrimaryButton(title: "Start workout", icon: "play.fill") {
                        showActiveSheet = true
                    }
                }
                Spacer(minLength: 20)
            }
            .padding(.horizontal)
            .padding(.vertical)
        }
        .navigationTitle("Day \(day.dayNumber)")
        .navigationBarTitleDisplayMode(.inline)
        .background(Theme.dayGradient(day.dayNumber).opacity(0.18).ignoresSafeArea())
        .sheet(isPresented: $showActiveSheet) {
            let store = WorkoutSessionStore(context: context)
            let session = store.startOrGet(day: day)
            ActiveWorkoutView(session: session)
        }
    }

    var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DAY \(day.dayNumber)").font(.bloomLabel).foregroundStyle(color)
            Text(day.kind.rawValue).font(.bloomTitle)
            Text(day.subtitle).font(.bloomBody).foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(day.targets, id: \.self) { Tag(text: $0) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder var cardioCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Cardio plan", subtitle: "10 min in, 10 min out")
            if let m = day.warmupMachine, let d = day.warmupDuration {
                row(label: "Warm-up", value: "\(m) · \(d)", icon: "flame")
            }
            if let m = day.cooldownMachine, let d = day.cooldownDuration {
                row(label: "Cool-down", value: "\(m) · \(d)", icon: "drop")
            }

            let warmupAlts = day.cardioOptions.filter { $0.hasPrefix("Warm-up alt") }
            let cooldownAlts = day.cardioOptions.filter { $0.hasPrefix("Cool-down alt") }

            if !warmupAlts.isEmpty {
                Divider().padding(.vertical, 2)
                Text("WARM-UP ALTERNATIVES").font(.bloomLabel).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(warmupAlts, id: \.self) { opt in
                        Text("• \(opt.replacingOccurrences(of: "Warm-up alt: ", with: ""))")
                            .font(.bloomCaption).foregroundStyle(.secondary)
                    }
                }
            }
            if !cooldownAlts.isEmpty {
                Divider().padding(.vertical, 2)
                Text("COOL-DOWN ALTERNATIVES").font(.bloomLabel).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(cooldownAlts, id: \.self) { opt in
                        Text("• \(opt.replacingOccurrences(of: "Cool-down alt: ", with: ""))")
                            .font(.bloomCaption).foregroundStyle(.secondary)
                    }
                }
            }

            if !day.mobilityWarmup.isEmpty {
                Divider().padding(.vertical, 4)
                Text("+ MOBILITY").font(.bloomLabel).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    ForEach(day.mobilityWarmup, id: \.self) { Tag(text: $0) }
                }
            }
        }
        .bloomCard()
    }

    func row(label: String, value: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.bloomLabel).foregroundStyle(.secondary)
                Text(value).font(.bloomBody)
            }
            Spacer()
        }
    }

    func suggestion(for section: String, count: Int) -> String {
        switch section {
        case "Glutes": return "2–4"
        case "Hamstrings": return "1–3"
        case "Back / Posture": return "2–4"
        case "Shoulders": return "2–3"
        case "Biceps", "Triceps": return "1–2"
        case "Core": return "2"
        default: return "1–\(count)"
        }
    }
}
