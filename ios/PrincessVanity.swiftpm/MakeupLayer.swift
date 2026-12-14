import SwiftUI

/// Draws the makeup and stickers on top of a face. `face` must already be
/// in this view's coordinates.
struct MakeupLayer: View {
    let look: MakeupLook
    let face: FaceGeometry
    var time: Double = 0

    var body: some View {
        Canvas { ctx, _ in
            MakeupPainter.paint(&ctx, look: look, face: face, time: time)
        }
        .allowsHitTesting(false)
    }
}

enum MakeupPainter {
    static func paint(_ ctx: inout GraphicsContext, look: MakeupLook, face g: FaceGeometry, time: Double) {
        let f = FaceFrame(g)
        if let blush = look.blush { paintBlush(&ctx, f, blush) }
        if let eye = look.eye { paintEyeshadow(&ctx, f, eye, time: time) }
        if let lip = look.lip { paintLips(&ctx, g, f, lip, time: time) }
        if look.glitter { paintGlitter(&ctx, f, time: time) }
        if look.stars { paintStars(&ctx, f, time: time) }
        if look.hearts { paintHearts(&ctx, f, time: time) }
        if look.crown { paintCrown(&ctx, f) }
    }

    // MARK: Blush

    static func paintBlush(_ ctx: inout GraphicsContext, _ f: FaceFrame, _ shade: Shade) {
        let r = f.width * 0.15
        for cheek in f.cheeks {
            let rect = CGRect(x: cheek.x - r, y: cheek.y - r, width: r * 2, height: r * 2)
            ctx.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [shade.color.opacity(0.55), shade.color.opacity(0.3), shade.color.opacity(0)]),
                    center: cheek, startRadius: 0, endRadius: r))
        }
    }

    // MARK: Eyeshadow

    static func paintEyeshadow(_ ctx: inout GraphicsContext, _ f: FaceFrame, _ shade: Shade, time: Double) {
        ctx.drawLayer { layer in
            // Soft color on each eyelid, from the eye up toward the brow.
            layer.drawLayer { soft in
                soft.addFilter(.blur(radius: max(1, f.width * 0.015)))
                for i in 0..<2 {
                    let eye = f.eyes[i]
                    let c = eye.centroid
                    let b = f.brows[i].centroid
                    let eyeWidth = max(eye.extent(along: f.right), 1)
                    let lift = max(c.distance(to: b), 1)
                    let mid = c.lerp(to: b, 0.38)
                    let w = eyeWidth * 1.5
                    let h = lift * 1.15

                    var oval = soft
                    oval.translateBy(x: mid.x, y: mid.y)
                    oval.rotate(by: .radians(Double(f.angle)))
                    oval.scaleBy(x: 1, y: h / w)
                    oval.fill(
                        Path(ellipseIn: CGRect(x: -w / 2, y: -w / 2, width: w, height: w)),
                        with: .radialGradient(
                            Gradient(colors: [shade.color.opacity(0.85), shade.color.opacity(0.6), shade.color.opacity(0)]),
                            center: .zero, startRadius: 0, endRadius: w / 2))
                }
            }
            // Cut the eyes back out so the makeup never covers them.
            layer.blendMode = .destinationOut
            for eye in f.eyes {
                layer.fill(smoothClosedPath(eye), with: .color(.black))
            }
        }

        if shade.shimmer {
            for i in 0..<2 {
                let c = f.eyes[i].centroid
                let b = f.brows[i].centroid
                let eyeWidth = f.eyes[i].extent(along: f.right)
                for k in 0..<6 {
                    let n = i * 10 + k
                    let p = c.lerp(to: b, 0.25 + 0.35 * rand(n, 1))
                        + f.right * ((rand(n, 2) - 0.5) * eyeWidth * 1.2)
                    drawSparkle(&ctx, at: p, radius: f.width * (0.012 + 0.012 * rand(n, 3)),
                                color: .white, alpha: twinkle(time, phase: rand(n, 4)))
                }
            }
        }
    }

    // MARK: Lips

    static func paintLips(_ ctx: inout GraphicsContext, _ g: FaceGeometry, _ f: FaceFrame, _ shade: Shade, time: Double) {
        var lips = smoothClosedPath(g.outerLips)
        lips.addPath(smoothClosedPath(g.innerLips))

        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: max(0.8, f.width * 0.005)))
            layer.fill(lips, with: .color(shade.color.opacity(0.75)), style: FillStyle(eoFill: true))
        }

        // A little shine on the lower lip.
        let mouth = g.outerLips.centroid
        let lipWidth = g.outerLips.extent(along: f.right)
        let shine = mouth - f.up * (f.height * 0.025)
        ctx.drawLayer { layer in
            layer.translateBy(x: shine.x, y: shine.y)
            layer.rotate(by: .radians(Double(f.angle)))
            let w = lipWidth * 0.28
            layer.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -w * 0.09, width: w, height: w * 0.18)),
                       with: .color(.white.opacity(0.35)))
        }

        if shade.shimmer {
            let bounds = lips.boundingRect
            for k in 0..<18 {
                let p = CGPoint(x: bounds.minX + bounds.width * rand(k, 5),
                                y: bounds.minY + bounds.height * rand(k, 6))
                guard lips.contains(p, eoFill: true) else { continue }
                drawSparkle(&ctx, at: p, radius: f.width * 0.012,
                            color: k % 2 == 0 ? .white : Color(hex: 0xFFD66B),
                            alpha: twinkle(time, phase: rand(k, 7)))
            }
        }
    }

    // MARK: Glitter

    static func paintGlitter(_ ctx: inout GraphicsContext, _ f: FaceFrame, time: Double) {
        let colors = Palette.glitterColors
        // Over the cheekbones and the outer corners of the eyes.
        for side in 0..<2 {
            let outward: CGFloat = side == 0 ? -1 : 1
            let cheek = f.cheeks[side]
            let eye = f.eyes[side].centroid
            let anchor = eye.lerp(to: cheek, 0.45) + f.right * (outward * f.width * 0.08)
            for k in 0..<12 {
                let n = side * 40 + k
                let p = anchor
                    + f.right * ((rand(n, 8) - 0.5) * f.width * 0.28)
                    + f.up * ((rand(n, 9) - 0.5) * f.height * 0.22)
                drawSparkle(&ctx, at: p, radius: f.width * (0.014 + 0.02 * rand(n, 10)),
                            color: colors[n % colors.count], alpha: twinkle(time, phase: rand(n, 11)))
            }
        }
        // A few along the hairline.
        for k in 0..<8 {
            let p = f.point(right: (rand(k, 12) - 0.5) * 0.9, up: 0.48 + 0.12 * rand(k, 13))
            drawSparkle(&ctx, at: p, radius: f.width * (0.014 + 0.016 * rand(k, 14)),
                        color: colors[(k + 2) % colors.count], alpha: twinkle(time, phase: rand(k, 15)))
        }
    }

    // MARK: Stickers

    static func paintCrown(_ ctx: inout GraphicsContext, _ f: FaceFrame) {
        let spot = f.point(right: 0, up: 0.9)
        let size = f.width * 0.8
        drawSymbol(&ctx, "crown.fill", color: Theme.goldDark, at: spot + f.up * (-size * 0.04), size: size, angle: f.angle)
        drawSymbol(&ctx, "crown.fill", color: Theme.gold, at: spot, size: size, angle: f.angle)
        // Jewels.
        let gem = spot - f.up * (size * 0.08)
        ctx.fill(Path(ellipseIn: CGRect(x: gem.x - size * 0.06, y: gem.y - size * 0.06, width: size * 0.12, height: size * 0.12)),
                 with: .color(Theme.gemPink))
        for side: CGFloat in [-1, 1] {
            let p = gem + f.right * (side * size * 0.24) - f.up * (size * 0.02)
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - size * 0.035, y: p.y - size * 0.035, width: size * 0.07, height: size * 0.07)),
                     with: .color(Theme.gemBlue))
        }
    }

    static func paintStars(_ ctx: inout GraphicsContext, _ f: FaceFrame, time: Double) {
        let spots: [(CGFloat, CGFloat, CGFloat)] = [(-0.62, 0.32, 0.2), (0.66, 0.46, 0.15), (0.6, 0.12, 0.1)]
        for (i, s) in spots.enumerated() {
            let wobble = CGFloat(sin(time * 2 + Double(i))) * 0.12
            drawSymbol(&ctx, "star.fill", color: Color(hex: 0xD9A520), at: f.point(right: s.0, up: s.1) + f.up * (-f.width * 0.006),
                       size: f.width * s.2 * 1.08, angle: f.angle + wobble)
            drawSymbol(&ctx, "star.fill", color: Color(hex: 0xFFD66B), at: f.point(right: s.0, up: s.1),
                       size: f.width * s.2, angle: f.angle + wobble)
        }
    }

    static func paintHearts(_ ctx: inout GraphicsContext, _ f: FaceFrame, time: Double) {
        let spots: [(CGFloat, CGFloat, CGFloat)] = [(0.56, -0.3, 0.17), (-0.6, 0.45, 0.13), (-0.52, -0.42, 0.1)]
        for (i, s) in spots.enumerated() {
            let beat = 1 + CGFloat(sin(time * 4 + Double(i) * 1.7)) * 0.05
            drawSymbol(&ctx, "heart.fill", color: Color(hex: 0xFF6FA8), at: f.point(right: s.0, up: s.1),
                       size: f.width * s.2 * beat, angle: f.angle)
        }
    }

    // MARK: Drawing helpers

    static func drawSymbol(_ ctx: inout GraphicsContext, _ name: String, color: Color,
                           at p: CGPoint, size: CGFloat, angle: CGFloat) {
        var image = ctx.resolve(Image(systemName: name))
        image.shading = .color(color)
        let natural = image.size
        let scale = size / max(natural.width, natural.height, 1)
        let w = natural.width * scale
        let h = natural.height * scale
        ctx.drawLayer { layer in
            layer.translateBy(x: p.x, y: p.y)
            layer.rotate(by: .radians(Double(angle)))
            layer.draw(image, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        }
    }

    static func drawSparkle(_ ctx: inout GraphicsContext, at p: CGPoint, radius r: CGFloat, color: Color, alpha: Double) {
        var path = Path()
        path.move(to: CGPoint(x: p.x, y: p.y - r))
        path.addQuadCurve(to: CGPoint(x: p.x + r, y: p.y), control: p)
        path.addQuadCurve(to: CGPoint(x: p.x, y: p.y + r), control: p)
        path.addQuadCurve(to: CGPoint(x: p.x - r, y: p.y), control: p)
        path.addQuadCurve(to: CGPoint(x: p.x, y: p.y - r), control: p)
        path.closeSubpath()
        ctx.fill(path, with: .color(color.opacity(alpha)))
    }

    /// A smooth closed outline through a ring of points.
    static func smoothClosedPath(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard points.count >= 3 else {
            if let first = points.first {
                path.move(to: first)
                for p in points.dropFirst() { path.addLine(to: p) }
                path.closeSubpath()
            }
            return path
        }
        let n = points.count
        path.move(to: points[n - 1].lerp(to: points[0], 0.5))
        for i in 0..<n {
            let next = points[(i + 1) % n]
            path.addQuadCurve(to: points[i].lerp(to: next, 0.5), control: points[i])
        }
        path.closeSubpath()
        return path
    }

    /// A repeatable "random" number from 0 to 1, so sparkles stay put.
    static func rand(_ i: Int, _ salt: Double) -> CGFloat {
        let v = sin(Double(i) * 12.9898 + salt * 78.233) * 43758.5453
        return CGFloat(v - floor(v))
    }

    static func twinkle(_ time: Double, phase: CGFloat) -> Double {
        0.35 + 0.65 * abs(sin(time * 3 + Double(phase) * 6.28))
    }
}
