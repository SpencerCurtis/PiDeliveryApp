//
//  MockFileServiceTests.swift
//  PiDeliveryAppTests
//
//  Tests for MockFileService
//

import Testing
import Foundation
@testable import PiDeliveryApp

// MARK: - Browse Tests

@Suite("MockFileService Browse")
@MainActor
struct MockFileServiceBrowseTests {

    @Test("Browse returns mock files and folders")
    func testBrowseReturnsData() async throws {
        let service = MockFileService()

        let response = try await service.browse(path: "")

        #expect(!response.files.isEmpty)
        #expect(!response.folders.isEmpty)
    }

    @Test("Browse includes current path")
    func testBrowseIncludesPath() async throws {
        let service = MockFileService()

        let response = try await service.browse(path: "Photos")

        #expect(response.currentPath == "Photos")
    }

    @Test("Browse throws when shouldSucceed is false")
    func testBrowseFailure() async {
        let service = MockFileService()
        service.shouldSucceed = false

        await #expect(throws: FileServiceError.self) {
            _ = try await service.browse(path: "")
        }
    }
}

// MARK: - Create Folder Tests

@Suite("MockFileService Create Folder")
@MainActor
struct MockFileServiceCreateFolderTests {

    @Test("createFolder adds to mock folders")
    func testCreateFolderAddsFolder() async throws {
        let service = MockFileService()
        let initialCount = service.mockFolders.count

        try await service.createFolder(name: "NewFolder", at: "")

        #expect(service.mockFolders.count == initialCount + 1)
    }

    @Test("createFolder creates folder with correct path")
    func testCreateFolderPath() async throws {
        let service = MockFileService()

        try await service.createFolder(name: "SubFolder", at: "Photos")

        let newFolder = service.mockFolders.last
        #expect(newFolder?.path == "Photos/SubFolder")
    }

    @Test("createFolder throws when shouldSucceed is false")
    func testCreateFolderFailure() async {
        let service = MockFileService()
        service.shouldSucceed = false

        await #expect(throws: FileServiceError.self) {
            try await service.createFolder(name: "Test", at: "")
        }
    }
}

// MARK: - Storage Status Tests

@Suite("MockFileService Storage Status")
@MainActor
struct MockFileServiceStorageTests {

    @Test("getStorageStatus returns mock status")
    func testStorageStatus() async throws {
        let service = MockFileService()

        let status = try await service.getStorageStatus()

        #expect(status.success == true)
        #expect(status.storage.canUpload == true)
    }

    @Test("Mock storage has expected values")
    func testMockStorageValues() {
        let status = StorageStatus.mock

        #expect(status.storage.totalFiles == 150)
        #expect(status.storage.diskPercent == 5.0)
    }

    @Test("Mock low space status has high disk percent")
    func testMockLowSpaceValues() {
        let status = StorageStatus.mockLowSpace

        #expect(status.storage.diskPercent == 95.0)
    }
}

// MARK: - Mock Data Tests

@Suite("MockFileService Mock Data")
@MainActor
struct MockFileServiceMockDataTests {

    @Test("Mock files have expected properties")
    func testMockFileProperties() {
        let files = FileItem.mockFiles

        #expect(files.count == 3)
        #expect(files.allSatisfy { $0.type == .file })
    }

    @Test("Mock folders have expected properties")
    func testMockFolderProperties() {
        let folders = FileItem.mockFolders

        #expect(folders.count == 3)
        #expect(folders.allSatisfy { $0.type == .folder })
    }

    @Test("File items have correct icon names")
    func testFileIconNames() {
        let imageFile = FileItem.mockFiles.first { $0.mimeType?.hasPrefix("image/") == true }
        let videoFile = FileItem.mockFiles.first { $0.mimeType?.hasPrefix("video/") == true }

        #expect(imageFile?.iconName == "photo")
        #expect(videoFile?.iconName == "film")
    }

    @Test("Folder items have folder icon")
    func testFolderIconName() {
        let folder = FileItem.mockFolders.first!

        #expect(folder.iconName == "folder.fill")
    }
}

// MARK: - Download Tests

@Suite("MockFileService Download")
@MainActor
struct MockFileServiceDownloadTests {

    @Test("Download returns temp URL")
    func testDownloadReturnsURL() async throws {
        let service = MockFileService()
        let file = FileItem.mockFiles.first!

        let url = try await service.download(file: file)

        #expect(url.lastPathComponent == file.name)
    }

    @Test("getThumbnailURL returns nil for mock")
    func testThumbnailReturnsNil() {
        let service = MockFileService()
        let file = FileItem.mockFiles.first!

        let url = service.getThumbnailURL(for: file, size: 200)

        #expect(url == nil)
    }
}
