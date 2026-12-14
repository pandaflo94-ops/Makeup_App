import SwiftUI

// MARK: - Button styles

/// Big round pill buttons, like "Wash face" and "Take a photo".
struct PillButtonStyle: ButtonStyle {
    var fill: Color = .white
    var text: Color = Theme.ink
    var border: Color = Theme.pinkLine
    var shadow: Color = .clear
    var fontSize: CGFloat = 18

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(fontSize))
            .foregroundColor(text)
            .padding(.horizontal, 18)
            .frame(minHeight: 46)
            .background(Capsule().fill(fill))
            .overlay(Capsule().strokeBorder(border, lineWidth: 3))
            .background(Capsule().fill(shadow).offset(y: 4))
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

/// Makes any tappable thing squish a little when pressed.
struct SquishStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

// MARK: - Little drawings

/// Draws in a fixed-size box of units, scaled to fit the view.
struct UnitCanvas: View {
    let width: CGFloat
    let height: CGFloat
    let draw: (inout GraphicsContext) -> Void

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width / width, size.height / height)
            ctx.translateBy(x: (size.width - width * s) / 2, y: (size.height - height * s) / 2)
            ctx.scaleBy(x: s, y: s)
            draw(&ctx)
        }
        .accessibilityHidden(true)
    }
}

struct LipstickIcon: View {
    let color: Color

    var body: some View {
        UnitCanvas(width: 30, height: 70) { ctx in
            var bullet = Path()
            bullet.move(to: CGPoint(x: 8, y: 26))
            bullet.addLine(to: CGPoint(x: 8, y: 10))
            bullet.addQuadCurve(to: CGPoint(x: 22, y: 6), control: CGPoint(x: 15, y: 0))
            bullet.addLine(to: CGPoint(x: 22, y: 26))
            bullet.closeSubpath()
            ctx.fill(bullet, with: .color(color))
            ctx.fill(Path(roundedRect: CGRect(x: 6, y: 24, width: 18, height: 10), cornerRadius: 2), with: .color(Theme.gold))
            ctx.fill(Path(roundedRect: CGRect(x: 4, y: 34, width: 22, height: 34), cornerRadius: 4), with: .color(Theme.pinkLine))
            ctx.fill(Path(CGRect(x: 4, y: 44, width: 22, height: 4)), with: .color(Theme.gold))
        }
    }
}

struct BrushIcon: View {
    let brush: Brush

    var body: some View {
        UnitCanvas(width: 40, height: 76) { ctx in
            switch brush {
            case .lip:
                ctx.fill(Path(roundedRect: CGRect(x: 16, y: 30, width: 8, height: 44), cornerRadius: 4), with: .color(Theme.berry))
                ctx.fill(Path(roundedRect: CGRect(x: 15, y: 22, width: 10, height: 10), cornerRadius: 2), with: .color(Theme.gold))
                var tip = Path()
                tip.move(to: CGPoint(x: 16, y: 22))
                tip.addLine(to: CGPoint(x: 16, y: 8))
                tip.addQuadCurve(to: CGPoint(x: 24, y: 8), control: CGPoint(x: 20, y: 0))
                tip.addLine(to: CGPoint(x: 24, y: 22))
                tip.closeSubpath()
                ctx.fill(tip, with: .color(Color(hex: 0xFF6FA8)))
            case .blush:
                ctx.fill(Path(roundedRect: CGRect(x: 16, y: 36, width: 8, height: 38), cornerRadius: 4), with: .color(Color(hex: 0xC9A0E8)))
                ctx.fill(Path(roundedRect: CGRect(x: 14, y: 28, width: 12, height: 10), cornerRadius: 2), with: .color(Theme.gold))
                ctx.fill(Path(ellipseIn: CGRect(x: 5, y: 1, width: 30, height: 30)), with: .color(Color(hex: 0xF7C6DA)))
            case .eye:
                ctx.fill(Path(roundedRect: CGRect(x: 17, y: 34, width: 6, height: 40), cornerRadius: 3), with: .color(Theme.gemBlue))
                ctx.fill(Path(roundedRect: CGRect(x: 15, y: 26, width: 10, height: 10), cornerRadius: 2), with: .color(Theme.gold))
                var tip = Path()
                tip.move(to: CGPoint(x: 14, y: 26))
                tip.addLine(to: CGPoint(x: 14, y: 14))
                tip.addQuadCurve(to: CGPoint(x: 26, y: 14), control: CGPoint(x: 20, y: 4))
                tip.addLine(to: CGPoint(x: 26, y: 26))
                tip.closeSubpath()
                ctx.fill(tip, with: .color(Color(hex: 0xF3E7FF)))
                ctx.stroke(tip, with: .color(Color(hex: 0xC9A0E8)), lineWidth: 1.5)
            case .glitter:
                ctx.fill(Path(roundedRect: CGRect(x: 16, y: 36, width: 8, height: 38), cornerRadius: 4), with: .color(Color(hex: 0xFFD66B)))
                ctx.fill(Path(roundedRect: CGRect(x: 14, y: 28, width: 12, height: 10), cornerRadius: 2), with: .color(Theme.gold))
                var fan = Path()
                fan.move(to: CGPoint(x: 8, y: 28))
                fan.addQuadCurve(to: CGPoint(x: 32, y: 28), control: CGPoint(x: 20, y: -6))
                fan.closeSubpath()
                ctx.fill(fan, with: .color(Theme.goldLight))
                ctx.stroke(fan, with: .color(Theme.gold), lineWidth: 1.5)
                ctx.fill(Path(ellipseIn: CGRect(x: 14, y: 16, width: 4, height: 4)), with: .color(Theme.gemPink))
                ctx.fill(Path(ellipseIn: CGRect(x: 21, y: 11, width: 4, height: 4)), with: .color(Theme.gemBlue))
                ctx.fill(Path(ellipseIn: CGRect(x: 20, y: 20, width: 4, height: 4)), with: .color(Color(hex: 0xC9A0E8)))
            }
        }
    }
}

