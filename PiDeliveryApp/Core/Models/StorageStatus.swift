import Foundation

// MARK: - StorageStatus

struct StorageStatus: Codable, Sendable {
    let success: Bool
    let status: String
    let storage: StorageInfo
    let config: StorageConfig

    var canUpload: Bool {
        storage.canUpload
    }

    var availableSpace: String {
        ByteCountFormatter.string(fromByteCount: storage.availableBytes, countStyle: .file)
    }

    var usedSpace: String {
        ByteCountFormatter.string(fromByteCount: storage.totalSizeBytes, countStyle: .file)
    }

    var usagePercentage: Double {
        storage.diskPercent
    }
}

// MARK: - StorageInfo

struct StorageInfo: Codable, Sendable {
    let totalFiles: Int
    let totalSizeBytes: Int64
    let availableBytes: Int64
    let pendingUploadsBytes: Int64
    let diskPercent: Double
    let canUpload: Bool

    enum CodingKeys: String, CodingKey {
        case totalFiles = "total_files"
        case totalSizeBytes = "total_size_bytes"
        case availableBytes = "available_bytes"
        case pendingUploadsBytes = "pending_uploads_bytes"
        case diskPercent = "disk_percent"
        case canUpload = "can_upload"
    }
}

// MARK: - StorageConfig

struct StorageConfig: Codable, Sendable {
    let maxUploadSize: Int64
    let storagePath: String
    let spaceBasedLimits: Bool

    enum CodingKeys: String, CodingKey {
        case maxUploadSize = "max_upload_size"
        case storagePath = "storage_path"
        case spaceBasedLimits = "space_based_limits"
    }
}
