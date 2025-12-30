import Foundation

// MARK: - LiveAuthService

@Observable
@MainActor
final class LiveAuthService: AuthService {

    // MARK: - Observable State

    private(set) var isAuthenticated = false
    private(set) var currentUser: AuthUser?

    // MARK: - Dependencies

    private let apiClient: APIClient
    private let keychainManager: KeychainManager

    // MARK: - Initialization

    init(
        apiClient: APIClient,
        keychainManager: KeychainManager
    ) {
        self.apiClient = apiClient
        self.keychainManager = keychainManager
        self.isAuthenticated = keychainManager.hasValidToken
    }

    // MARK: - AuthService

    func getAuthStatus() async throws -> AuthStatusResponse {
        let status: AuthStatusResponse = try await apiClient.request(.authStatus)

        if let userInfo = status.user {
            currentUser = AuthUser(
                id: userInfo.id,
                username: userInfo.username,
                isAdmin: userInfo.isAdmin,
                roles: [],
                permissions: []
            )
            isAuthenticated = true
        } else {
            currentUser = nil
            isAuthenticated = false
        }

        return status
    }

    func register(
        username: String,
        password: String
    ) async throws {
        let _: AuthUser = try await apiClient.request(
            .register(username: username, password: password)
        )
        // Don't set authenticated here - login will be called next
    }

    func login(
        username: String,
        password: String
    ) async throws {
        let response: AuthResponse = try await apiClient.request(
            .login(username: username, password: password)
        )

        keychainManager.saveAuthResponse(response)
        currentUser = response.user
        isAuthenticated = true
    }

    func logout() async {
        do {
            let _: EmptyResponse = try await apiClient.request(.logout)
        } catch {
            // Ignore logout errors, clear tokens anyway
        }

        keychainManager.clearTokens()
        currentUser = nil
        isAuthenticated = false
    }

    func refreshTokenIfNeeded() async throws {
        guard let refreshToken = keychainManager.refreshToken else {
            throw AuthError.tokenExpired
        }

        // Check if token is expired or about to expire
        if let expiry = keychainManager.tokenExpiry,
           expiry > Date().addingTimeInterval(60) {
            return // Token still valid for at least 60 seconds
        }

        let response: AuthResponse = try await apiClient.request(
            .refresh(token: refreshToken)
        )

        keychainManager.saveAuthResponse(response)
        currentUser = response.user
    }
}

// MARK: - EmptyResponse

struct EmptyResponse: Codable, Sendable {}
