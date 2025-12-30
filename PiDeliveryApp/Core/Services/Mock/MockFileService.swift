import Foundation

// MARK: - MockFileService

@MainActor
final class MockFileService: FileService {

    // MARK: - Configuration

    var shouldSucceed = true
    var simulatedDelay: TimeInterval = 0.3
    var mockFiles: [FileItem] = FileItem.mockFiles
    var mockFolders: [FileItem] = FileItem.mockFolders

    // MARK: - FileService Methods

    func browse(path: String) async throws -> BrowseResponse {
        try await simulateNetwork()

        guard shouldSucceed else {
            throw FileServiceError.networkError("Connection failed")
        }

        return BrowseResponse(
            currentPath: path,
            parentFolder: path.isEmpty ? nil : String(path.dropLast(path.split(separator: "/").last?.count ?? 0)),
            files: mockFiles,
            folders: mockFolders,
            totalFiles: mockFiles.count,
            totalSize: mockFiles.compactMap(\.size).reduce(0, +)
        )
    }

    func createFolder(name: String, at path: String) async throws {
        try await simulateNetwork()

        guard shouldSucceed else {
            throw FileServiceError.permissionDenied
        }

        let newFolder = FileItem(
            id: UUID().uuidString,
            name: name,
            path: path.isEmpty ? name : "\(path)/\(name)",
            type: .folder,
            size: nil,
            modified: Date(),
            mimeType: nil,
            hasThumbnail: false
        )
        mockFolders.append(newFolder)
    }

    func download(file: FileItem) async throws -> URL {
        try await simulateNetwork()

        // Return a temp file URL for mock
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(file.name)
        return tempURL
    }

    func getStorageStatus() async throws -> StorageStatus {
        try await simulateNetwork()

        guard shouldSucceed else {
            throw FileServiceError.networkError("Connection failed")
        }

        return .mock
    }

    func getThumbnailURL(for file: FileItem, size: Int) -> URL? {
        // Return nil for mock - no real thumbnails
        nil
    }

    // MARK: - Private

    private func simulateNetwork() async throws {
        try await Task.sleep(for: .seconds(simulatedDelay))
    }
}

// MARK: - Mock Data Extensions

extension FileItem {
    static var mockFiles: [FileItem] {
        [
            FileItem(
                id: "1",
                name: "vacation-photo.jpg",
                path: "Photos/vacation-photo.jpg",
                type: .file,
                size: 2_500_000,
                modified: Date().addingTimeInterval(-86400),
                mimeType: "image/jpeg",
                hasThumbnail: true
            ),
            FileItem(
                id: "2",
                name: "document.pdf",
                path: "Documents/document.pdf",
                type: .file,
                size: 150_000,
                modified: Date().addingTimeInterval(-172800),
                mimeType: "application/pdf",
                hasThumbnail: false
            ),
            FileItem(
                id: "3",
                name: "video-clip.mp4",
                path: "Videos/video-clip.mp4",
                type: .file,
                size: 50_000_000,
                modified: Date().addingTimeInterval(-3600),
                mimeType: "video/mp4",
                hasThumbnail: true
            )
        ]
    }

    static var mockFolders: [FileItem] {
        [
            FileItem(
                id: "f1",
                name: "Photos",
                path: "Photos",
                type: .folder,
                size: nil,
                modified: Date(),
                mimeType: nil,
                hasThumbnail: false
            ),
            FileItem(
                id: "f2",
                name: "Documents",
                path: "Documents",
                type: .folder,
                size: nil,
                modified: Date().addingTimeInterval(-86400),
                mimeType: nil,
                hasThumbnail: false
            ),
            FileItem(
                id: "f3",
                name: "Videos",
                path: "Videos",
                type: .folder,
                size: nil,
                modified: Date().addingTimeInterval(-172800),
                mimeType: nil,
                hasThumbnail: false
            )
        ]
    }
}

extension StorageStatus {
    static var mock: StorageStatus {
        StorageStatus(
            success: true,
            status: "ok",
            storage: StorageInfo(
                totalFiles: 150,
                totalSizeBytes: 5_000_000_000,
                availableBytes: 95_000_000_000,
                pendingUploadsBytes: 0,
                diskPercent: 5.0,
                canUpload: true
            ),
            config: StorageConfig(
                maxUploadSize: 1_000_000_000,
                storagePath: "/storage",
                spaceBasedLimits: true
            )
        )
    }

    static var mockLowSpace: StorageStatus {
        StorageStatus(
            success: true,
            status: "warning",
            storage: StorageInfo(
                totalFiles: 5000,
                totalSizeBytes: 95_000_000_000,
                availableBytes: 5_000_000_000,
                pendingUploadsBytes: 0,
                diskPercent: 95.0,
                canUpload: true
            ),
            config: StorageConfig(
                maxUploadSize: 500_000_000,
                storagePath: "/storage",
                spaceBasedLimits: true
            )
        )
    }
}
