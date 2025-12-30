import Foundation
import Photos

// MARK: - PhotoService

@MainActor
protocol PhotoService {
    func requestAuthorization() async -> PHAuthorizationStatus
    func fetchAlbums() async throws -> [PHAssetCollection]
    func fetchPhotos(from album: PHAssetCollection?) async throws -> [PHAsset]
    func fetchRecentPhotos(since date: Date?) async throws -> [PHAsset]
    func getPhotoData(for asset: PHAsset) async throws -> PhotoData
}

// MARK: - PhotoData

struct PhotoData: Sendable {
    let data: Data
    let fileName: String
    let fileSize: Int64
    let creationDate: Date?
    let uniformTypeIdentifier: String?

    var suggestedExtension: String {
        switch uniformTypeIdentifier {
        case "public.heic", "public.heif":
            return "heic"
        case "public.png":
            return "png"
        case "com.compuserve.gif":
            return "gif"
        case "public.jpeg":
            return "jpg"
        default:
            return "jpg"
        }
    }
}

// MARK: - PhotoServiceError

enum PhotoServiceError: LocalizedError, Sendable {
    case accessDenied
    case assetNotFound
    case exportFailed
    case cancelled

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Photo library access denied. Please enable in Settings."
        case .assetNotFound:
            return "Photo not found"
        case .exportFailed:
            return "Failed to export photo"
        case .cancelled:
            return "Operation cancelled"
        }
    }
}
