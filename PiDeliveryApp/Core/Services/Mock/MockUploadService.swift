import Foundation
import Photos

// MARK: - MockUploadService

@MainActor
final class MockUploadService: UploadService {

    // MARK: - Configuration

    var shouldSucceed = true
    var simulatedDelay: TimeInterval = 0.1
    var simulateProgress = true

    // MARK: - State

    private(set) var activeBatch: UploadBatch?
    private(set) var recentUploads: [UploadTask] = []

    // MARK: - Call Tracking

    var uploadCallCount = 0
    var cancelCallCount = 0
    var lastUploadedFolder: String?
    var lastUploadedAssetCount: Int?

    // MARK: - UploadService Methods

    func upload(photos: [PHAsset], to folder: String) async throws {
        uploadCallCount += 1
        lastUploadedFolder = folder
        lastUploadedAssetCount = photos.count

        guard shouldSucceed else {
            throw UploadServiceError.uploadFailed("Mock upload failed")
        }

        // Create batch
        let tasks = photos.enumerated().map { index, asset in
            UploadTask(
                assetIdentifier: asset.localIdentifier,
                fileName: "photo_\(index).jpg",
                fileSize: Int64.random(in: 100_000...5_000_000),
                folder: folder
            )
        }

        activeBatch = UploadBatch(
            id: UUID(),
            folder: folder,
            createdAt: Date(),
            tasks: tasks
        )

        // Simulate upload progress
        if simulateProgress {
            for i in 0..<tasks.count {
                try await Task.sleep(for: .seconds(simulatedDelay))
                activeBatch?.tasks[i].status = .uploading
                activeBatch?.tasks[i].progress = 0.5

                try await Task.sleep(for: .seconds(simulatedDelay))
                activeBatch?.tasks[i].status = .completed
                activeBatch?.tasks[i].progress = 1.0
            }
        }

        recentUploads.append(contentsOf: activeBatch?.tasks ?? [])
        activeBatch = nil
    }

    func cancelUpload(_ taskID: UUID) {
        cancelCallCount += 1
        if let index = activeBatch?.tasks.firstIndex(where: { $0.id == taskID }) {
            activeBatch?.tasks[index].status = .cancelled
        }
    }

    func cancelAll() {
        cancelCallCount += 1
        activeBatch?.tasks.indices.forEach { index in
            if activeBatch?.tasks[index].status == .uploading ||
               activeBatch?.tasks[index].status == .pending {
                activeBatch?.tasks[index].status = .cancelled
            }
        }
    }

    func retryFailed() {
        // Re-queue failed tasks
        activeBatch?.tasks.indices.forEach { index in
            if activeBatch?.tasks[index].status == .failed {
                activeBatch?.tasks[index].status = .pending
                activeBatch?.tasks[index].progress = 0
                activeBatch?.tasks[index].error = nil
            }
        }
    }

    func clearCompleted() {
        recentUploads.removeAll { $0.isComplete }
    }

    // MARK: - Test Helpers

    func reset() {
        activeBatch = nil
        recentUploads = []
        uploadCallCount = 0
        cancelCallCount = 0
        lastUploadedFolder = nil
        lastUploadedAssetCount = nil
    }
}

// MARK: - Mock Data

extension UploadTask {
    static var mockPending: UploadTask {
        UploadTask(
            assetIdentifier: "mock-asset-1",
            fileName: "photo_001.jpg",
            fileSize: 2_500_000,
            folder: "Photos"
        )
    }

    static var mockUploading: UploadTask {
        UploadTask(
            assetIdentifier: "mock-asset-2",
            fileName: "photo_002.jpg",
            fileSize: 3_200_000,
            folder: "Photos",
            status: .uploading,
            progress: 0.65
        )
    }

    static var mockCompleted: UploadTask {
        UploadTask(
            assetIdentifier: "mock-asset-3",
            fileName: "photo_003.jpg",
            fileSize: 1_800_000,
            folder: "Photos",
            status: .completed,
            progress: 1.0
        )
    }

    static var mockFailed: UploadTask {
        UploadTask(
            assetIdentifier: "mock-asset-4",
            fileName: "photo_004.jpg",
            fileSize: 4_100_000,
            folder: "Photos",
            status: .failed,
            progress: 0.3,
            error: "Connection lost"
        )
    }
}

extension UploadBatch {
    static var mock: UploadBatch {
        UploadBatch(
            id: UUID(),
            folder: "Photos",
            createdAt: Date(),
            tasks: [
                .mockCompleted,
                .mockCompleted,
                .mockUploading,
                .mockPending,
                .mockPending
            ]
        )
    }
}
