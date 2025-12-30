import SwiftUI
import Photos

// MARK: - PhotoBackupView

struct PhotoBackupView: View {

    // MARK: - Properties

    @Bindable var viewModel: PhotoBackupViewModel
    @State private var isShowingAlbumPicker = false

    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 2)
    ]

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if viewModel.isUploading {
                    uploadProgressBar
                }

                albumSelector

                photoGrid
            }
            .navigationTitle("Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                toolbarContent
            }
            .task {
                await viewModel.loadAlbums()
                await viewModel.loadPhotos()
            }
            .alert(
                "Error",
                isPresented: Binding(
                    get: { viewModel.error != nil },
                    set: { if !$0 { viewModel.error = nil } }
                )
            ) {
                Button("OK") {
                    viewModel.error = nil
                }
            } message: {
                Text(viewModel.error?.localizedDescription ?? "An error occurred")
            }
            .sheet(isPresented: $isShowingAlbumPicker) {
                AlbumPickerView(
                    albums: viewModel.albums,
                    selectedAlbum: viewModel.selectedAlbum
                ) { album in
                    Task {
                        await viewModel.selectAlbum(album)
                    }
                    isShowingAlbumPicker = false
                }
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            if viewModel.hasSelection {
                Button("Upload \(viewModel.selectionCount)") {
                    Task {
                        await viewModel.uploadSelected()
                    }
                }
                .disabled(!viewModel.canUpload)
            }
        }

        ToolbarItem(placement: .secondaryAction) {
            Button(viewModel.selectedPhotos.count == viewModel.photos.count ? "Deselect All" : "Select All") {
                viewModel.selectAll()
            }
        }
    }

    // MARK: - Subviews

    private var uploadProgressBar: some View {
        VStack(spacing: 4) {
            HStack {
                Text(viewModel.uploadStatusText)
                    .font(.caption)

                Spacer()

                Button("Cancel") {
                    viewModel.cancelUpload()
                }
                .font(.caption)
                .foregroundStyle(.red)
            }

            ProgressView(value: viewModel.uploadProgress)
        }
        .padding()
        .background(Color(.systemGray6))
    }

    private var albumSelector: some View {
        Button {
            isShowingAlbumPicker = true
        } label: {
            HStack {
                Image(systemName: "photo.on.rectangle")
                    .foregroundStyle(Color.accentColor)

                Text(viewModel.selectedAlbumTitle)
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: "chevron.down")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.systemGray6))
        }
    }

    @ViewBuilder
    private var photoGrid: some View {
        if viewModel.isLoading && viewModel.photos.isEmpty {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.photos.isEmpty {
            ContentUnavailableView(
                "No Photos",
                systemImage: "photo.on.rectangle.angled",
                description: Text("No photos found in this album")
            )
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(viewModel.photos, id: \.localIdentifier) { asset in
                        PhotoThumbnailView(
                            asset: asset,
                            isSelected: viewModel.isSelected(asset)
                        ) {
                            viewModel.toggleSelection(asset)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - PhotoThumbnailView

struct PhotoThumbnailView: View {
    let asset: PHAsset
    let isSelected: Bool
    let onTap: () -> Void

    @State private var image: UIImage?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 100, maxHeight: 100)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 100, maxHeight: 100)
            }

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.white, Color.accentColor)
                    .font(.title3)
                    .padding(4)
            }

            if asset.mediaType == .video {
                HStack {
                    Spacer()
                    Image(systemName: "play.fill")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(4)
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .background(
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.5)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .overlay(
            isSelected ? Color.accentColor.opacity(0.2) : Color.clear
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .task {
            await loadThumbnail()
        }
    }

    private func loadThumbnail() async {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.isNetworkAccessAllowed = true

        let size = CGSize(width: 200, height: 200)

        image = await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: size,
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
}
