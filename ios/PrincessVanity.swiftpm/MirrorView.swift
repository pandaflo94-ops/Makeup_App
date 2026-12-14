import AudioToolbox
import SwiftUI

/// The gold crown mirror. Inside is the live front camera (or the pretend
/// face), with the makeup drawn on top so it moves with Lexi's face.
@MainActor
struct MirrorView: View {
    @ObservedObject var camera: FaceCamera
    @ObservedObject var model: VanityModel
    @State private var flash = false

    var body: some View {
        GeometryReader { geo in
            let border = max(10, min(geo.size.width, geo.size.height) * 0.026)
            let glass = CGSize(width: max(geo.size.width - border * 2, 1),
                               height: max(geo.size.height - border * 2, 1))
            ZStack {
                ArchShape(bottomRadius: 28)
                    .fill(Theme.gold)
                    .shadow(color: Theme.goldShadow, radius: 0, x: 0, y: 8)
                    .shadow(color: Theme.plum.opacity(0.25), radius: 14, x: 0, y: 14)

                glassContent(size: glass)
                    .frame(width: glass.width, height: glass.height)
                    .clipShape(ArchShape(bottomRadius: 18))
                    .overlay(ArchShape(bottomRadius: 18).stroke(Theme.goldLight, lineWidth: 4))

                CrownTopper()
                    .frame(width: min(130, geo.size.width * 0.26), height: min(76, geo.size.width * 0.15))
                    .position(x: geo.size.width / 2, y: 2)
            }
            .onChange(of: model.photoRequest) { _ in
                takePhoto(glass: glass)
            }
        }
    }

    private var isLive: Bool { camera.status == .running }

    /// The face in the glass's own coordinates.
    private func currentFace(in size: CGSize) -> FaceGeometry? {
        if isLive {
            let fill = AspectFill(imageSize: camera.imageSize, viewSize: size)
            return camera.face?.mapped { fill.point($0) }
        }
        return CartoonFace.geometry(in: size)
    }

    private var bubbleText: String {
        if isLive && camera.face == nil { return "Peek in the mirror, princess!" }
        return model.bubble
    }

    private var statusText: String {
        switch camera.status {
        case .starting: return "Waking up the magic mirror..."
        case .running: return "Magic mirror"
        case .denied: return "Camera is off. A grown-up can turn it on in Settings."
        case .unavailable: return "Pretend mirror"
        }
    }

    @ViewBuilder
    private func glassContent(size: CGSize) -> some View {
        ZStack {
            Theme.glass

            if isLive {
                CameraPreview(camera: camera, isRunning: isLive)
            } else {
                CartoonFaceView()
            }

            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !model.look.sparkles && !model.look.stars && !model.look.hearts)) { timeline in
                if let face = currentFace(in: size) {
                    MakeupLayer(look: model.look, face: face,
                                time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }

            // A soft shine on the glass.
            Capsule()
                .fill(Color.white.opacity(isLive ? 0.12 : 0.4))
                .frame(width: size.width * 0.1, height: size.height * 0.32)
                .rotationEffect(.degrees(18))
                .position(x: size.width * 0.2, y: size.height * 0.3)
                .allowsHitTesting(false)

            VStack {
                Text(bubbleText)
                    .font(Theme.font(min(22, max(15, size.width * 0.04))))
                    .foregroundColor(Theme.ink)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().strokeBorder(Theme.pinkLine, lineWidth: 3))
                    .id(bubbleText)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                    .padding(.top, size.height * 0.1)
                Spacer()
                HStack {
                    Label(statusText, systemImage: isLive ? "sparkles" : "camera")
                        .font(Theme.font(13, .medium))
                        .foregroundColor(Theme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.85)))
                    Spacer()
                }
                .padding(16)
            }

            if model.washing {
                WashBubbles()
            }

            if flash {
                Color.white.transition(.opacity)
            }
        }
    }

    @MainActor
    private func takePhoto(glass: CGSize) {
        var cameraImage: UIImage?
        if isLive, let cg = camera.snapshot() {
            cameraImage = UIImage(cgImage: cg)
        }
        let face = cameraImage == nil ? CartoonFace.geometry(in: glass) : currentFace(in: glass)
        let card = PhotoCard(cameraImage: cameraImage, look: model.look, face: face, size: glass)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 2

        AudioServicesPlaySystemSound(1108)
        withAnimation(.easeOut(duration: 0.06)) { flash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.easeIn(duration: 0.4)) { flash = false }
        }

        if let image = renderer.uiImage {
            model.addPhoto(image)
        }
    }
}

