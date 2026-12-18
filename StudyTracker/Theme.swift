import SwiftUI
import Accessibility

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

enum StudyLayoutMode: Equatable {
    case compact
    case standard
    case wide

    var isCompact: Bool { self == .compact }
}

enum Theme {
    // Opaque near-black shell with soft, dark clay surfaces.
    static let background = Color(hex: 0x0C0C0E)
    static let sidebar = Color(hex: 0x151518)
    static let clayCard = Color(hex: 0x1E1E22)
    static let clayDeep = Color(hex: 0x161619)
    static let clayRaised = Color(hex: 0x29292F)
    static let clayButton = Color(hex: 0x26262B)
    static let clayInset = Color(hex: 0x101013)
    static let clayHover = Color(hex: 0x313138)
    static let claySelected = Color(hex: 0x2C3420)
    static let claySelectedHover = Color(hex: 0x333C25)

    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xABABB5)
    static let textTertiary = Color(hex: 0x9A9AA5)

    static let accent = Color(hex: 0xD4FF4F)
    static let complete = Color(hex: 0xD4FF4F)
    static let incomplete = Color(hex: 0xE8553A)
    static let lazyFellow = Color(hex: 0xFFB84D)
    static let unmarked = Color(hex: 0x303036)
    static let future = Color(hex: 0x202024)
    static let selection = Color(hex: 0xF5F5F7)
    static let warning = Color(hex: 0xFF9F5A)

    // High-contrast dual focus ring: the dark edge separates it from lime fills,
    // and the light edge separates it from dark clay surfaces.
    static let focusRingOuter = Color(hex: 0x0C0C0E)
    static let focusRingInner = Color(hex: 0xF5F5F7)

    // Explicit disabled tokens keep controls readable without blanket opacity.
    static let disabledSurface = Color(hex: 0x1D1D21)
    static let disabledContent = Color(hex: 0x8E8E99)
    static let disabledAccent = Color(hex: 0x708336)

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

    static func layoutMode(for detailWidth: CGFloat) -> StudyLayoutMode {
        if detailWidth < 820 { return .compact }
        if detailWidth >= 1100 { return .wide }
        return .standard
    }
}

/// Opaque near-black app background with very soft ambient depth. No wallpaper
/// sampling or backdrop blur is used.
struct AppBackground: View {
    var body: some View {
        ZStack {
            Theme.background
            RadialGradient(
                colors: [Color(hex: 0x1C1C21).opacity(0.85), Color.clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 640
            )
            RadialGradient(
                colors: [Color(hex: 0x151519).opacity(0.85), Color.clear],
                center: .bottomTrailing,
                startRadius: 30,
                endRadius: 700
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Clay surface

private struct ClaySurface<S: InsettableShape>: View {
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
                radius: (raised ? 14 : 5) * shadowScale,
                x: (raised ? 8 : 2) * shadowScale,
                y: (raised ? 10 : 3) * shadowScale
            )
            .shadow(
                color: Color.white.opacity(raised ? 0.035 : 0.02),
                radius: 4 * shadowScale,
                x: -2 * shadowScale,
                y: -2 * shadowScale
            )
    }
}

/// Recessed dark clay for inputs and wells.
private struct ClayInsetModifier: ViewModifier {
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

private struct ClayCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            ClaySurface(
                shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

private struct ClayPillModifier: ViewModifier {
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            ClaySurface(
                shape: Capsule(style: .continuous),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

private struct ClayCircleModifier: ViewModifier {
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            ClaySurface(
                shape: Circle(),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

private struct ClayRoundedRectModifier: ViewModifier {
    let cornerRadius: CGFloat
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    func body(content: Content) -> some View {
        content.background {
            ClaySurface(
                shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

enum ClayFocusShape: Equatable {
    case rounded(CGFloat)
    case capsule
    case circle
}

private struct ClayFocusRingShape<S: InsettableShape>: View {
    let shape: S

    var body: some View {
        shape
            .strokeBorder(Theme.focusRingOuter, lineWidth: 4)
            .overlay {
                shape.strokeBorder(Theme.focusRingInner, lineWidth: 2)
            }
            .allowsHitTesting(false)
    }
}

struct ClayFocusRing: View {
    let shape: ClayFocusShape

    @ViewBuilder
    var body: some View {
        switch shape {
        case .rounded(let cornerRadius):
            ClayFocusRingShape(shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        case .capsule:
            ClayFocusRingShape(shape: Capsule(style: .continuous))
        case .circle:
            ClayFocusRingShape(shape: Circle())
        }
    }
}

struct ClayPressStyle: ButtonStyle {
    var scale: CGFloat = 0.95
    var focusShape: ClayFocusShape = .rounded(12)

    func makeBody(configuration: Configuration) -> some View {
        ClayPressStyleBody(configuration: configuration, scale: scale, focusShape: focusShape)
    }
}

private struct ClayPressStyleBody: View {
    let configuration: ButtonStyleConfiguration
    let scale: CGFloat
    let focusShape: ClayFocusShape

    @Environment(\.isFocused) private var isFocused
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    private var isPressed: Bool {
        isEnabled && configuration.isPressed
    }

    private var isHovered: Bool {
        isEnabled && isHovering && !configuration.isPressed
    }

    var body: some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (isPressed ? scale : (isHovered ? 1.015 : 1)))
            .brightness(isPressed ? -0.035 : (isHovered ? 0.025 : 0))
            .overlay {
                if isFocused {
                    ClayFocusRing(shape: focusShape)
                        .padding(-3)
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.72), value: isPressed)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isHovered)
            .onHover { hovering in
                isHovering = hovering
            }
    }
}

enum StudyAccessibilityAnnouncement {
    static func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }
}

extension View {
    func clayCard(
        cornerRadius: CGFloat = 22,
        fill: Color = Theme.clayCard,
        raised: Bool = true,
        shadowScale: CGFloat = 1
    ) -> some View {
        modifier(
            ClayCardModifier(
                cornerRadius: cornerRadius,
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        )
    }

    func clayPill(
        fill: Color = Theme.clayRaised,
        raised: Bool = true,
        shadowScale: CGFloat = 0.42
    ) -> some View {
        modifier(ClayPillModifier(fill: fill, raised: raised, shadowScale: shadowScale))
    }

    func clayCircle(
        fill: Color = Theme.clayRaised,
        raised: Bool = true,
        shadowScale: CGFloat = 0.38
    ) -> some View {
        modifier(ClayCircleModifier(fill: fill, raised: raised, shadowScale: shadowScale))
    }

    func clayRoundedRect(
        cornerRadius: CGFloat = 16,
        fill: Color = Theme.clayCard,
        raised: Bool = true,
        shadowScale: CGFloat = 0.35
    ) -> some View {
        modifier(
            ClayRoundedRectModifier(
                cornerRadius: cornerRadius,
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        )
    }

    func clayInset(cornerRadius: CGFloat = 12, fill: Color = Theme.clayInset) -> some View {
        modifier(ClayInsetModifier(cornerRadius: cornerRadius, fill: fill))
    }
}
