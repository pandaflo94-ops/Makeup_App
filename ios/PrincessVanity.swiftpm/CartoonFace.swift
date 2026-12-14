import SwiftUI

/// A pretend princess face for when there's no camera (the Simulator, or
/// camera permission turned off). Makeup still goes on her, just like on
/// a real face.
enum CartoonFace {
    /// The drawing is made in a 300 x 320 box.
    static let unit = CGSize(width: 300, height: 320)

    struct Placement {
        let scale: CGFloat
        let origin: CGPoint

        func point(_ p: CGPoint) -> CGPoint {
            CGPoint(x: origin.x + p.x * scale, y: origin.y + p.y * scale)
        }
    }

    /// Centered side to side and sitting on the bottom of the mirror.
    static func placement(in size: CGSize) -> Placement {
        let s = max(0.1, min(size.width * 0.7 / unit.width, size.height * 0.78 / unit.height))
        return Placement(
            scale: s,
            origin: CGPoint(x: (size.width - unit.width * s) / 2, y: size.height - unit.height * s + 6 * s)
        )
    }

    static func geometry(in size: CGSize) -> FaceGeometry {
        let place = placement(in: size)
        return unitGeometry.mapped { place.point($0) }
    }

    static let unitGeometry: FaceGeometry = {
        func ring(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, _ n: Int) -> [CGPoint] {
            (0..<n).map { i in
                let a = Double(i) / Double(n) * 2 * Double.pi
                return CGPoint(x: c.x + rx * CGFloat(cos(a)), y: c.y + ry * CGFloat(sin(a)))
            }
        }
        func arc(_ c: CGPoint) -> [CGPoint] {
            (0..<5).map { i in
                let t = CGFloat(i) / 4 - 0.5
                return CGPoint(x: c.x + t * 44, y: c.y + t * t * 14)
            }
        }
        return FaceGeometry(
            outerLips: ring(CGPoint(x: 150, y: 228), 32, 13, 14),
            innerLips: ring(CGPoint(x: 150, y: 228), 22, 2, 10),
            leftEye: ring(CGPoint(x: 114, y: 158), 18, 11, 10),
            rightEye: ring(CGPoint(x: 186, y: 158), 18, 11, 10),
            leftBrow: arc(CGPoint(x: 114, y: 128)),
            rightBrow: arc(CGPoint(x: 186, y: 128)),
            box: CGRect(x: 62, y: 110, width: 176, height: 170)
        )
    }()
}

struct CartoonFaceView: View {
    var body: some View {
        Canvas { ctx, size in
            let place = CartoonFace.placement(in: size)
            ctx.translateBy(x: place.origin.x, y: place.origin.y)
            ctx.scaleBy(x: place.scale, y: place.scale)

            let hair = Color(hex: 0x6B3E2E)
            let skin = Color(hex: 0xF5D0B5)
            let neck = Color(hex: 0xEBBE9E)
            let dark = Color(hex: 0x3B2330)

            ctx.fill(Path(ellipseIn: CGRect(x: 28, y: 20, width: 244, height: 280)), with: .color(hair))
            ctx.fill(Path(CGRect(x: 110, y: 250, width: 80, height: 80)), with: .color(neck))
            ctx.fill(Path(ellipseIn: CGRect(x: 55, y: 55, width: 190, height: 220)), with: .color(skin))

            var fringe = Path()
            fringe.move(to: CGPoint(x: 56, y: 150))
            fringe.addQuadCurve(to: CGPoint(x: 150, y: 52), control: CGPoint(x: 62, y: 58))
            fringe.addQuadCurve(to: CGPoint(x: 244, y: 150), control: CGPoint(x: 238, y: 58))
            fringe.addQuadCurve(to: CGPoint(x: 150, y: 104), control: CGPoint(x: 214, y: 96))
            fringe.addQuadCurve(to: CGPoint(x: 56, y: 150), control: CGPoint(x: 92, y: 98))
            fringe.closeSubpath()
            ctx.fill(fringe, with: .color(hair))

            for x: CGFloat in [114, 186] {
                ctx.fill(Path(ellipseIn: CGRect(x: x - 16, y: 149, width: 32, height: 20)), with: .color(.white))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 10, y: 150, width: 20, height: 20)), with: .color(dark))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 0.5, y: 153.5, width: 7, height: 7)), with: .color(.white))
                var brow = Path()
                brow.move(to: CGPoint(x: x - 20, y: 132))
                brow.addQuadCurve(to: CGPoint(x: x + 20, y: 132), control: CGPoint(x: x, y: 122))
                ctx.stroke(brow, with: .color(hair), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
            var lashes = Path()
            for (x, dir) in [(CGFloat(114), CGFloat(-1)), (CGFloat(186), CGFloat(1))] {
                lashes.move(to: CGPoint(x: x + dir * 14, y: 151))
                lashes.addLine(to: CGPoint(x: x + dir * 20, y: 145))
                lashes.move(to: CGPoint(x: x + dir * 7, y: 148))
                lashes.addLine(to: CGPoint(x: x + dir * 10, y: 141))
            }
            ctx.stroke(lashes, with: .color(dark), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

            var nose = Path()
            nose.move(to: CGPoint(x: 146, y: 190))
            nose.addQuadCurve(to: CGPoint(x: 155, y: 192), control: CGPoint(x: 150, y: 198))
            ctx.stroke(nose, with: .color(Color(hex: 0xD9A88A)), style: StrokeStyle(lineWidth: 3, lineCap: .round))

            var lips = Path()
            lips.move(to: CGPoint(x: 120, y: 228))
            lips.addQuadCurve(to: CGPoint(x: 150, y: 222), control: CGPoint(x: 135, y: 214))
            lips.addQuadCurve(to: CGPoint(x: 180, y: 228), control: CGPoint(x: 165, y: 214))
            lips.addQuadCurve(to: CGPoint(x: 120, y: 228), control: CGPoint(x: 150, y: 254))
            lips.closeSubpath()
            ctx.fill(lips, with: .color(Color(hex: 0xE09A9A)))
        }
    }
}
