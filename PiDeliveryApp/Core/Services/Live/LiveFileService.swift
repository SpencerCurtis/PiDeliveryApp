import Foundation

// MARK: - LiveFileService

@MainActor
final class LiveFileService: FileService {

    // MARK: - Dependencies

    private let apiClient: APIClient

    // MARK: - Initialization

    init(apiClient: APIClient) {
        self.apiClient = apiClient
    }

    // MARK: - FileService

    func browse(path: String) async throws -> BrowseResponse {
        try await apiClient.request(.browse(path: path))
    }

    func createFolder(
        name: String,
        at path: String
    ) async throws {
        let _: CreateFolderResponse = try await apiClient.request(
            .createFolder(name: name, path: path)
        )
    }

    func download(file: FileItem) async throws -> URL {
        let data = try await apiClient.requestRaw(.download(path: file.path))

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(file.name)

        try data.write(to: tempURL)
        return tempURL
    }

    func getStorageStatus() async throws -> StorageStatus {
        try await apiClient.request(.storageStatus)
    }

    func getThumbnailURL(
        for file: FileItem,
        size: Int
    ) -> URL? {
        guard file.hasThumbnail else { return nil }
        return apiClient.buildURL(for: .thumbnail(path: file.path, size: size))
    }
}

// MARK: - CreateFolderResponse

private struct CreateFolderResponse: Codable, Sendable {
    let success: Bool
    let folder: String
}
