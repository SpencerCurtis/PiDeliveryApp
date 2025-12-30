import Foundation

// MARK: - AuthService

@MainActor
protocol AuthService {
    var isAuthenticated: Bool { get }
    var currentUser: AuthUser? { get }

    func getAuthStatus() async throws -> AuthStatusResponse
    func register(username: String, password: String) async throws
    func login(username: String, password: String) async throws
    func logout() async
    func refreshTokenIfNeeded() async throws
}

// MARK: - AuthError

enum AuthError: LocalizedError {
    case invalidCredentials
    case tokenExpired
    case refreshFailed
    case networkError(String)
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid username or password"
        case .tokenExpired:
            return "Session expired. Please log in again."
        case .refreshFailed:
            return "Failed to refresh session"
        case .networkError(let message):
            return "Network error: \(message)"
        case .serverError(let message):
            return message
        }
    }
}
