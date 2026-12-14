import SwiftUI
import UIKit

enum Brush: String, CaseIterable, Identifiable {
    case lip, blush, eye, glitter

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lip: return "Lip wand"
        case .blush: return "Fluffy blush brush"
        case .eye: return "Eyeshadow brush"
        case .glitter: return "Glitter brush"
        }
    }
}

/// Everything Lexi has put on her face right now.
struct MakeupLook: Equatable {
    var lip: Shade?
    var eye: Shade?
    var blush: Shade?
    var glitter = false
    var crown = false
    var stars = false
    var hearts = false

    /// True when something on the face twinkles and needs animating.
    var sparkles: Bool {
        glitter || (lip?.shimmer ?? false) || (eye?.shimmer ?? false)
    }
}

@MainActor
final class VanityModel: ObservableObject {
    @Published var look = MakeupLook()
    @Published var brush: Brush = .lip
    @Published var bubble = "Pick a color, princess!"
    @Published var washing = false
    @Published var photos: [SavedPhoto] = []
    /// Goes up by one each time "Take a photo" is tapped. The mirror watches it.
    @Published var photoRequest = 0

    private let haptic = UIImpactFeedbackGenerator(style: .soft)

    init() {
        photos = PhotoStore.load()
    }

    // MARK: Makeup

    func pickLip(_ shade: Shade) {
        withAnimation(.easeOut(duration: 0.35)) { look.lip = shade }
        brush = .lip
        say("\(shade.name) lips!")
    }

    func pickEye(_ shade: Shade) {
        withAnimation(.easeOut(duration: 0.35)) { look.eye = shade }
        brush = .eye
        say("\(shade.name) eyes!")
    }

    func pickBlush(_ shade: Shade) {
        withAnimation(.easeOut(duration: 0.35)) { look.blush = shade }
        brush = .blush
        say("\(shade.name) cheeks!")
    }

    /// Picking a brush from the brush cup. If that spot has no color yet, it
    /// dabs on the first color so something magic always happens.
    func pickBrush(_ newBrush: Brush) {
        brush = newBrush
        switch newBrush {
        case .lip:
            if look.lip == nil { look.lip = Palette.lipsticks[0] }
            say("Lip wand ready!")
        case .blush:
            if look.blush == nil { look.blush = Palette.blushes[0] }
            say("Blush brush ready!")
        case .eye:
            if look.eye == nil { look.eye = Palette.eyeshadows[0] }
            say("Eyeshadow brush ready!")
        case .glitter:
            toggleGlitter()
        }
    }

    func toggleGlitter() {
        look.glitter.toggle()
        say(look.glitter ? "Sparkle sparkle!" : "Glitter all gone!")
    }

    func toggleCrown() {
        look.crown.toggle()
        say(look.crown ? "A real princess!" : "Crown off!")
    }

    func toggleStars() {
        look.stars.toggle()
        say(look.stars ? "Twinkle twinkle!" : "Stars off!")
    }

    func toggleHearts() {
        look.hearts.toggle()
        say(look.hearts ? "So much love!" : "Hearts off!")
    }

    func wash() {
        withAnimation(.easeOut(duration: 0.8)) { look = MakeupLook() }
        washing = true
        say("Squeaky clean!")
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            self?.washing = false
        }
    }

    // MARK: Photos

    func takePhoto() {
        photoRequest += 1
    }

    func addPhoto(_ image: UIImage) {
        if let saved = PhotoStore.save(image) {
            photos.insert(saved, at: 0)
        }
        say("Beautiful picture!")
    }

    func delete(_ photo: SavedPhoto) {
        PhotoStore.delete(photo)
        photos.removeAll { $0.id == photo.id }
    }

    // MARK: Helpers

    func say(_ text: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { bubble = text }
        haptic.impactOccurred()
    }
}

// MARK: - Photo book storage

struct SavedPhoto: Identifiable, Equatable {
    let id: URL
    let image: UIImage
}

/// Keeps Lexi's photos inside the app, in its own Documents folder.
enum PhotoStore {
    static var folder: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent("Photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func load() -> [SavedPhoto] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension == "jpg" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
            .compactMap { url in
                guard let image = UIImage(contentsOfFile: url.path) else { return nil }
                return SavedPhoto(id: url, image: image)
            }
    }

    static func save(_ image: UIImage) -> SavedPhoto? {
        let stamp = Int(Date().timeIntervalSince1970 * 1000)
        let url = folder.appendingPathComponent("photo-\(stamp).jpg")
        guard let data = image.jpegData(compressionQuality: 0.9) else { return nil }
        do {
            try data.write(to: url)
        } catch {
            return nil
        }
        return SavedPhoto(id: url, image: image)
    }

    static func delete(_ photo: SavedPhoto) {
        try? FileManager.default.removeItem(at: photo.id)
    }
}
