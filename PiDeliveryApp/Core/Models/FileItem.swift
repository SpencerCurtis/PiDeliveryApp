import Foundation

// MARK: - FileItem

struct FileItem: Identifiable, Equatable, Hashable, Sendable, Codable {
    let id: String
    let name: String
    let path: String
    let type: FileItemType
    let size: Int64?
    let modified: Date?
    let mimeType: String?
    let hasThumbnail: Bool

    // MARK: - Computed Properties

    var isFolder: Bool {
        type == .folder
    }

    var displaySize: String {
        guard let size else { return "" }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    var displayDate: String {
        guard let modified else { return "" }
        return modified.formatted(date: .abbreviated, time: .shortened)
    }

    var iconName: String {
        switch type {
        case .folder:
            return "folder.fill"
        case .file:
            return iconForMimeType
        }
    }

    private var iconForMimeType: String {
        guard let mimeType else { return "doc" }

        if mimeType.hasPrefix("image/") {
            return "photo"
        } else if mimeType.hasPrefix("video/") {
            return "film"
        } else if mimeType.hasPrefix("audio/") {
            return "music.note"
        } else if mimeType.contains("pdf") {
            return "doc.richtext"
        } else if mimeType.contains("zip") || mimeType.contains("compressed") {
            return "doc.zipper"
        } else {
            return "doc"
        }
    }
}

// MARK: - FileItemType

enum FileItemType: String, Codable, Sendable {
    case file
    case folder
}

// MARK: - BrowseResponse

struct BrowseResponse: Codable, Sendable {
    let currentPath: String
    let parentFolder: String?
    let files: [FileItem]
    let folders: [FileItem]
    let totalFiles: Int
    let totalSize: Int64

    enum CodingKeys: String, CodingKey {
        case currentPath = "current_path"
        case parentFolder = "parent_folder"
        case files
        case folders
        case totalFiles = "total_files"
        case totalSize = "total_size"
    }

    var allItems: [FileItem] {
        folders + files
    }
}
