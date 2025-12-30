import SwiftUI
import Photos

// MARK: - AlbumPickerView

struct AlbumPickerView: View {

    // MARK: - Properties

    let albums: [PHAssetCollection]
    let selectedAlbum: PHAssetCollection?
    let onSelect: (PHAssetCollection?) -> Void

    @Environment(\.dismiss) private var dismiss

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                allPhotosRow

                Section("Albums") {
                    ForEach(albums, id: \.localIdentifier) { album in
                        albumRow(album)
                    }
                }
            }
            .navigationTitle("Albums")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Subviews

    private var allPhotosRow: some View {
        Button {
            onSelect(nil)
        } label: {
            HStack {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 44)

                Text("All Photos")

                Spacer()

                if selectedAlbum == nil {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .foregroundStyle(.primary)
    }

    @ViewBuilder
    private func albumRow(_ album: PHAssetCollection) -> some View {
        Button {
            onSelect(album)
        } label: {
            HStack {
                AlbumThumbnailView(album: album)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 4))

                VStack(alignment: .leading) {
                    Text(album.localizedTitle ?? "Untitled")

                    Text("\(album.estimatedAssetCount) items")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if selectedAlbum?.localIdentifier == album.localIdentifier {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .foregroundStyle(.primary)
    }
}

// MARK: - AlbumThumbnailView

struct AlbumThumbnailView: View {
    let album: PHAssetCollection

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
            }
        }
        .task {
            await loadThumbnail()
        }
    }

    private func loadThumbnail() async {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 1

        let assets = PHAsset.fetchAssets(in: album, options: options)
        guard let asset = assets.firstObject else { return }

        let imageOptions = PHImageRequestOptions()
        imageOptions.deliveryMode = .fastFormat

        image = await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 88, height: 88),
                contentMode: .aspectFill,
                options: imageOptions
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
}
