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

/// Colors and fonts from the princess vanity mockup.
enum Theme {
    static let wall = Color(hex: 0xFBE3EE)
    static let wallDot = Color(hex: 0xF6C9DD)
    static let ink = Color(hex: 0x5B1840)
    static let plum = Color(hex: 0x8A2A62)
    static let berry = Color(hex: 0xC2477F)
    static let pinkLine = Color(hex: 0xF2A9C9)
    static let cream = Color(hex: 0xFFF7FB)
    static let blushTray = Color(hex: 0xFCE7F1)
    static let gold = Color(hex: 0xE7B640)
    static let goldDark = Color(hex: 0xB9851C)
    static let goldShadow = Color(hex: 0xC79A2E)
    static let goldLight = Color(hex: 0xFFF1C4)
    static let bulb = Color(hex: 0xFFF6D6)
    static let bulbGlow = Color(hex: 0xFFD66B)
    static let glass = Color(hex: 0xEDE4FA)
    static let water = Color(hex: 0x5B9BD5)
    static let gemPink = Color(hex: 0xE85A9B)
    static let gemBlue = Color(hex: 0x7FC8E8)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// One makeup color, like "Bubblegum" lipstick.
struct Shade: Identifiable, Equatable {
    let name: String
    let hex: UInt32
    var shimmer = false

    var id: String { name }
    var color: Color { Color(hex: hex) }
}

enum Palette {
    static let eyeshadows: [Shade] = [
        Shade(name: "Pink Lemonade", hex: 0xF7A1C4),
        Shade(name: "Lilac Dream", hex: 0xC9A0E8),
        Shade(name: "Ocean Glitter", hex: 0x7FC8E8, shimmer: true),
        Shade(name: "Mint Magic", hex: 0x9EE0C0),
        Shade(name: "Sunshine", hex: 0xFFD66B),
        Shade(name: "Peach Fizz", hex: 0xFFB38A),
        Shade(name: "Unicorn", hex: 0xE58FE0, shimmer: true),
        Shade(name: "Berry", hex: 0xC2477F),
        Shade(name: "Starlight", hex: 0xF3E7FF, shimmer: true),
        Shade(name: "Royal Blue", hex: 0x6C8CE8)
    ]

    static let lipsticks: [Shade] = [
        Shade(name: "Bubblegum", hex: 0xFF6FA8),
        Shade(name: "Rose", hex: 0xE0457B),
        Shade(name: "Cherry", hex: 0xD7263D),
        Shade(name: "Coral", hex: 0xFF7F66),
        Shade(name: "Grape", hex: 0x9B4DCA),
        Shade(name: "Sparkle", hex: 0xF6B8D0, shimmer: true)
    ]

    static let blushes: [Shade] = [
        Shade(name: "Rosy", hex: 0xF48FB1),
        Shade(name: "Peachy", hex: 0xFFAB91)
    ]

    static let glitterColors: [Color] = [
        .white, Color(hex: 0xFFD66B), Color(hex: 0xFF9CC7), Color(hex: 0x9FDCF5), Color(hex: 0xE2C6FF)
    ]
}

/// The pink polka-dot wallpaper behind the vanity.
struct PolkaDotWall: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.wall))
            let step: CGFloat = 28
            var row = 0
            var y: CGFloat = 0
            while y < size.height + step {
                var x: CGFloat = row % 2 == 0 ? 0 : step / 2
                while x < size.width + step {
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)),
                             with: .color(Theme.wallDot))
                    x += step
                }
                y += step / 2
                row += 1
            }
        }
    }
}
