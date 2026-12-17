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
    // Opaque near-black shell with soft, dark clay surfaces.
    static let background = Color(hex: 0x0C0C0E)
    static let card = Color(hex: 0x1E1E22)
    static let clayCard = card
    static let clayDeep = Color(hex: 0x161619)
    static let inset = Color(hex: 0x101013)
    static let clayInset = inset
    static let raised = Color(hex: 0x29292F)
    static let clayRaised = raised
    static let clayButton = Color(hex: 0x26262B)
    static let clayHover = Color(hex: 0x313138)

    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xABABB5)
    static let textTertiary = Color(hex: 0x74747F)

    static let accent = Color(hex: 0xD4FF4F)
    static let complete = Color(hex: 0xD4FF4F)
    static let incomplete = Color(hex: 0xE8553A)
    static let lazyFellow = Color(hex: 0xFFB84D)
    static let unmarked = Color(hex: 0x303036)
    static let future = Color(hex: 0x202024)
    static let selection = Color(hex: 0xF5F5F7)
    static let warning = Color(hex: 0xFF9F5A)
    static let border = Color.white.opacity(0.12)

    static let backgroundGradient = RadialGradient(
        colors: [Color(hex: 0x1C1C21).opacity(0.9), Color.clear],
        center: .topLeading,
        startRadius: 10,
        endRadius: 500
    )

    static func color(for mark: DayMark?) -> Color {
        switch mark {
        case .complete:
            return complete
        case .incomplete:
            return incomplete
        case .lazyFellow:
            return lazyFellow
        case nil:
            return unmarked
        }
    }

    static func textColor(for mark: DayMark?) -> Color {
        mark == nil ? textPrimary : .black
    }
}

// MARK: - Clay surfaces

private struct IOSClaySurface<S: InsettableShape>: View {
    let shape: S
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    var body: some View {
        shape
            .fill(
                fill
                    .shadow(
                        .inner(
                            color: Color.white.opacity(raised ? 0.16 : 0.08),
                            radius: raised ? 2.2 : 1.2,
                            x: -1.2,
                            y: -1.2
                        )
                    )
                    .shadow(
                        .inner(
                            color: Color.black.opacity(raised ? 0.42 : 0.25),
                            radius: raised ? 4.5 : 2.5,
                            x: 1.8,
                            y: 2.4
                        )
                    )
            )
            .overlay {
                shape.fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(raised ? 0.13 : 0.06),
                            Color.white.opacity(0.015),
                            Color.black.opacity(raised ? 0.16 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(raised ? 0.24 : 0.12),
                            Color.white.opacity(0.04),
                            Color.black.opacity(raised ? 0.42 : 0.20)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
            }
            .shadow(
                color: Color.black.opacity(raised ? 0.55 : 0.30),
                radius: (raised ? 10 : 4) * shadowScale,
                x: (raised ? 5 : 1.5) * shadowScale,
                y: (raised ? 7 : 2.5) * shadowScale
            )
    }
}

private struct IOSInsetModifier: ViewModifier {
    let cornerRadius: CGFloat
    let fill: Color

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content.background {
            shape
                .fill(fill)
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [Color.black.opacity(0.35), Color.white.opacity(0.035)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.black.opacity(0.55), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                }
        }
    }
}

private struct IOSClayCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            IOSClaySurface(
                shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

private struct IOSClayPillModifier: ViewModifier {
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            IOSClaySurface(
                shape: Capsule(style: .continuous),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

private struct IOSClayCircleModifier: ViewModifier {
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            IOSClaySurface(
                shape: Circle(),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

struct IOSPressStyle: ButtonStyle {
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .brightness(configuration.isPressed ? -0.035 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

extension View {
    func iosClayCard(
        cornerRadius: CGFloat = 26,
        fill: Color = IOSTheme.clayCard,
        raised: Bool = true,
        shadowScale: CGFloat = 1
    ) -> some View {
        modifier(
            IOSClayCardModifier(
                cornerRadius: cornerRadius,
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        )
    }

    func iosClayPill(
        fill: Color = IOSTheme.clayRaised,
        raised: Bool = true,
        shadowScale: CGFloat = 0.38
    ) -> some View {
        modifier(IOSClayPillModifier(fill: fill, raised: raised, shadowScale: shadowScale))
    }

    func iosClayCircle(
        fill: Color = IOSTheme.clayRaised,
        raised: Bool = true,
        shadowScale: CGFloat = 0.36
    ) -> some View {
        modifier(IOSClayCircleModifier(fill: fill, raised: raised, shadowScale: shadowScale))
    }

    func iosClayInset(cornerRadius: CGFloat = 14, fill: Color = IOSTheme.clayInset) -> some View {
        modifier(IOSInsetModifier(cornerRadius: cornerRadius, fill: fill))
    }
}
