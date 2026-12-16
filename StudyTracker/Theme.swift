import SwiftUI

enum Theme {
    static let accent = Color(red: 0.36, green: 0.33, blue: 0.95)
    static let accentSecondary = Color(red: 0.56, green: 0.38, blue: 0.96)

    static let complete = Color(red: 0.15, green: 0.67, blue: 0.39)
    static let incomplete = Color(red: 0.51, green: 0.54, blue: 0.61)
    static let lazyFellow = Color(red: 0.96, green: 0.57, blue: 0.16)

    static let subjectPalette: [Color] = [
        Color(red: 0.36, green: 0.33, blue: 0.95),
        Color(red: 0.15, green: 0.62, blue: 0.62),
        Color(red: 0.92, green: 0.45, blue: 0.35),
        Color(red: 0.80, green: 0.45, blue: 0.88),
        Color(red: 0.25, green: 0.55, blue: 0.90),
        Color(red: 0.86, green: 0.62, blue: 0.16)
    ]

    static func color(for mark: DayMark?) -> Color {
        switch mark {
        case .complete:
            return complete
        case .incomplete:
            return incomplete
        case .lazyFellow:
            return lazyFellow
        case nil:
            return Color.secondary
        }
    }

    static func subjectColor(for name: String) -> Color {
        let total = name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        let palette = subjectPalette
        guard !palette.isEmpty else { return accent }
        return palette[total % palette.count]
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            LinearGradient(
                colors: [
                    Theme.accent.opacity(0.10),
                    Color.clear,
                    Theme.accentSecondary.opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
    }
}

private struct CardBackground: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func card(cornerRadius: CGFloat = 18) -> some View {
        modifier(CardBackground(cornerRadius: cornerRadius))
    }
}
