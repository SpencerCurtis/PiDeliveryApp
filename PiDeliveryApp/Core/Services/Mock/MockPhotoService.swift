import Foundation
import Photos

// MARK: - MockPhotoService

@MainActor
final class MockPhotoService: PhotoService {

    // MARK: - Configuration

    var authorizationStatus: PHAuthorizationStatus = .authorized
    var shouldSucceed = true
    var simulatedDelay: TimeInterval = 0.1

    // MARK: - Mock Data

    var mockAlbums: [PHAssetCollection] = []
    var mockAssets: [PHAsset] = []

    // MARK: - Call Tracking

    var requestAuthorizationCallCount = 0
    var fetchAlbumsCallCount = 0
    var fetchPhotosCallCount = 0
    var fetchRecentPhotosCallCount = 0
    var getPhotoDataCallCount = 0

    // MARK: - PhotoService Methods

    func requestAuthorization() async -> PHAuthorizationStatus {
        requestAuthorizationCallCount += 1
        try? await Task.sleep(for: .seconds(simulatedDelay))
        return authorizationStatus
    }

    func fetchAlbums() async throws -> [PHAssetCollection] {
        fetchAlbumsCallCount += 1
        try await simulateNetwork()

        guard shouldSucceed else {
            throw PhotoServiceError.accessDenied
        }

        return mockAlbums
    }

    func fetchPhotos(from album: PHAssetCollection?) async throws -> [PHAsset] {
        fetchPhotosCallCount += 1
        try await simulateNetwork()

        guard shouldSucceed else {
            throw PhotoServiceError.accessDenied
        }

        return mockAssets
    }

    func fetchRecentPhotos(since date: Date?) async throws -> [PHAsset] {
        fetchRecentPhotosCallCount += 1
        try await simulateNetwork()

        guard shouldSucceed else {
            throw PhotoServiceError.accessDenied
        }

        // Filter by date if provided
        if let date {
            // In mock, just return all assets (real implementation would filter)
            return mockAssets
        }
        return mockAssets
    }

    func getPhotoData(for asset: PHAsset) async throws -> PhotoData {
        getPhotoDataCallCount += 1
        try await simulateNetwork()

        guard shouldSucceed else {
            throw PhotoServiceError.exportFailed
        }

        return PhotoData.mock
    }

    // MARK: - Private

    private func simulateNetwork() async throws {
        try await Task.sleep(for: .seconds(simulatedDelay))
    }

    // MARK: - Test Helpers

    func reset() {
        requestAuthorizationCallCount = 0
        fetchAlbumsCallCount = 0
        fetchPhotosCallCount = 0
        fetchRecentPhotosCallCount = 0
        getPhotoDataCallCount = 0
    }
}

// MARK: - Mock Data

extension PhotoData {
    static var mock: PhotoData {
        PhotoData(
            data: "Mock photo data".data(using: .utf8)!,
            fileName: "IMG_0001.jpg",
            fileSize: 2_500_000,
            creationDate: Date(),
            uniformTypeIdentifier: "public.jpeg"
        )
    }

    static func mock(
        fileName: String,
        fileSize: Int64 = 2_500_000,
        type: String = "public.jpeg"
    ) -> PhotoData {
        PhotoData(
            data: Data(count: Int(fileSize)),
            fileName: fileName,
            fileSize: fileSize,
            creationDate: Date(),
            uniformTypeIdentifier: type
        )
    }
}
