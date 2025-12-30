import Foundation
import Photos

// MARK: - PreviewDependencies

/// Provides mock services for SwiftUI previews and testing
///
/// Usage in preview:
/// ```swift
/// #Preview {
///     SomeView(viewModel: SomeViewModel(
///         authService: PreviewDependencies.shared.authService
///     ))
/// }
/// ```
@MainActor
final class PreviewDependencies {

    // MARK: - Singleton

    static let shared = PreviewDependencies()

    // MARK: - Services

    let authService: MockAuthService
    let fileService: MockFileService
    let uploadService: MockUploadService
    let photoService: MockPhotoService
    let discoveryService: MockDiscoveryService

    // MARK: - Initialization

    private init() {
        self.authService = MockAuthService(isAuthenticated: true)
        self.fileService = MockFileService()
        self.uploadService = MockUploadService()
        self.photoService = MockPhotoService()
        self.discoveryService = MockDiscoveryService()
    }

    // MARK: - Factory Methods

    /// Creates dependencies with an unauthenticated user
    static func unauthenticated() -> PreviewDependencies {
        let deps = PreviewDependencies()
        deps.authService.mockUser = nil
        return deps
    }

    /// Creates dependencies with an admin user
    static func admin() -> PreviewDependencies {
        let deps = PreviewDependencies()
        deps.authService.mockUser = .mockAdmin
        return deps
    }

    /// Creates dependencies that will fail API calls
    static func failing() -> PreviewDependencies {
        let deps = PreviewDependencies()
        deps.authService.shouldSucceed = false
        deps.fileService.shouldSucceed = false
        deps.uploadService.shouldSucceed = false
        deps.photoService.shouldSucceed = false
        deps.discoveryService.shouldSucceed = false
        return deps
    }

    /// Creates dependencies with an active upload in progress
    static func uploading() -> PreviewDependencies {
        let deps = PreviewDependencies()
        // Simulate an active upload batch
        return deps
    }

    /// Creates dependencies with low storage space
    static func lowStorage() -> PreviewDependencies {
        let deps = PreviewDependencies()
        // Configure for low storage scenario
        return deps
    }

    /// Creates dependencies with no servers discovered
    static func noServers() -> PreviewDependencies {
        let deps = PreviewDependencies()
        deps.discoveryService.mockServers = []
        deps.discoveryService.autoDiscoverServers = false
        return deps
    }

    /// Creates dependencies with photo access denied
    static func photoAccessDenied() -> PreviewDependencies {
        let deps = PreviewDependencies()
        deps.photoService.authorizationStatus = .denied
        return deps
    }

    // MARK: - Reset

    /// Resets all mock services to default state
    func reset() {
        authService.mockUser = .mock
        authService.shouldSucceed = true
        fileService.shouldSucceed = true
        fileService.mockFiles = FileItem.mockFiles
        fileService.mockFolders = FileItem.mockFolders
        uploadService.reset()
        photoService.reset()
        discoveryService.reset()
    }
}

// MARK: - Preview Modifiers

#if DEBUG
import SwiftUI

extension View {
    /// Injects preview dependencies for SwiftUI previews
    func withPreviewDependencies(_ deps: PreviewDependencies = .shared) -> some View {
        self
    }
}
#endif