/// What a saved photo looks like: the mirror picture in a gold frame.
struct PhotoCard: View {
    let cameraImage: UIImage?
    let look: MakeupLook
    let face: FaceGeometry?
    let size: CGSize

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Theme.glass
                if let cameraImage = cameraImage {
                    Image(uiImage: cameraImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size.width, height: size.height)
                        .clipped()
                } else {
                    CartoonFaceView()
                }
                if let face = face {
                    MakeupLayer(look: look, face: face, time: 0)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(ArchShape(bottomRadius: 18))
            .padding(14)
            .background(ArchShape(bottomRadius: 28).fill(Theme.gold))

            Text("Princess Lexi")
                .font(Theme.font(28, .bold))
                .foregroundColor(Theme.ink)
        }
        .padding(28)
        .background(PolkaDotWall())
    }
}

/// A gold arch: round on top like a princess mirror, square-ish at the bottom.
struct ArchShape: Shape {
    var bottomRadius: CGFloat = 24

    func path(in r: CGRect) -> Path {
        let b = min(bottomRadius, r.width / 2, r.height / 2)
        let top = max(1, min(r.width / 2, r.height - b - 1))
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY - b))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.midX, y: r.minY), radius: top)
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: top)
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: b)
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.minY), radius: b)
        p.closeSubpath()
        return p
    }
}

/// The jeweled crown on top of the mirror.
struct CrownTopper: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width / 120, size.height / 70)
            ctx.translateBy(x: (size.width - 120 * s) / 2, y: (size.height - 70 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            var crown = Path()
            crown.move(to: CGPoint(x: 8, y: 64))
            crown.addLine(to: CGPoint(x: 14, y: 16))
            crown.addLine(to: CGPoint(x: 36, y: 40))
            crown.addLine(to: CGPoint(x: 60, y: 4))
            crown.addLine(to: CGPoint(x: 84, y: 40))
            crown.addLine(to: CGPoint(x: 106, y: 16))
            crown.addLine(to: CGPoint(x: 112, y: 64))
            crown.closeSubpath()
            ctx.fill(crown, with: .color(Theme.gold))
            ctx.stroke(crown, with: .color(Theme.goldDark), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            let gems: [(CGFloat, CGFloat, CGFloat, Color)] = [
                (60, 46, 7, Theme.gemPink), (34, 52, 4.5, Theme.gemBlue), (86, 52, 4.5, Theme.gemBlue),
                (14, 14, 5, Theme.bulb), (60, 4, 5, Theme.bulb), (106, 14, 5, Theme.bulb)
            ]
            for (x, y, r, c) in gems {
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(c))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Soap bubbles that float up when Lexi washes her face.
struct WashBubbles: View {
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSince(start)
                for i in 0..<26 {
                    let x = MakeupPainter.rand(i, 20) * size.width
                    let speed = 0.5 + Double(MakeupPainter.rand(i, 21))
                    let y = size.height * (1.1 - CGFloat(t * speed * 0.8)) + MakeupPainter.rand(i, 22) * size.height * 0.4
                    let r = 8 + MakeupPainter.rand(i, 23) * 26
                    let wiggle = CGFloat(sin(t * 4 + Double(i))) * 8
                    let rect = CGRect(x: x + wiggle - r, y: y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(Theme.water.opacity(0.12)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.9)), lineWidth: 2)
                    ctx.fill(Path(ellipseIn: CGRect(x: rect.minX + r * 0.45, y: rect.minY + r * 0.35, width: r * 0.4, height: r * 0.3)),
                             with: .color(.white.opacity(0.8)))
                }
            }
        }
        .allowsHitTesting(false)
        .transition(.opacity)
    }
}
