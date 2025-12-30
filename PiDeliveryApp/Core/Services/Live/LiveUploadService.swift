import Foundation
import Photos

// MARK: - LiveUploadService

@Observable
@MainActor
final class LiveUploadService: UploadService {

    // MARK: - Observable State

    private(set) var activeBatch: UploadBatch?
    private(set) var recentUploads: [UploadTask] = []

    // MARK: - Dependencies

    private let apiClient: APIClient
    private let userSettings: UserSettings
    private let photoService: PhotoService

    // MARK: - Private State

    private var cancelledTaskIDs: Set<UUID> = []
    private let maxRecentUploads = 20

    // MARK: - Initialization

    init(
        apiClient: APIClient,
        userSettings: UserSettings,
        photoService: PhotoService
    ) {
        self.apiClient = apiClient
        self.userSettings = userSettings
        self.photoService = photoService
    }

    // MARK: - UploadService

    func upload(
        photos: [PHAsset],
        to folder: String
    ) async throws {
        guard !photos.isEmpty else { return }

        // Create batch
        var tasks = photos.map { asset in
            UploadTask(
                assetIdentifier: asset.localIdentifier,
                fileName: "pending",
                fileSize: 0,
                folder: folder
            )
        }

        activeBatch = UploadBatch(
            id: UUID(),
            folder: folder,
            createdAt: Date(),
            tasks: tasks
        )

        // Process each photo
        for (index, asset) in photos.enumerated() {
            let taskID = tasks[index].id

            // Check for cancellation
            if cancelledTaskIDs.contains(taskID) {
                updateTask(at: index, status: .cancelled)
                continue
            }

            // Update to uploading
            updateTask(at: index, status: .uploading)

            do {
                // Get photo data
                let photoData = try await photoService.getPhotoData(for: asset)

                // Update filename and size
                tasks[index].fileName = photoData.fileName
                tasks[index].fileSize = photoData.fileSize
                activeBatch?.tasks[index] = tasks[index]

                // Upload with progress
                try await apiClient.upload(
                    fileData: photoData.data,
                    fileName: photoData.fileName,
                    folder: folder
                ) { [weak self] progress in
                    Task { @MainActor in
                        self?.updateTask(at: index, progress: progress)
                    }
                }

                // Mark complete
                updateTask(at: index, status: .completed, progress: 1.0)

            } catch {
                updateTask(
                    at: index,
                    status: .failed,
                    error: error.localizedDescription
                )
            }
        }

        // Move completed tasks to recent
        if let batch = activeBatch {
            let completedTasks = batch.tasks.filter { $0.isComplete || $0.isFailed }
            recentUploads.insert(contentsOf: completedTasks, at: 0)

            // Trim recent uploads
            if recentUploads.count > maxRecentUploads {
                recentUploads = Array(recentUploads.prefix(maxRecentUploads))
            }
        }

        // Update last sync date
        userSettings.lastSyncDate = Date()
        activeBatch = nil
    }

    func cancelUpload(_ taskID: UUID) {
        cancelledTaskIDs.insert(taskID)

        if let index = activeBatch?.tasks.firstIndex(where: { $0.id == taskID }) {
            updateTask(at: index, status: .cancelled)
        }
    }

    func cancelAll() {
        guard let batch = activeBatch else { return }

        for task in batch.tasks where !task.isComplete {
            cancelledTaskIDs.insert(task.id)
        }

        activeBatch = nil
    }

    func retryFailed() {
        // Get failed tasks from recent uploads
        let failedTasks = recentUploads.filter { $0.isFailed }

        // Remove from recent
        recentUploads.removeAll { $0.isFailed }

        // Re-queue (would need to fetch assets again by identifier)
        // This is a simplified implementation
        Task {
            for task in failedTasks {
                // In a full implementation, we'd re-fetch the PHAsset
                // and retry the upload
                print("Would retry: \(task.fileName)")
            }
        }
    }

    func clearCompleted() {
        recentUploads.removeAll { $0.isComplete }
    }

    // MARK: - Private Methods

    private func updateTask(
        at index: Int,
        status: UploadStatus? = nil,
        progress: Double? = nil,
        error: String? = nil
    ) {
        guard var batch = activeBatch,
              index < batch.tasks.count else { return }

        if let status {
            batch.tasks[index].status = status
        }
        if let progress {
            batch.tasks[index].progress = progress
        }
        if let error {
            batch.tasks[index].error = error
        }

        activeBatch = batch
    }
}