// MARK: - Makeup pieces

struct LipstickButton: View {
    let shade: Shade
    let selected: Bool
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                LipstickIcon(color: shade.color)
                    .frame(width: 30, height: compact ? 56 : 70)
                Text(shade.name)
                    .font(Theme.font(13, .medium))
                    .foregroundColor(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.vertical, 6)
            .frame(width: 70)
            .background(RoundedRectangle(cornerRadius: 14).fill(selected ? Theme.blushTray : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(selected ? Theme.berry : Color.clear, lineWidth: 3))
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("\(shade.name) lipstick")
    }
}

struct EyeshadowButton: View {
    let shade: Shade
    let selected: Bool
    var size: CGFloat = 52
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: size * 0.24)
                .fill(shade.color)
                .overlay(
                    // A little powdery shine.
                    Capsule()
                        .fill(Color.white.opacity(shade.shimmer ? 0.55 : 0.3))
                        .frame(width: size * 0.42, height: size * 0.12)
                        .rotationEffect(.degrees(-30))
                        .offset(x: -size * 0.12, y: -size * 0.16)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.24)
                        .strokeBorder(selected ? Theme.plum : Color.white, lineWidth: 3)
                )
                .frame(width: size, height: size)
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("\(shade.name) eyeshadow")
    }
}

struct BlushButton: View {
    let shade: Shade
    let selected: Bool
    var size: CGFloat = 62
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(shade.color)
                .overlay(Circle().strokeBorder(selected ? Theme.plum : Color.white, lineWidth: 3))
                .frame(width: size, height: size)
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("\(shade.name) blush")
    }
}

struct BrushButton: View {
    let brush: Brush
    let selected: Bool
    var height: CGFloat = 84
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                BrushIcon(brush: brush)
                    .frame(width: 36, height: height - 14)
                Text(brush.title)
                    .font(Theme.font(16, .medium))
                    .foregroundColor(Theme.ink)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(selected ? Theme.berry : Color.clear, lineWidth: 3))
        }
        .buttonStyle(SquishStyle())
    }
}

enum StickerKind: String, CaseIterable, Identifiable {
    case crown, stars, hearts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .crown: return "Crown"
        case .stars: return "Stars"
        case .hearts: return "Hearts"
        }
    }

    var symbol: String {
        switch self {
        case .crown: return "crown.fill"
        case .stars: return "star.fill"
        case .hearts: return "heart.fill"
        }
    }

    var color: Color {
        switch self {
        case .crown: return Theme.gold
        case .stars: return Color(hex: 0xFFD66B)
        case .hearts: return Color(hex: 0xFF6FA8)
        }
    }
}

struct StickerButton: View {
    let kind: StickerKind
    let on: Bool
    var height: CGFloat = 92
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: kind.symbol)
                    .font(.system(size: height * 0.38))
                    .foregroundColor(kind.color)
                    .shadow(color: Theme.goldDark.opacity(0.35), radius: 0, x: 0, y: 2)
                Text(kind.title)
                    .font(Theme.font(15, .medium))
                    .foregroundColor(Theme.ink)
            }
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(on ? Theme.berry : Color.clear, lineWidth: 3))
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("\(kind.title) sticker")
        .accessibilityValue(on ? "On" : "Off")
    }
}

/// A glowing vanity light bulb that gently twinkles.
struct Bulb: View {
    let index: Int
    var size: CGFloat = 24
    @State private var bright = false

    var body: some View {
        Circle()
            .fill(Theme.bulb)
            .overlay(Circle().strokeBorder(Theme.gold, lineWidth: 2))
            .frame(width: size, height: size)
            .shadow(color: Theme.bulbGlow.opacity(bright ? 0.95 : 0.55), radius: bright ? 12 : 7)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true).delay(Double(index) * 0.18)) {
                    bright = true
                }
            }
            .accessibilityHidden(true)
    }
}

struct BulbColumn: View {
    var count = 6
    var size: CGFloat = 24

    var body: some View {
        VStack {
            ForEach(0..<count, id: \.self) { i in
                Bulb(index: i, size: size)
                if i < count - 1 { Spacer(minLength: 4) }
            }
        }
        .padding(.vertical, 30)
    }
}

/// A rounded panel with a title, like the drawer and the brush cup.
struct Panel<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 10) {
            Text(title)
                .font(Theme.font(16))
                .foregroundColor(Theme.ink)
            content
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 24).fill(Theme.cream))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Theme.pinkLine, lineWidth: 3))
    }
}
