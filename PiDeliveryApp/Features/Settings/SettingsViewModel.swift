import Foundation

// MARK: - SettingsViewModel

@Observable
@MainActor
final class SettingsViewModel {

    // MARK: - Observable State

    var isAutoBackupEnabled: Bool {
        didSet {
            container.userSettings.isAutoBackupEnabled = isAutoBackupEnabled
        }
    }

    var isShowingServerChange = false
    var isShowingLogout = false

    // MARK: - Computed Properties

    var userName: String {
        container.userSettings.userName
    }

    var userFolder: String {
        container.userSettings.userFolder
    }

    var serverURL: String {
        container.userSettings.serverURL.absoluteString
    }

    var lastSyncText: String {
        guard let date = container.userSettings.lastSyncDate else {
            return "Never"
        }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    var isAuthenticated: Bool {
        container.keychainManager.hasValidToken
    }

    // MARK: - Dependencies

    private let container: AppDependencyContainer

    // MARK: - Initialization

    init(container: AppDependencyContainer) {
        self.container = container
        self.isAutoBackupEnabled = container.userSettings.isAutoBackupEnabled
    }

    // MARK: - Public Methods

    func logout() async {
        await container.authService.logout()
    }

    func resetOnboarding() {
        container.userSettings.userFolder = ""
        container.userSettings.userName = ""
        container.keychainManager.clearTokens()
        UserDefaults.standard.set(false, forKey: "isOnboardingComplete")
    }
}
