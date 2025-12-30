import Foundation

// MARK: - FileService

@MainActor
protocol FileService {
    func browse(path: String) async throws -> BrowseResponse
    func createFolder(name: String, at path: String) async throws
    func download(file: FileItem) async throws -> URL
    func getStorageStatus() async throws -> StorageStatus
    func getThumbnailURL(for file: FileItem, size: Int) -> URL?
}

// MARK: - FileServiceError

enum FileServiceError: LocalizedError, Equatable {
    case notFound
    case folderExists
    case insufficientStorage
    case permissionDenied
    case networkError(String)
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "File or folder not found"
        case .folderExists:
            return "A folder with this name already exists"
        case .insufficientStorage:
            return "Not enough storage space available"
        case .permissionDenied:
            return "You don't have permission to perform this action"
        case .networkError(let message):
            return "Network error: \(message)"
        case .serverError(let message):
            return message
        }
    }
}
