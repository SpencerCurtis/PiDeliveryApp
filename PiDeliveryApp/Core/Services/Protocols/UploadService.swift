import Foundation
import Photos

// MARK: - UploadService

@MainActor
protocol UploadService {
    var activeBatch: UploadBatch? { get }
    var recentUploads: [UploadTask] { get }

    func upload(photos: [PHAsset], to folder: String) async throws
    func cancelUpload(_ taskID: UUID)
    func cancelAll()
    func retryFailed()
    func clearCompleted()
}

// MARK: - UploadServiceError

enum UploadServiceError: LocalizedError {
    case insufficientStorage
    case uploadFailed(String)
    case cancelled
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .insufficientStorage:
            return "Not enough storage space on server"
        case .uploadFailed(let message):
            return "Upload failed: \(message)"
        case .cancelled:
            return "Upload cancelled"
        case .networkError(let message):
            return "Network error: \(message)"
        }
    }
}
