import SwiftUI
import SwiftData

struct WorkoutPlansView: View {
    @Query(sort: \WorkoutDay.orderIndex) private var days: [WorkoutDay]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Your weekly system")
                        .font(.bloomTitleSmall)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)

                    ForEach(days) { day in
                        NavigationLink {
                            WorkoutDetailView(day: day)
                        } label: {
                            dayCard(day)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Plans")
        }
    }

    func dayCard(_ day: WorkoutDay) -> some View {
        let color = Theme.dayColor(for: day.dayNumber)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("DAY \(day.dayNumber)")
                        .font(.bloomLabel).foregroundStyle(color)
                    Text(day.kind.rawValue).font(.bloomTitleSmall)
                    Text(day.subtitle)
                        .font(.bloomCaption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ZStack {
                    Circle().fill(color.opacity(0.2))
                        .frame(width: 50, height: 50)
                    Image(systemName: day.kind.isRest ? "moon.zzz.fill" : (day.kind.isFun ? "sparkles" : "figure.run"))
                        .font(.title3)
                        .foregroundStyle(color)
                }
            }
            if !day.targets.isEmpty {
                HStack(spacing: 6) {
                    ForEach(day.targets.prefix(4), id: \.self) { Tag(text: $0) }
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                .stroke(color.opacity(0.4), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

#Preview {
    WorkoutPlansView()
        .modelContainer(AppContainer.makeContainer(inMemory: true))
}
