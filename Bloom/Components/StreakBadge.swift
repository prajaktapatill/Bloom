import SwiftUI

struct StreakBadge: View {
    let streak: Int
    var compact: Bool = false

    var emoji: String {
        switch streak {
        case 0: return "💪"
        case 1...2: return "🌱"
        case 3...6: return "🔥"
        case 7...20: return "✨"
        default: return "👑"
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(emoji).font(.system(size: compact ? 16 : 22))
            Text("\(streak)")
                .font(.system(size: compact ? 16 : 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            if !compact {
                Text(streak == 1 ? "day" : "days")
                    .font(.bloomCaption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var color: Color = Theme.lavenderDeep
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let icon {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.system(size: 14, weight: .semibold))
            }
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.bloomCaption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bloomCard()
    }
}
