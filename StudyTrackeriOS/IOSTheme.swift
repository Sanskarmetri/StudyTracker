import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum IOSTheme {
    static let background = Color(hex: 0x0C0C0E)
    static let card = Color(hex: 0x1E1E22)
    static let inset = Color(hex: 0x101013)
    static let raised = Color(hex: 0x29292F)
    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xABABB5)
    static let textTertiary = Color(hex: 0x74747F)
    static let accent = Color(hex: 0xD4FF4F)
    static let warning = Color(hex: 0xFF9F5A)
    static let border = Color.white.opacity(0.12)

    static let backgroundGradient = RadialGradient(
        colors: [Color(hex: 0x1C1C21).opacity(0.9), Color.clear],
        center: .topLeading,
        startRadius: 10,
        endRadius: 500
    )
}

struct IOSClayCard: ViewModifier {
    var raised = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(raised ? IOSTheme.raised : IOSTheme.card)
                    .overlay {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(IOSTheme.border, lineWidth: 1)
                    }
                    .shadow(color: .white.opacity(0.04), radius: 2, x: -1, y: -1)
                    .shadow(color: .black.opacity(0.45), radius: 12, x: 6, y: 8)
            )
    }
}

extension View {
    func iosClayCard(raised: Bool = false) -> some View {
        modifier(IOSClayCard(raised: raised))
    }
}
