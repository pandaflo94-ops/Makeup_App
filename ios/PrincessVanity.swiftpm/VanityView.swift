import SwiftUI

/// The whole vanity table. On an iPad turned sideways it looks like the
/// mockup: sticker drawer, crown mirror and brush cup on top, makeup
/// palette on the tabletop. On an iPhone (or an iPad held tall) the mirror
/// is on top and the makeup sits in a drawer with tabs underneath.
@MainActor
struct VanityView: View {
    @StateObject private var model = VanityModel()
    @StateObject private var camera = FaceCamera()
    @Environment(\.scenePhase) private var scenePhase
    @State private var showPhotos = false
    @State private var tray: TrayTab = .lips

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.height >= 600
            ZStack {
                PolkaDotWall().ignoresSafeArea()
                if wide {
                    wideLayout(size: geo.size)
                } else {
                    tallLayout(size: geo.size)
                }
            }
        }
        .onAppear { camera.start() }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                camera.start()
            } else if phase == .background {
                camera.stop()
            }
        }
        .sheet(isPresented: $showPhotos) {
            PhotoBookView(model: model)
        }
    }

    // MARK: Top bar

    private func topBar(compact: Bool) -> some View {
        let title = HStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: compact ? 22 : 28))
                .foregroundColor(Theme.gold)
                .shadow(color: Theme.goldDark, radius: 0, x: 0, y: 2)
            Text("Lexi's Princess Vanity")
                .font(Theme.font(compact ? 24 : 30, .bold))
                .foregroundColor(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }

        let buttons = HStack(spacing: compact ? 8 : 12) {
            Button { showPhotos = true } label: {
                Label(compact ? "Photos" : "My photos", systemImage: "photo.on.rectangle.angled")
            }
            .buttonStyle(PillButtonStyle(fontSize: compact ? 15 : 18))

            Button { model.wash() } label: {
                Label("Wash face", systemImage: "drop.fill")
            }
            .buttonStyle(PillButtonStyle(fontSize: compact ? 15 : 18))

            Button { model.takePhoto() } label: {
                Label(compact ? "Photo" : "Take a photo", systemImage: "camera.fill")
            }
            .buttonStyle(PillButtonStyle(fill: Theme.berry, text: .white, border: Theme.berry,
                                         shadow: Theme.plum, fontSize: compact ? 15 : 18))
        }

        return Group {
            if compact {
                VStack(spacing: 10) {
                    title
                    buttons
                }
            } else {
                HStack {
                    title
                    Spacer()
                    buttons
                }
            }
        }
    }

    // MARK: iPad sideways

    private func wideLayout(size: CGSize) -> some View {
        VStack(spacing: 14) {
            topBar(compact: false)

            HStack(alignment: .bottom, spacing: 16) {
                Panel(title: "Sparkle drawer") {
                    ForEach(StickerKind.allCases) { kind in
                        StickerButton(kind: kind, on: isOn(kind)) { toggle(kind) }
                    }
                    Text("Tap to stick on your face")
                        .font(Theme.font(13, .regular))
                        .foregroundColor(Theme.plum)
                        .multilineTextAlignment(.center)
                    Spacer(minLength: 0)
                }
                .frame(width: 150)

                HStack(spacing: 12) {
                    BulbColumn()
                    MirrorView(camera: camera, model: model)
                        .padding(.top, 34)
                    BulbColumn()
                }
                .frame(maxWidth: .infinity)

                Panel(title: "Brushes") {
                    ForEach(Brush.allCases) { brush in
                        BrushButton(brush: brush, selected: brushSelected(brush)) { model.pickBrush(brush) }
                    }
                    Spacer(minLength: 0)
                }
                .frame(width: 240)
            }
            .frame(maxHeight: .infinity)

            tabletop
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
    }

    private var tabletop: some View {
        HStack(alignment: .top, spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("Eyeshadow")
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(52), spacing: 8), count: 5), spacing: 8) {
                    ForEach(Palette.eyeshadows) { shade in
                        EyeshadowButton(shade: shade, selected: model.look.eye == shade) { model.pickEye(shade) }
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 18).fill(Theme.blushTray))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.gold, lineWidth: 3))
                .fixedSize()
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("Lipsticks")
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Palette.lipsticks) { shade in
                        LipstickButton(shade: shade, selected: model.look.lip == shade) { model.pickLip(shade) }
                        if shade != Palette.lipsticks.last { Spacer(minLength: 0) }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("Blush")
                HStack(spacing: 14) {
                    ForEach(Palette.blushes) { shade in
                        BlushButton(shade: shade, selected: model.look.blush == shade) { model.pickBlush(shade) }
                    }
                }
                .padding(14)
                .frame(maxHeight: .infinity)
                .background(Capsule().fill(Theme.blushTray))
                .overlay(Capsule().strokeBorder(Theme.gold, lineWidth: 3))
            }
            .frame(width: 180)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .fixedSize(horizontal: false, vertical: true)
        .background(RoundedRectangle(cornerRadius: 28).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Theme.pinkLine, lineWidth: 3))
        .background(RoundedRectangle(cornerRadius: 28).fill(Theme.pinkLine).offset(y: 8))
    }

    // MARK: iPhone and iPad held tall

    private func tallLayout(size: CGSize) -> some View {
        let bulbSize: CGFloat = size.width > 600 ? 24 : 16
        return VStack(spacing: 12) {
            topBar(compact: size.width < 600)

            HStack(spacing: 6) {
                BulbColumn(count: 5, size: bulbSize)
                MirrorView(camera: camera, model: model)
                    .padding(.top, 30)
                BulbColumn(count: 5, size: bulbSize)
            }
            .frame(maxHeight: .infinity)

            trayView(big: size.width > 600)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func trayView(big: Bool) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                ForEach(TrayTab.allCases) { tab in
                    Button {
                        tray = tab
                        if let brush = tab.brush { model.brush = brush }
                    } label: {
                        VStack(spacing: 2) {
                            BrushIcon(brush: tab.icon)
                                .frame(width: 22, height: 34)
                            Text(tab.title)
                                .font(Theme.font(13))
                                .foregroundColor(tray == tab ? .white : Theme.ink)
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(RoundedRectangle(cornerRadius: 16).fill(tray == tab ? Theme.berry : Theme.cream))
                        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.pinkLine, lineWidth: 2))
                    }
                    .buttonStyle(SquishStyle())
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    trayItems(big: big)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: big ? 110 : 96)
            }
            .background(RoundedRectangle(cornerRadius: 22).fill(Theme.blushTray))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.gold, lineWidth: 3))
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 28).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Theme.pinkLine, lineWidth: 3))
        .background(RoundedRectangle(cornerRadius: 28).fill(Theme.pinkLine).offset(y: 6))
    }

    @ViewBuilder
    private func trayItems(big: Bool) -> some View {
        switch tray {
        case .lips:
            ForEach(Palette.lipsticks) { shade in
                LipstickButton(shade: shade, selected: model.look.lip == shade, compact: !big) { model.pickLip(shade) }
            }
        case .eyes:
            ForEach(Palette.eyeshadows) { shade in
                EyeshadowButton(shade: shade, selected: model.look.eye == shade, size: big ? 64 : 56) { model.pickEye(shade) }
            }
        case .blush:
            ForEach(Palette.blushes) { shade in
                BlushButton(shade: shade, selected: model.look.blush == shade, size: big ? 76 : 66) { model.pickBlush(shade) }
            }
        case .sparkle:
            Button { model.toggleGlitter() } label: {
                VStack(spacing: 4) {
                    BrushIcon(brush: .glitter).frame(width: 30, height: 48)
                    Text("Glitter").font(Theme.font(15, .medium)).foregroundColor(Theme.ink)
                }
                .frame(width: 84, height: 88)
                .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(model.look.glitter ? Theme.berry : Color.clear, lineWidth: 3))
            }
            .buttonStyle(SquishStyle())
            .accessibilityLabel("Glitter")
            .accessibilityValue(model.look.glitter ? "On" : "Off")

            ForEach(StickerKind.allCases) { kind in
                StickerButton(kind: kind, on: isOn(kind), height: 88) { toggle(kind) }
                    .frame(width: 84)
            }
        }
    }

    // MARK: Helpers

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(16))
            .foregroundColor(Theme.ink)
    }

    private func brushSelected(_ brush: Brush) -> Bool {
        brush == .glitter ? model.look.glitter : model.brush == brush
    }

    private func isOn(_ kind: StickerKind) -> Bool {
        switch kind {
        case .crown: return model.look.crown
        case .stars: return model.look.stars
        case .hearts: return model.look.hearts
        }
    }

    private func toggle(_ kind: StickerKind) {
        switch kind {
        case .crown: model.toggleCrown()
        case .stars: model.toggleStars()
        case .hearts: model.toggleHearts()
        }
    }
}

enum TrayTab: String, CaseIterable, Identifiable {
    case lips, eyes, blush, sparkle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lips: return "Lips"
        case .eyes: return "Eyes"
        case .blush: return "Blush"
        case .sparkle: return "Sparkle"
        }
    }

    var icon: Brush {
        switch self {
        case .lips: return .lip
        case .eyes: return .eye
        case .blush: return .blush
        case .sparkle: return .glitter
        }
    }

    var brush: Brush? {
        switch self {
        case .lips: return .lip
        case .eyes: return .eye
        case .blush: return .blush
        case .sparkle: return nil
        }
    }
}
