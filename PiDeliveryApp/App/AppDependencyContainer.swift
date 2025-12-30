import Foundation

// MARK: - DependencyContainer Protocol

@MainActor
protocol DependencyContainer {
    var authService: AuthService { get }
    var fileService: FileService { get }
    var photoService: PhotoService { get }
    var uploadService: UploadService { get }
    var discoveryService: DiscoveryService { get }
    var keychainManager: KeychainManager { get }
    var userSettings: UserSettings { get }
}

// MARK: - AppDependencyContainer

@MainActor
final class AppDependencyContainer: DependencyContainer {

    // MARK: - Properties

    let keychainManager: KeychainManager
    let userSettings: UserSettings

    private lazy var apiClient: APIClient = APIClient(
        baseURL: userSettings.serverURL,
        keychainManager: keychainManager
    )

    lazy var authService: AuthService = LiveAuthService(
        apiClient: apiClient,
        keychainManager: keychainManager
    )

    lazy var fileService: FileService = LiveFileService(
        apiClient: apiClient
    )

    lazy var photoService: PhotoService = LivePhotoService()

    lazy var uploadService: UploadService = LiveUploadService(
        apiClient: apiClient,
        userSettings: userSettings,
        photoService: photoService
    )

    lazy var discoveryService: DiscoveryService = LiveDiscoveryService()

    // MARK: - Initialization

    init() {
        self.keychainManager = KeychainManager()
        self.userSettings = UserSettings()
    }
}

// MARK: - UserSettings

@Observable
@MainActor
final class UserSettings {
    private let defaults = UserDefaults.standard

    var serverURL: URL {
        get {
            if let urlString = defaults.string(forKey: "serverURL"),
               let url = URL(string: urlString) {
                return url
            }
            return URL(string: "http://pidelivery.local:8000")!
        }
        set {
            defaults.set(newValue.absoluteString, forKey: "serverURL")
        }
    }

    var userFolder: String {
        get { defaults.string(forKey: "userFolder") ?? "" }
        set { defaults.set(newValue, forKey: "userFolder") }
    }

    var userName: String {
        get { defaults.string(forKey: "userName") ?? "" }
        set { defaults.set(newValue, forKey: "userName") }
    }

    var isAutoBackupEnabled: Bool {
        get { defaults.bool(forKey: "isAutoBackupEnabled") }
        set { defaults.set(newValue, forKey: "isAutoBackupEnabled") }
    }

    var lastSyncDate: Date? {
        get { defaults.object(forKey: "lastSyncDate") as? Date }
        set { defaults.set(newValue, forKey: "lastSyncDate") }
    }

    var hasCompletedOnboarding: Bool {
        userFolder.isEmpty == false && serverURL.host != nil
    }
}
