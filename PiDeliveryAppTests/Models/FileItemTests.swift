//
//  FileItemTests.swift
//  PiDeliveryAppTests
//
//  Tests for FileItem model
//

import Testing
import Foundation
@testable import PiDeliveryApp

// MARK: - FileItem Property Tests

@Suite("FileItem Properties")
struct FileItemPropertyTests {

    @Test("isFolder returns true for folder type")
    func testIsFolderTrue() {
        let folder = FileItem(
            id: "1",
            name: "Photos",
            path: "Photos",
            type: .folder,
            size: nil,
            modified: nil,
            mimeType: nil,
            hasThumbnail: false
        )

        #expect(folder.isFolder == true)
    }

    @Test("isFolder returns false for file type")
    func testIsFolderFalse() {
        let file = FileItem(
            id: "1",
            name: "photo.jpg",
            path: "Photos/photo.jpg",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "image/jpeg",
            hasThumbnail: true
        )

        #expect(file.isFolder == false)
    }

    @Test("displaySize formats bytes correctly")
    func testDisplaySize() {
        let file = FileItem(
            id: "1",
            name: "large.zip",
            path: "large.zip",
            type: .file,
            size: 2_500_000,
            modified: nil,
            mimeType: "application/zip",
            hasThumbnail: false
        )

        #expect(file.displaySize.contains("MB") || file.displaySize.contains("2"))
    }

    @Test("displaySize returns empty for nil size")
    func testDisplaySizeNil() {
        let folder = FileItem(
            id: "1",
            name: "Folder",
            path: "Folder",
            type: .folder,
            size: nil,
            modified: nil,
            mimeType: nil,
            hasThumbnail: false
        )

        #expect(folder.displaySize == "")
    }
}

// MARK: - Icon Name Tests

@Suite("FileItem Icon Names")
struct FileItemIconTests {

    @Test("Folder has folder icon")
    func testFolderIcon() {
        let folder = FileItem(
            id: "1",
            name: "Folder",
            path: "Folder",
            type: .folder,
            size: nil,
            modified: nil,
            mimeType: nil,
            hasThumbnail: false
        )

        #expect(folder.iconName == "folder.fill")
    }

    @Test("Image file has photo icon")
    func testImageIcon() {
        let file = FileItem(
            id: "1",
            name: "photo.jpg",
            path: "photo.jpg",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "image/jpeg",
            hasThumbnail: true
        )

        #expect(file.iconName == "photo")
    }

    @Test("Video file has film icon")
    func testVideoIcon() {
        let file = FileItem(
            id: "1",
            name: "video.mp4",
            path: "video.mp4",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "video/mp4",
            hasThumbnail: true
        )

        #expect(file.iconName == "film")
    }

    @Test("Audio file has music icon")
    func testAudioIcon() {
        let file = FileItem(
            id: "1",
            name: "song.mp3",
            path: "song.mp3",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "audio/mpeg",
            hasThumbnail: false
        )

        #expect(file.iconName == "music.note")
    }

    @Test("PDF file has richtext icon")
    func testPDFIcon() {
        let file = FileItem(
            id: "1",
            name: "document.pdf",
            path: "document.pdf",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "application/pdf",
            hasThumbnail: false
        )

        #expect(file.iconName == "doc.richtext")
    }

    @Test("Zip file has zipper icon")
    func testZipIcon() {
        let file = FileItem(
            id: "1",
            name: "archive.zip",
            path: "archive.zip",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "application/zip",
            hasThumbnail: false
        )

        #expect(file.iconName == "doc.zipper")
    }

    @Test("Unknown file has default doc icon")
    func testDefaultIcon() {
        let file = FileItem(
            id: "1",
            name: "unknown.xyz",
            path: "unknown.xyz",
            type: .file,
            size: 1000,
            modified: nil,
            mimeType: "application/octet-stream",
            hasThumbnail: false
        )

        #expect(file.iconName == "doc")
    }
}

// MARK: - BrowseResponse Tests

@Suite("BrowseResponse")
struct BrowseResponseTests {

    @Test("allItems combines folders and files")
    func testAllItems() {
        let response = BrowseResponse(
            currentPath: "",
            parentFolder: nil,
            files: FileItem.mockFiles,
            folders: FileItem.mockFolders,
            totalFiles: 3,
            totalSize: 1000
        )

        #expect(response.allItems.count == response.files.count + response.folders.count)
    }

    @Test("Decodes from JSON correctly")
    func testDecoding() throws {
        let json = """
        {
            "current_path": "Photos",
            "parent_folder": "",
            "files": [],
            "folders": [],
            "total_files": 0,
            "total_size": 0
        }
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(BrowseResponse.self, from: data)

        #expect(response.currentPath == "Photos")
        #expect(response.parentFolder == "")
    }
}
