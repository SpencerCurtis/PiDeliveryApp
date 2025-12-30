import Foundation
import Photos

// MARK: - LivePhotoService

@MainActor
final class LivePhotoService: PhotoService {

    // MARK: - PhotoService

    func requestAuthorization() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    func fetchAlbums() async throws -> [PHAssetCollection] {
        try checkAuthorization()

        var albums: [PHAssetCollection] = []

        // Smart albums (Recents, Favorites, etc.)
        let smartAlbums = PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .any,
            options: nil
        )
        smartAlbums.enumerateObjects { collection, _, _ in
            // Only include albums that have photos
            let assets = PHAsset.fetchAssets(in: collection, options: nil)
            if assets.count > 0 {
                albums.append(collection)
            }
        }

        // User albums
        let userAlbums = PHAssetCollection.fetchAssetCollections(
            with: .album,
            subtype: .any,
            options: nil
        )
        userAlbums.enumerateObjects { collection, _, _ in
            let assets = PHAsset.fetchAssets(in: collection, options: nil)
            if assets.count > 0 {
                albums.append(collection)
            }
        }

        return albums
    }

    func fetchPhotos(from album: PHAssetCollection?) async throws -> [PHAsset] {
        try checkAuthorization()

        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.predicate = NSPredicate(
            format: "mediaType == %d OR mediaType == %d",
            PHAssetMediaType.image.rawValue,
            PHAssetMediaType.video.rawValue
        )

        let results: PHFetchResult<PHAsset>
        if let album {
            results = PHAsset.fetchAssets(in: album, options: options)
        } else {
            results = PHAsset.fetchAssets(with: options)
        }

        var assets: [PHAsset] = []
        results.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }

        return assets
    }

    func fetchRecentPhotos(since date: Date?) async throws -> [PHAsset] {
        try checkAuthorization()

        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

        var predicates: [NSPredicate] = [
            NSPredicate(
                format: "mediaType == %d OR mediaType == %d",
                PHAssetMediaType.image.rawValue,
                PHAssetMediaType.video.rawValue
            )
        ]

        if let date {
            predicates.append(NSPredicate(format: "creationDate > %@", date as NSDate))
        }

        options.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)

        let results = PHAsset.fetchAssets(with: options)

        var assets: [PHAsset] = []
        results.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }

        return assets
    }

    func getPhotoData(for asset: PHAsset) async throws -> PhotoData {
        try checkAuthorization()

        return try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.isNetworkAccessAllowed = true
            options.deliveryMode = .highQualityFormat
            options.isSynchronous = false

            PHImageManager.default().requestImageDataAndOrientation(
                for: asset,
                options: options
            ) { data, uti, _, info in
                if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let data else {
                    continuation.resume(throwing: PhotoServiceError.exportFailed)
                    return
                }

                let fileName = self.generateFileName(for: asset, uti: uti)
                let photoData = PhotoData(
                    data: data,
                    fileName: fileName,
                    fileSize: Int64(data.count),
                    creationDate: asset.creationDate,
                    uniformTypeIdentifier: uti
                )

                continuation.resume(returning: photoData)
            }
        }
    }

    // MARK: - Private Methods

    private func checkAuthorization() throws {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .authorized || status == .limited else {
            throw PhotoServiceError.accessDenied
        }
    }

    private func generateFileName(for asset: PHAsset, uti: String?) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd_HHmmss"

        let datePart: String
        if let creationDate = asset.creationDate {
            datePart = dateFormatter.string(from: creationDate)
        } else {
            datePart = dateFormatter.string(from: Date())
        }

        let ext: String
        switch uti {
        case "public.heic", "public.heif":
            ext = "heic"
        case "public.png":
            ext = "png"
        case "com.compuserve.gif":
            ext = "gif"
        case "public.mpeg-4":
            ext = "mp4"
        case "com.apple.quicktime-movie":
            ext = "mov"
        default:
            ext = asset.mediaType == .video ? "mp4" : "jpg"
        }

        return "IMG_\(datePart).\(ext)"
    }
}
