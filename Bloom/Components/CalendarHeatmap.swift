import SwiftUI

struct CalendarHeatmapView: View {
    let month: Date
    let activeDates: Set<String>             // "yyyy-MM-dd"
    let dayColors: [String: Color]            // optional per-day color
    var onSelect: (Date) -> Void = { _ in }

    private var calendar: Calendar { .current }
    private static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private var days: [Date?] {
        let comps = calendar.dateComponents([.year, .month], from: month)
        guard let first = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: first)
        else { return [] }
        let weekday = calendar.component(.weekday, from: first)
        // Make Monday-first
        let leading = (weekday + 5) % 7
        var arr: [Date?] = Array(repeating: nil, count: leading)
        for d in range {
            arr.append(calendar.date(byAdding: .day, value: d - 1, to: first))
        }
        return arr
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach(["M","T","W","T","F","S","S"], id: \.self) { d in
                    Text(d)
                        .font(.bloomLabel)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(0..<days.count, id: \.self) { idx in
                    if let date = days[idx] {
                        let key = Self.dayKeyFormatter.string(from: date)
                        let active = activeDates.contains(key)
                        let isToday = calendar.isDateInToday(date)
                        let color = dayColors[key] ?? Theme.lavenderDeep
                        Button {
                            onSelect(date)
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(active ? color : Color.clear)
                                if !active && isToday {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(Theme.lavenderDeep, lineWidth: 1.5)
                                }
                                Text("\(calendar.component(.day, from: date))")
                                    .font(.system(size: 13, weight: active ? .bold : .regular, design: .rounded))
                                    .foregroundStyle(active ? .white : .primary)
                            }
                            .aspectRatio(1, contentMode: .fit)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }
}
