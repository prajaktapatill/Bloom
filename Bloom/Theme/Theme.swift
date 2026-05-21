import SwiftUI

enum Theme {
    // Brand palette — soft, feminine, calming
    static let blush       = Color(hex: "#F5C9D6")
    static let blushDeep   = Color(hex: "#E8A4B8")
    static let lavender    = Color(hex: "#C9B6E4")
    static let lavenderDeep = Color(hex: "#A78BCF")
    static let peach       = Color(hex: "#F8C9A4")
    static let sage        = Color(hex: "#B8D4C0")
    static let cream       = Color(hex: "#FBF5EE")
    static let charcoal    = Color(hex: "#2C2A2E")
    static let mistyRose   = Color(hex: "#FFE9EE")
    static let dustyMauve  = Color(hex: "#D4B5C1")

    // Accents per day
    static let dayColors: [Color] = [
        Color(hex: "#E8A4B8"),  // Day 1 — Lower A — blush rose
        Color(hex: "#C9B6E4"),  // Day 2 — Upper A — lavender
        Color(hex: "#F8C9A4"),  // Day 3 — Athletic — peach
        Color(hex: "#B8D4C0"),  // Day 4 — Lower B — sage
        Color(hex: "#A4C8E0"),  // Day 5 — Upper B — soft blue
        Color(hex: "#F5D584"),  // Day 6 — Fun — soft gold (legacy)
        Color(hex: "#D4D4D8"),  // Day 7 — Rest — neutral
        Color(hex: "#E89B7C"),  // Day 8 — Mix Workout — warm coral
    ]

    /// Color for Mix Workout sessions
    static let mixColor = Color(hex: "#E89B7C")

    static func dayColor(for dayNumber: Int) -> Color {
        let i = max(1, min(dayColors.count, dayNumber)) - 1
        return dayColors[i]
    }

    // Gradients
    static let primaryGradient = LinearGradient(
        colors: [blushDeep, lavenderDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let mixGradient = LinearGradient(
        colors: [mixColor, blushDeep, lavenderDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let softGradient = LinearGradient(
        colors: [blush.opacity(0.3), lavender.opacity(0.3)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func dayGradient(_ dayNumber: Int) -> LinearGradient {
        let c = dayColor(for: dayNumber)
        return LinearGradient(
            colors: [c.opacity(0.6), c.opacity(0.25)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // Semantic
    static let cardCornerRadius: CGFloat = 20
    static let smallCornerRadius: CGFloat = 14
    static let cardPadding: CGFloat = 16
}

// MARK: - Color hex helper

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r = Double((v >> 16) & 0xFF) / 255
        let g = Double((v >> 8) & 0xFF) / 255
        let b = Double(v & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }

    var hexString: String {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r*255), Int(g*255), Int(b*255))
    }
}

// MARK: - Typography

extension Font {
    static let bloomDisplay     = Font.system(size: 34, weight: .bold, design: .rounded)
    static let bloomTitle       = Font.system(size: 26, weight: .bold, design: .rounded)
    static let bloomTitleSmall  = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let bloomHeadline    = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let bloomBody        = Font.system(size: 15, weight: .regular, design: .rounded)
    static let bloomCaption     = Font.system(size: 13, weight: .regular, design: .rounded)
    static let bloomLabel       = Font.system(size: 11, weight: .semibold, design: .rounded)
}

// MARK: - View helpers

struct CardStyle: ViewModifier {
    var padding: CGFloat = Theme.cardPadding

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                    .stroke(Color.primary.opacity(0.04), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

extension View {
    func bloomCard(padding: CGFloat = Theme.cardPadding) -> some View {
        modifier(CardStyle(padding: padding))
    }

    func bloomShadow() -> some View {
        shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
    }
}
