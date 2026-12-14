import CoreGraphics
import Foundation

// MARK: - Point math

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }

    func lerp(to b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: x + (b.x - x) * t, y: y + (b.y - y) * t)
    }

    func dot(_ b: CGPoint) -> CGFloat { x * b.x + y * b.y }

    func distance(to b: CGPoint) -> CGFloat { hypot(x - b.x, y - b.y) }
}

extension Array where Element == CGPoint {
    var centroid: CGPoint {
        guard !isEmpty else { return .zero }
        let sum = reduce(CGPoint.zero) { $0 + $1 }
        return CGPoint(x: sum.x / CGFloat(count), y: sum.y / CGFloat(count))
    }

    /// How long the points stretch along a direction.
    func extent(along axis: CGPoint) -> CGFloat {
        let d = map { $0.dot(axis) }
        return (d.max() ?? 0) - (d.min() ?? 0)
    }
}

// MARK: - Face landmarks

/// The parts of the face that makeup goes on. Points are in some 2D space
/// with y pointing down: camera image pixels, or points on screen.
struct FaceGeometry: Equatable {
    var outerLips: [CGPoint]
    var innerLips: [CGPoint]
    var leftEye: [CGPoint]
    var rightEye: [CGPoint]
    var leftBrow: [CGPoint]
    var rightBrow: [CGPoint]
    var box: CGRect

    func mapped(_ f: (CGPoint) -> CGPoint) -> FaceGeometry {
        let a = f(CGPoint(x: box.minX, y: box.minY))
        let b = f(CGPoint(x: box.maxX, y: box.maxY))
        return FaceGeometry(
            outerLips: outerLips.map(f),
            innerLips: innerLips.map(f),
            leftEye: leftEye.map(f),
            rightEye: rightEye.map(f),
            leftBrow: leftBrow.map(f),
            rightBrow: rightBrow.map(f),
            box: CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
        )
    }

    /// Moves part of the way toward a new reading, so makeup doesn't jitter.
    func blended(toward next: FaceGeometry, amount t: CGFloat) -> FaceGeometry {
        let jumped = CGPoint(x: box.midX, y: box.midY)
            .distance(to: CGPoint(x: next.box.midX, y: next.box.midY)) > box.width * 0.5
        if jumped { return next }

        func mixPoints(_ a: [CGPoint], _ b: [CGPoint]) -> [CGPoint] {
            guard a.count == b.count else { return b }
            return zip(a, b).map { $0.lerp(to: $1, t) }
        }
        func mixValue(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }

        return FaceGeometry(
            outerLips: mixPoints(outerLips, next.outerLips),
            innerLips: mixPoints(innerLips, next.innerLips),
            leftEye: mixPoints(leftEye, next.leftEye),
            rightEye: mixPoints(rightEye, next.rightEye),
            leftBrow: mixPoints(leftBrow, next.leftBrow),
            rightBrow: mixPoints(rightBrow, next.rightBrow),
            box: CGRect(
                x: mixValue(box.minX, next.box.minX),
                y: mixValue(box.minY, next.box.minY),
                width: mixValue(box.width, next.box.width),
                height: mixValue(box.height, next.box.height)
            )
        )
    }
}

/// Handy measurements of a face on screen: which way is up, where the
/// cheeks are, how big the face is.
struct FaceFrame {
    /// Eyes and brows sorted so index 0 is the one on the left of the screen.
    let eyes: [[CGPoint]]
    let brows: [[CGPoint]]
    let angle: CGFloat
    let right: CGPoint
    let up: CGPoint
    let center: CGPoint
    let width: CGFloat
    let height: CGFloat
    let cheeks: [CGPoint]

    init(_ g: FaceGeometry) {
        var e = [g.leftEye, g.rightEye]
        var b = [g.leftBrow, g.rightBrow]
        if e[0].centroid.x > e[1].centroid.x {
            e.swapAt(0, 1)
            b.swapAt(0, 1)
        }
        let l = e[0].centroid
        let r = e[1].centroid
        let a = atan2(r.y - l.y, r.x - l.x)
        let rightV = CGPoint(x: cos(a), y: sin(a))
        let upV = CGPoint(x: sin(a), y: -cos(a))
        let w = max(g.box.width, 1)
        let h = max(g.box.height, 1)
        let c = CGPoint(x: g.box.midX, y: g.box.midY)
        let lips = g.outerLips.sorted { $0.dot(rightV) < $1.dot(rightV) }
        let mouthL = lips.first ?? c
        let mouthR = lips.last ?? c

        eyes = e
        brows = b
        angle = a
        right = rightV
        up = upV
        center = c
        width = w
        height = h
        cheeks = [
            l.lerp(to: mouthL, 0.55) - rightV * (w * 0.1),
            r.lerp(to: mouthR, 0.55) + rightV * (w * 0.1)
        ]
    }

    /// A spot on the face, measured in face widths to the right and face
    /// heights up from the middle of the face.
    func point(right r: CGFloat, up u: CGFloat) -> CGPoint {
        center + right * (r * width) + up * (u * height)
    }
}

/// Maps camera image pixels onto a view that shows the image "aspect fill",
/// the same way the camera preview does.
struct AspectFill {
    let imageSize: CGSize
    let viewSize: CGSize

    func point(_ p: CGPoint) -> CGPoint {
        guard imageSize.width > 0, imageSize.height > 0 else { return p }
        let s = max(viewSize.width / imageSize.width, viewSize.height / imageSize.height)
        let ox = (viewSize.width - imageSize.width * s) / 2
        let oy = (viewSize.height - imageSize.height * s) / 2
        return CGPoint(x: p.x * s + ox, y: p.y * s + oy)
    }
}
