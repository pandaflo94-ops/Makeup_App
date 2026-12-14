import SwiftUI

/// All the photos Lexi has taken in the magic mirror.
@MainActor
struct PhotoBookView: View {
    @ObservedObject var model: VanityModel
    @Environment(\.dismiss) private var dismiss
    @State private var selected: SavedPhoto?

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
                    ForEach(model.photos) { photo in
                        Button { selected = photo } label: {
                            Image(uiImage: photo.image)
                                .resizable()
                                .scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .shadow(color: Theme.plum.opacity(0.2), radius: 6, x: 0, y: 4)
                        }
                        .buttonStyle(SquishStyle())
                    }
                }
                .padding()
            }
            .overlay {
                if model.photos.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 44))
                            .foregroundColor(Theme.berry)
                        Text("No photos yet.\nTap Take a photo at the mirror!")
                            .font(Theme.font(20))
                            .foregroundColor(Theme.ink)
                            .multilineTextAlignment(.center)
                    }
                }
            }
            .background(PolkaDotWall().ignoresSafeArea())
            .navigationTitle("My photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(Theme.font(17))
                }
            }
            .sheet(item: $selected) { photo in
                PhotoDetailView(photo: photo) {
                    model.delete(photo)
                    selected = nil
                }
            }
        }
    }
}

struct PhotoDetailView: View {
    let photo: SavedPhoto
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var askDelete = false

    var body: some View {
        VStack(spacing: 20) {
            Image(uiImage: photo.image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .padding()

            HStack(spacing: 16) {
                Button { askDelete = true } label: {
                    Label("Throw away", systemImage: "trash")
                }
                .buttonStyle(PillButtonStyle())

                Button { dismiss() } label: {
                    Label("Keep it", systemImage: "heart.fill")
                }
                .buttonStyle(PillButtonStyle(fill: Theme.berry, text: .white, border: Theme.berry, shadow: Theme.plum))
            }
            .padding(.bottom)
        }
        .background(PolkaDotWall().ignoresSafeArea())
        .confirmationDialog("Throw this photo away?", isPresented: $askDelete, titleVisibility: .visible) {
            Button("Throw it away", role: .destructive, action: onDelete)
            Button("Keep it", role: .cancel) {}
        }
    }
}
