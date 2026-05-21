import SwiftUI
import SwiftData

struct ActiveWorkoutView: View {
    @Bindable var session: WorkoutSession
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var showAddExercise = false
    @State private var showCardioSheet = false
    @State private var showCompleteConfetti = false
    @State private var startTime: Date = .now
    @State private var notesDraft: String = ""

    private var store: WorkoutSessionStore { WorkoutSessionStore(context: context) }

    private var color: Color { Theme.dayColor(for: session.dayNumber) }

    var groupedLogs: [(String, [ExerciseLog])] {
        let sorted = session.exerciseLogs.sorted { $0.orderIndex < $1.orderIndex }
        var groups: [(String, [ExerciseLog])] = []
        for log in sorted {
            if let i = groups.firstIndex(where: { $0.0 == log.sectionLabel }) {
                groups[i].1.append(log)
            } else {
                groups.append((log.sectionLabel, [log]))
            }
        }
        return groups
    }

    var completionRatio: Double {
        let total = session.exerciseLogs.count
        guard total > 0 else { return 0 }
        let done = session.exerciseLogs.filter(\.isCompleted).count
        return Double(done) / Double(total)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    progressCard

                    ForEach(groupedLogs, id: \.0) { section, logs in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(section).font(.bloomHeadline)
                                Spacer()
                                let done = logs.filter(\.isCompleted).count
                                Text("\(done)/\(logs.count)")
                                    .font(.bloomCaption).foregroundStyle(.secondary)
                            }
                            VStack(spacing: 0) {
                                ForEach(logs) { log in
                                    ExerciseSessionRow(log: log, color: color, store: store)
                                    if log.id != logs.last?.id { Divider() }
                                }
                            }
                            .bloomCard()
                        }
                    }

                    cardioSection

                    notesAndMoodCard

                    PrimaryButton(title: session.completedAt == nil ? "Finish workout" : "Workout complete", icon: "checkmark.circle.fill") {
                        finishWorkout()
                    }

                    Button(role: .destructive) {
                        store.delete(session)
                        dismiss()
                    } label: {
                        Text("Delete session")
                            .font(.bloomCaption)
                            .foregroundStyle(.red)
                    }
                    .frame(maxWidth: .infinity)
                    Spacer(minLength: 20)
                }
                .padding(.horizontal)
                .padding(.vertical)
            }
            .background(Theme.dayGradient(session.dayNumber).opacity(0.18).ignoresSafeArea())
            .navigationTitle(session.dayKind.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showAddExercise = true
                        } label: { Label("Add exercise", systemImage: "plus") }
                        Button {
                            showCardioSheet = true
                        } label: { Label("Log cardio", systemImage: "heart.text.square") }
                    } label: {
                        Image(systemName: "plus.circle.fill").foregroundStyle(color)
                    }
                }
            }
            .sheet(isPresented: $showAddExercise) {
                AddExerciseSheet(session: session, store: store)
            }
            .sheet(isPresented: $showCardioSheet) {
                CardioTimerSheet(session: session, store: store)
            }
            .overlay {
                if showCompleteConfetti {
                    CompletionOverlay()
                        .transition(.opacity)
                }
            }
        }
        .onAppear {
            notesDraft = session.notes
            startTime = session.completedAt ?? .now
        }
    }

    var progressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                ProgressRingWithLabel(
                    progress: completionRatio,
                    value: "\(Int(completionRatio * 100))%",
                    label: "Done",
                    size: 90
                )
                VStack(alignment: .leading, spacing: 8) {
                    Text(session.dayKind.rawValue).font(.bloomHeadline)
                    HStack(spacing: 4) {
                        Image(systemName: "timer").font(.system(size: 12))
                        Text("\(durationLabel) min")
                            .font(.bloomCaption)
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").font(.system(size: 12))
                        Text(session.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.bloomCaption)
                            .foregroundStyle(.secondary)
                    }
                    if let completed = session.completedAt {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.sage)
                            Text("Completed \(completed.formatted(.dateTime.hour().minute()))")
                                .font(.bloomCaption).foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer()
            }

            if session.qualifiesAsActive {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Theme.sage)
                    Text("This counts as a gym day! 🎉")
                        .font(.bloomCaption.weight(.semibold))
                        .foregroundStyle(Theme.sage)
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.sage.opacity(0.18))
                )
                .transition(.scale.combined(with: .opacity))
            } else if completionRatio > 0 {
                let need = Int((WorkoutSession.qualifyingThreshold - completionRatio) * Double(session.exerciseLogs.count).rounded(.up))
                let needed = max(1, need)
                HStack(spacing: 8) {
                    Image(systemName: "target")
                        .foregroundStyle(.secondary)
                    Text("\(needed) more to count as a gym day")
                        .font(.bloomCaption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(.tertiarySystemFill))
                )
            }
        }
        .bloomCard()
        .animation(.easeInOut(duration: 0.25), value: session.qualifiesAsActive)
    }

    private var durationLabel: String {
        if session.durationMinutes > 0 { return "\(session.durationMinutes)" }
        let mins = max(1, Int(Date.now.timeIntervalSince(startTime) / 60))
        return "\(mins)"
    }

    var cardioSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeader("Cardio")
                Spacer()
                Button {
                    showCardioSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill").foregroundStyle(color)
                }
            }
            if session.cardioLogs.isEmpty {
                Text("No cardio logged. Tap + to add a warm-up, finisher or cooldown.")
                    .font(.bloomCaption).foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ForEach(session.cardioLogs) { c in
                        HStack {
                            Image(systemName: "heart.text.square").foregroundStyle(color)
                            VStack(alignment: .leading) {
                                Text(c.machine).font(.bloomBody)
                                Text("\(c.kind.capitalized) · \(c.intensity)")
                                    .font(.bloomCaption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(c.durationMinutes) min").font(.bloomCaption)
                            Button {
                                store.removeCardio(c)
                            } label: { Image(systemName: "minus.circle").foregroundStyle(.red.opacity(0.7)) }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .bloomCard()
    }

    var notesAndMoodCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("How was it?", subtitle: "Optional mood / energy / notes")
            HStack {
                ForEach(MoodLevel.allCases) { mood in
                    Button {
                        session.mood = mood
                        try? context.save()
                    } label: {
                        Text(mood.emoji)
                            .font(.title)
                            .padding(6)
                            .background(
                                Circle().fill(session.mood == mood ? color.opacity(0.25) : Color.clear)
                            )
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            HStack(spacing: 8) {
                ForEach(EnergyLevel.allCases) { e in
                    Button {
                        session.energy = e
                        try? context.save()
                    } label: {
                        Text(e.label)
                            .font(.bloomLabel)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(
                                Capsule().fill(session.energy == e ? color.opacity(0.25) : Color(.tertiarySystemFill))
                            )
                            .foregroundStyle(session.energy == e ? color : .secondary)
                    }
                }
            }

            TextField("Notes…", text: $notesDraft, axis: .vertical)
                .lineLimit(3...6)
                .padding(10)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .font(.bloomBody)
                .onChange(of: notesDraft) { _, new in
                    session.notes = new
                    try? context.save()
                }
        }
        .bloomCard()
    }

    private func finishWorkout() {
        if session.durationMinutes == 0 {
            session.durationMinutes = max(1, Int(Date.now.timeIntervalSince(startTime) / 60))
        }
        store.complete(session)
        withAnimation { showCompleteConfetti = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { showCompleteConfetti = false }
            dismiss()
        }
    }
}

// MARK: - Exercise row

struct ExerciseSessionRow: View {
    @Bindable var log: ExerciseLog
    let color: Color
    let store: WorkoutSessionStore
    @State private var showEditor = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                store.toggleCompletion(log: log)
            } label: {
                ZStack {
                    Circle()
                        .stroke(log.isCompleted ? color : Color.primary.opacity(0.2), lineWidth: 2)
                        .frame(width: 26, height: 26)
                    if log.isCompleted {
                        Circle().fill(color).frame(width: 26, height: 26)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    } else if log.isSkipped {
                        Image(systemName: "minus")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(log.exerciseName)
                    .font(.bloomBody)
                    .strikethrough(log.isCompleted, color: .secondary)
                    .foregroundStyle(log.isCompleted ? .secondary : .primary)
                Text("\(log.sets) × \(log.reps)" + (log.weight > 0 ? " · \(formatted(log.weight)) kg" : ""))
                    .font(.bloomCaption).foregroundStyle(.secondary)
            }

            Spacer()

            Menu {
                Button { showEditor = true } label: { Label("Edit", systemImage: "slider.horizontal.3") }
                Button { store.skip(log: log) } label: { Label(log.isSkipped ? "Unskip" : "Skip", systemImage: "forward.fill") }
                Button(role: .destructive) {
                    store.removeExercise(log: log)
                } label: { Label("Remove", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis").foregroundStyle(.secondary).frame(width: 30, height: 30)
            }
        }
        .padding(.vertical, 10)
        .sheet(isPresented: $showEditor) {
            ExerciseEditorSheet(log: log)
        }
    }

    func formatted(_ w: Double) -> String {
        w.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(w))" : String(format: "%.1f", w)
    }
}

// MARK: - Editor sheet

struct ExerciseEditorSheet: View {
    @Bindable var log: ExerciseLog
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    HStack {
                        Text("Sets"); Spacer()
                        Stepper("\(log.sets)", value: $log.sets, in: 1...10)
                    }
                    HStack {
                        Text("Reps"); Spacer()
                        Stepper("\(log.reps)", value: $log.reps, in: 0...50)
                    }
                    HStack {
                        Text("Weight (kg)"); Spacer()
                        TextField("0", value: $log.weight, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                }
                Section("Notes") {
                    TextField("Notes…", text: $log.notes, axis: .vertical).lineLimit(2...5)
                }
            }
            .navigationTitle(log.exerciseName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Add exercise

struct AddExerciseSheet: View {
    let session: WorkoutSession
    let store: WorkoutSessionStore
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]
    @State private var search: String = ""
    @State private var section: String = "Extra"

    var filtered: [Exercise] {
        guard !search.isEmpty else { return allExercises }
        return allExercises.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Section (e.g. Extra)", text: $section)
                }
                Section("Exercises") {
                    ForEach(filtered) { ex in
                        Button {
                            store.addExercise(to: session, exercise: ex, section: section)
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: ex.category.symbol).foregroundStyle(Theme.lavenderDeep)
                                VStack(alignment: .leading) {
                                    Text(ex.name).foregroundStyle(.primary)
                                    Text(ex.category.rawValue)
                                        .font(.bloomCaption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if ex.isRecommended {
                                    Image(systemName: "star.fill").foregroundStyle(Theme.peach)
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $search)
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
        }
    }
}

// MARK: - Cardio timer

struct CardioTimerSheet: View {
    let session: WorkoutSession
    let store: WorkoutSessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var machine: String = "Treadmill"
    @State private var kind: String = "warm-up"
    @State private var intensity: String = "moderate"

    @State private var seconds: Int = 0
    @State private var running = false
    @State private var timer: Timer?

    let machines = ["Treadmill","Elliptical","Stairmaster","Rowing machine","Cycling","Jump rope","Battle ropes","Walking"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 16)
                    Circle()
                        .trim(from: 0, to: min(Double(seconds) / 1800.0, 1))
                        .stroke(Theme.primaryGradient,
                                style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 4) {
                        Text(format(seconds))
                            .font(.system(size: 50, weight: .bold, design: .rounded))
                        Text("\(machine)").font(.bloomCaption).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 240, height: 240)
                .padding(.top, 16)

                HStack(spacing: 14) {
                    Button {
                        running.toggle()
                        if running { startTimer() } else { stopTimer() }
                    } label: {
                        Image(systemName: running ? "pause.fill" : "play.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 60, height: 60)
                            .background(Circle().fill(Theme.primaryGradient))
                    }
                    Button {
                        seconds = 0
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.title3)
                            .foregroundStyle(Theme.lavenderDeep)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(Theme.lavenderDeep.opacity(0.15)))
                    }
                }

                Form {
                    Picker("Machine", selection: $machine) {
                        ForEach(machines, id: \.self) { Text($0) }
                    }
                    Picker("Kind", selection: $kind) {
                        Text("Warm-up").tag("warm-up")
                        Text("Main").tag("main")
                        Text("Cool-down").tag("cool-down")
                    }
                    Picker("Intensity", selection: $intensity) {
                        Text("Light").tag("light")
                        Text("Moderate").tag("moderate")
                        Text("Intervals").tag("intervals")
                    }
                }
                .frame(maxHeight: 240)
            }
            .navigationTitle("Cardio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { stopTimer(); dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        stopTimer()
                        let mins = max(1, seconds / 60)
                        store.addCardio(to: session, machine: machine, durationMinutes: mins,
                                        intensity: intensity, kind: kind)
                        dismiss()
                    }
                }
            }
        }
    }

    func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            seconds += 1
        }
    }
    func stopTimer() { timer?.invalidate(); timer = nil; running = false }

    func format(_ s: Int) -> String {
        String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: - Completion overlay

struct CompletionOverlay: View {
    @State private var scale: CGFloat = 0.6
    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "sparkles")
                    .font(.system(size: 60))
                    .foregroundStyle(Theme.primaryGradient)
                Text("Workout complete!")
                    .font(.bloomTitle)
                    .foregroundStyle(.white)
                Text("Proud of you 💖")
                    .font(.bloomBody).foregroundStyle(.white.opacity(0.9))
            }
            .padding(40)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .scaleEffect(scale)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) { scale = 1 }
        }
    }
}
