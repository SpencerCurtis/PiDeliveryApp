import Foundation

// MARK: - UploadTask

struct UploadTask: Identifiable, Sendable {
    let id: UUID
    let assetIdentifier: String
    var fileName: String
    var fileSize: Int64
    let folder: String
    let createdAt: Date
    var status: UploadStatus
    var progress: Double
    var error: String?

    // MARK: - Computed Properties

    var displaySize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }

    var isComplete: Bool {
        status == .completed
    }

    var isFailed: Bool {
        status == .failed
    }

    var isInProgress: Bool {
        status == .uploading
    }

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        assetIdentifier: String,
        fileName: String,
        fileSize: Int64,
        folder: String,
        createdAt: Date = Date(),
        status: UploadStatus = .pending,
        progress: Double = 0,
        error: String? = nil
    ) {
        self.id = id
        self.assetIdentifier = assetIdentifier
        self.fileName = fileName
        self.fileSize = fileSize
        self.folder = folder
        self.createdAt = createdAt
        self.status = status
        self.progress = progress
        self.error = error
    }
}

// MARK: - UploadStatus

enum UploadStatus: String, Sendable, Codable {
    case pending
    case uploading
    case completed
    case failed
    case cancelled
}

// MARK: - UploadBatch

struct UploadBatch: Identifiable, Sendable {
    let id: UUID
    let folder: String
    let createdAt: Date
    var tasks: [UploadTask]

    var totalCount: Int {
        tasks.count
    }

    var completedCount: Int {
        tasks.filter { $0.isComplete }.count
    }

    var failedCount: Int {
        tasks.filter { $0.isFailed }.count
    }

    var overallProgress: Double {
        guard !tasks.isEmpty else { return 0 }
        return tasks.reduce(0) { $0 + $1.progress } / Double(tasks.count)
    }

    var isComplete: Bool {
        tasks.allSatisfy { $0.isComplete || $0.isFailed }
    }
}
