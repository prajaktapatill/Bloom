import SwiftUI
import SwiftData

struct NotesMoodView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MoodEntry.date, order: .reverse) private var entries: [MoodEntry]
    @State private var mood: MoodLevel = .good
    @State private var energy: EnergyLevel = .medium
    @State private var note: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    todayEntryCard
                    historyCard
                }
                .padding()
            }
            .navigationTitle("Mood & Notes")
            .background(
                LinearGradient(colors: [Theme.mistyRose.opacity(0.3), Color(.systemBackground)],
                               startPoint: .top, endPoint: .center).ignoresSafeArea()
            )
        }
    }

    var todayEntryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("How do you feel?")
            HStack {
                ForEach(MoodLevel.allCases) { m in
                    Button { mood = m } label: {
                        Text(m.emoji)
                            .font(.system(size: 32))
                            .padding(8)
                            .background(
                                Circle().fill(mood == m ? Theme.blushDeep.opacity(0.2) : Color.clear)
                            )
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            HStack(spacing: 8) {
                ForEach(EnergyLevel.allCases) { e in
                    Button { energy = e } label: {
                        Text(e.label)
                            .font(.bloomLabel)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(
                                Capsule().fill(energy == e ? Theme.lavenderDeep.opacity(0.25) : Color(.tertiarySystemFill))
                            )
                            .foregroundStyle(energy == e ? Theme.lavenderDeep : .secondary)
                    }
                }
            }
            TextField("Anything to remember? (Optional)", text: $note, axis: .vertical)
                .lineLimit(3...5)
                .padding(10)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            PrimaryButton(title: "Save entry") { save() }
        }
        .bloomCard()
    }

    var historyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("Recent")
            if entries.isEmpty {
                Text("No mood entries yet. Save one above.")
                    .font(.bloomCaption).foregroundStyle(.secondary)
            } else {
                ForEach(entries.prefix(15)) { e in
                    HStack {
                        Text(e.mood.emoji).font(.title2)
                        VStack(alignment: .leading) {
                            Text(e.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.bloomCaption).foregroundStyle(.secondary)
                            if !e.note.isEmpty {
                                Text(e.note).font(.bloomBody)
                            }
                        }
                        Spacer()
                        Text(e.energy.label)
                            .font(.bloomLabel)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Color(.tertiarySystemFill)))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    if e.id != entries.prefix(15).last?.id { Divider() }
                }
            }
        }
        .bloomCard()
    }

    func save() {
        let e = MoodEntry(mood: mood, energy: energy, note: note)
        context.insert(e)
        try? context.save()
        note = ""
    }
}
