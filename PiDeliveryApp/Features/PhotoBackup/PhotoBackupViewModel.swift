import Foundation
import Photos

// MARK: - PhotoBackupViewModel

@Observable
@MainActor
final class PhotoBackupViewModel {

    // MARK: - Observable State

    var albums: [PHAssetCollection] = []
    var selectedAlbum: PHAssetCollection?
    var photos: [PHAsset] = []
    var selectedPhotos: Set<String> = []
    var isLoading = false
    var error: Error?

    // MARK: - Computed Properties

    var hasSelection: Bool {
        !selectedPhotos.isEmpty
    }

    var selectionCount: Int {
        selectedPhotos.count
    }

    var canUpload: Bool {
        hasSelection && uploadService.activeBatch == nil
    }

    var isUploading: Bool {
        uploadService.activeBatch != nil
    }

    var uploadProgress: Double {
        uploadService.activeBatch?.overallProgress ?? 0
    }

    var uploadStatusText: String {
        guard let batch = uploadService.activeBatch else { return "" }
        return "Uploading \(batch.completedCount + 1) of \(batch.totalCount)"
    }

    var isShowingError: Bool {
        error != nil
    }

    var selectedAlbumTitle: String {
        selectedAlbum?.localizedTitle ?? "All Photos"
    }

    // MARK: - Dependencies

    private let photoService: PhotoService
    private let uploadService: UploadService
    private let userFolder: String

    // MARK: - Initialization

    init(
        photoService: PhotoService,
        uploadService: UploadService,
        userFolder: String
    ) {
        self.photoService = photoService
        self.uploadService = uploadService
        self.userFolder = userFolder
    }

    // MARK: - Public Methods

    func loadAlbums() async {
        isLoading = true
        error = nil

        do {
            albums = try await photoService.fetchAlbums()
        } catch {
            self.error = error
        }

        isLoading = false
    }

    func loadPhotos() async {
        isLoading = true
        error = nil

        do {
            photos = try await photoService.fetchPhotos(from: selectedAlbum)
        } catch {
            self.error = error
        }

        isLoading = false
    }

    func selectAlbum(_ album: PHAssetCollection?) async {
        selectedAlbum = album
        selectedPhotos.removeAll()
        await loadPhotos()
    }

    func toggleSelection(_ asset: PHAsset) {
        let id = asset.localIdentifier
        if selectedPhotos.contains(id) {
            selectedPhotos.remove(id)
        } else {
            selectedPhotos.insert(id)
        }
    }

    func isSelected(_ asset: PHAsset) -> Bool {
        selectedPhotos.contains(asset.localIdentifier)
    }

    func selectAll() {
        if selectedPhotos.count == photos.count {
            selectedPhotos.removeAll()
        } else {
            selectedPhotos = Set(photos.map(\.localIdentifier))
        }
    }

    func clearSelection() {
        selectedPhotos.removeAll()
    }

    func uploadSelected() async {
        guard canUpload else { return }

        let assetsToUpload = photos.filter { selectedPhotos.contains($0.localIdentifier) }

        do {
            try await uploadService.upload(photos: assetsToUpload, to: userFolder)
            selectedPhotos.removeAll()
        } catch {
            self.error = error
        }
    }

    func cancelUpload() {
        uploadService.cancelAll()
    }
}
