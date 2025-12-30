import Foundation

// MARK: - FileBrowserViewModel

@Observable
@MainActor
final class FileBrowserViewModel {

    // MARK: - Observable State

    var currentPath: String = ""
    var items: [FileItem] = []
    var isLoading = false
    var error: Error?
    var storageStatus: StorageStatus?

    // MARK: - Selection State

    var selectedItem: FileItem?
    var isShowingPreview = false

    // MARK: - Folder Creation

    var isShowingCreateFolder = false
    var newFolderName = ""
    var isCreatingFolder = false

    // MARK: - Computed Properties

    var breadcrumbs: [Breadcrumb] {
        var crumbs = [Breadcrumb(name: "Home", path: "")]

        if !currentPath.isEmpty {
            let parts = currentPath.split(separator: "/")
            var path = ""
            for part in parts {
                path += (path.isEmpty ? "" : "/") + part
                crumbs.append(Breadcrumb(name: String(part), path: path))
            }
        }

        return crumbs
    }

    var canGoUp: Bool {
        !currentPath.isEmpty
    }

    var isEmpty: Bool {
        items.isEmpty && !isLoading
    }

    var isShowingError: Bool {
        error != nil
    }

    // MARK: - Dependencies

    private let fileService: FileService

    // MARK: - Initialization

    init(fileService: FileService) {
        self.fileService = fileService
    }

    // MARK: - Public Methods

    func loadCurrentFolder() async {
        isLoading = true
        error = nil

        do {
            let response = try await fileService.browse(path: currentPath)
            items = response.allItems
        } catch {
            self.error = error
        }

        isLoading = false
    }

    func loadStorageStatus() async {
        do {
            storageStatus = try await fileService.getStorageStatus()
        } catch {
            // Silently fail for storage status
        }
    }

    func navigate(to item: FileItem) async {
        guard item.isFolder else {
            selectedItem = item
            isShowingPreview = true
            return
        }

        currentPath = item.path
        await loadCurrentFolder()
    }

    func navigate(to path: String) async {
        currentPath = path
        await loadCurrentFolder()
    }

    func goUp() async {
        guard canGoUp else { return }

        let parts = currentPath.split(separator: "/")
        if parts.count > 1 {
            currentPath = parts.dropLast().joined(separator: "/")
        } else {
            currentPath = ""
        }

        await loadCurrentFolder()
    }

    func refresh() async {
        await loadCurrentFolder()
        await loadStorageStatus()
    }

    func createFolder() async {
        let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        isCreatingFolder = true

        do {
            try await fileService.createFolder(name: name, at: currentPath)
            newFolderName = ""
            isShowingCreateFolder = false
            await loadCurrentFolder()
        } catch {
            self.error = error
        }

        isCreatingFolder = false
    }

    func download(_ item: FileItem) async -> URL? {
        do {
            return try await fileService.download(file: item)
        } catch {
            self.error = error
            return nil
        }
    }

    func thumbnailURL(for item: FileItem) -> URL? {
        fileService.getThumbnailURL(for: item, size: 200)
    }
}

// MARK: - Breadcrumb

struct Breadcrumb: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let path: String
}
