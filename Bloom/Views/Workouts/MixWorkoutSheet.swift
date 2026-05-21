import SwiftUI
import SwiftData

struct MixWorkoutSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var preset = MixWorkoutBuilder.Preset()
    @State private var createdSession: WorkoutSession?

    /// Caller binds this to present the active workout after we close.
    var onStart: (WorkoutSession) -> Void

    private var totalMoves: Int {
        var n = preset.lowerCount + preset.upperCount
        if preset.includeCore { n += preset.coreCount }
        if preset.includeWarmup { n += 1 }
        if preset.includeCooldown { n += 1 }
        return n
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        ZStack {
                            Circle().fill(Theme.mixColor.opacity(0.15)).frame(width: 44, height: 44)
                            Image(systemName: "sparkles")
                                .foregroundStyle(Theme.mixColor)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mix Workout").font(.bloomHeadline)
                            Text("A fun full-body session, in the right order.")
                                .font(.bloomCaption).foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(Color(.tertiarySystemFill).opacity(0.4))
                }

                Section("Lower body") {
                    Stepper("\(preset.lowerCount) move\(preset.lowerCount == 1 ? "" : "s")",
                            value: $preset.lowerCount, in: 0...MixWorkoutBuilder.lowerOrder.count)
                }

                Section("Upper body") {
                    Stepper("\(preset.upperCount) move\(preset.upperCount == 1 ? "" : "s")",
                            value: $preset.upperCount, in: 0...MixWorkoutBuilder.upperOrder.count)
                }

                Section("Core") {
                    Toggle("Include core", isOn: $preset.includeCore)
                    if preset.includeCore {
                        Stepper("\(preset.coreCount) move\(preset.coreCount == 1 ? "" : "s")",
                                value: $preset.coreCount, in: 1...MixWorkoutBuilder.coreOrder.count)
                    }
                }

                Section("Cardio") {
                    Toggle("Warm-up (10 min rowing)", isOn: $preset.includeWarmup)
                    Toggle("Cool-down (10 min walk)", isOn: $preset.includeCooldown)
                }

                Section {
                    previewList
                } header: {
                    Text("Preview · \(totalMoves) moves")
                } footer: {
                    Text("Exercises alternate Lower ↔ Upper for cardio benefit. Picked from your recommended list — same as the rest of P'sGym!")
                }

                Section {
                    Button {
                        let store = WorkoutSessionStore(context: context)
                        let session = store.startMixSession(preset: preset)
                        onStart(session)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Start Mix Workout").bold()
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .foregroundStyle(.white)
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity)
                    }
                    .listRowBackground(Theme.mixGradient)
                }
            }
            .navigationTitle("Mix Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder private var previewList: some View {
        let items = MixWorkoutBuilder.build(preset: preset, context: context)
        ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
            HStack(spacing: 12) {
                Text(String(format: "%02d", idx + 1))
                    .font(.bloomLabel).foregroundStyle(.secondary).frame(width: 24, alignment: .leading)
                Circle()
                    .fill(sectionColor(item.section))
                    .frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(.bloomBody)
                    Text(item.section).font(.bloomCaption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(item.sets)×\(item.reps == 0 ? "min" : String(item.reps))")
                    .font(.bloomLabel).foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
        }
    }

    private func sectionColor(_ name: String) -> Color {
        switch name {
        case "Lower Body":  return Theme.blushDeep
        case "Upper Body":  return Theme.lavenderDeep
        case "Core":        return Theme.sage
        case "Warm-up", "Cool-down": return Theme.peach
        default:            return .secondary
        }
    }
}
