import Foundation
import Photos

// MARK: - OnboardingViewModel

@Observable
@MainActor
final class OnboardingViewModel {

    // MARK: - Observable State

    var currentStep: OnboardingStep = .welcome
    var serverURL: URL?

    // Auth fields
    var username = ""
    var password = ""
    var isFirstUser = false
    var isNewUser = false  // Toggle for existing user login vs new user registration
    var authStatusChecked = false

    var isLoading = false
    var error: Error?

    // MARK: - Computed Properties

    var canProceed: Bool {
        switch currentStep {
        case .welcome:
            return true
        case .serverDiscovery:
            return serverURL != nil
        case .login:
            return !username.isEmpty && !password.isEmpty && password.count >= 8
        case .photoAccess:
            return true
        case .complete:
            return true
        }
    }

    var isShowingError: Bool {
        error != nil
    }

    var shouldRegister: Bool {
        isFirstUser || isNewUser
    }

    var loginButtonTitle: String {
        shouldRegister ? "Create Account" : "Sign In"
    }

    var loginSubtitle: String {
        if isFirstUser {
            return "Create the first account to get started"
        } else if isNewUser {
            return "Create a new account"
        } else {
            return "Sign in to your account"
        }
    }

    var toggleAuthModeTitle: String {
        if isFirstUser {
            return ""  // No toggle for first user
        } else if isNewUser {
            return "Already have an account? Sign in"
        } else {
            return "New user? Create an account"
        }
    }

    // MARK: - Dependencies

    private let container: AppDependencyContainer

    // MARK: - Initialization

    init(container: AppDependencyContainer) {
        self.container = container
    }

    // MARK: - Public Methods

    func proceedToNextStep() async {
        error = nil

        switch currentStep {
        case .welcome:
            currentStep = .serverDiscovery

        case .serverDiscovery:
            guard let url = serverURL else { return }
            container.userSettings.serverURL = url
            await checkAuthStatus()
            currentStep = .login

        case .login:
            await performAuth()

        case .photoAccess:
            currentStep = .complete

        case .complete:
            break
        }
    }

    func selectServer(_ server: DiscoveredServer) {
        serverURL = server.url
    }

    func setManualURL(_ urlString: String) {
        var cleanURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)

        // Add http:// if missing
        if !cleanURL.hasPrefix("http://") && !cleanURL.hasPrefix("https://") {
            cleanURL = "http://\(cleanURL)"
        }

        // Add port if missing
        if let url = URL(string: cleanURL), url.port == nil {
            cleanURL = cleanURL + ":8000"
        }

        serverURL = URL(string: cleanURL)
    }

    func requestPhotoAccess() async {
        let status = await container.photoService.requestAuthorization()

        switch status {
        case .authorized, .limited:
            currentStep = .complete
        case .denied, .restricted:
            error = PhotoServiceError.accessDenied
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func toggleAuthMode() {
        guard !isFirstUser else { return }  // Can't toggle for first user
        isNewUser.toggle()
        error = nil  // Clear any previous errors
    }

    // MARK: - Private Methods

    private func checkAuthStatus() async {
        isLoading = true
        defer {
            isLoading = false
            authStatusChecked = true
        }

        do {
            let status: AuthStatusResponse = try await container.authService.getAuthStatus()
            isFirstUser = status.isFirstUser
        } catch {
            // If we can't check, assume not first user (require login)
            isFirstUser = false
        }
    }

    private func performAuth() async {
        isLoading = true
        defer { isLoading = false }

        do {
            if shouldRegister {
                // Register new user (first user or new registration)
                try await container.authService.register(
                    username: username,
                    password: password
                )
            }

            // Login (whether new or existing user)
            try await container.authService.login(
                username: username,
                password: password
            )

            // Store username as the user's folder
            container.userSettings.userName = username
            container.userSettings.userFolder = username

            // Create user folder
            await createUserFolder()

        } catch {
            self.error = error
        }
    }

    private func createUserFolder() async {
        let folderName = username.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            try await container.fileService.createFolder(name: folderName, at: "")
            currentStep = .photoAccess
        } catch let error as FileServiceError where error == .folderExists {
            // Folder already exists, that's fine
            currentStep = .photoAccess
        } catch {
            // Don't fail onboarding if folder creation fails - user is logged in
            currentStep = .photoAccess
        }
    }
}

// MARK: - OnboardingStep

enum OnboardingStep: Int, CaseIterable {
    case welcome
    case serverDiscovery
    case login
    case photoAccess
    case complete

    var title: String {
        switch self {
        case .welcome:
            return "Welcome"
        case .serverDiscovery:
            return "Find Your Server"
        case .login:
            return "Sign In"
        case .photoAccess:
            return "Photo Access"
        case .complete:
            return "All Set!"
        }
    }

    var subtitle: String {
        switch self {
        case .welcome:
            return "Back up your photos and access your files"
        case .serverDiscovery:
            return "Connect to your PiDelivery server"
        case .login:
            return "Sign in to your account"
        case .photoAccess:
            return "Allow access to back up photos"
        case .complete:
            return "You're ready to start backing up"
        }
    }
}

