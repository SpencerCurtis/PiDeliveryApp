import Foundation

// MARK: - MockAuthService

@MainActor
final class MockAuthService: AuthService {

    // MARK: - Configuration

    var shouldSucceed = true
    var simulatedDelay: TimeInterval = 0.5
    var mockUser: AuthUser?

    // MARK: - AuthService Properties

    var isAuthenticated: Bool { mockUser != nil }

    var currentUser: AuthUser? { mockUser }

    // MARK: - Initialization

    init(isAuthenticated: Bool = false) {
        if isAuthenticated {
            mockUser = .mock
        }
    }

    // MARK: - AuthService Methods

    func getAuthStatus() async throws -> AuthStatusResponse {
        try await simulateNetwork()

        return AuthStatusResponse.mock(isAuthenticated: isAuthenticated)
    }

    func register(username: String, password: String) async throws {
        try await simulateNetwork()

        guard shouldSucceed else {
            throw AuthError.serverError("Registration failed")
        }

        mockUser = AuthUser(
            id: UUID().uuidString,
            username: username,
            isAdmin: true,
            roles: ["admin"],
            permissions: ["service.filevault.read", "service.filevault.write"]
        )
    }

    func login(username: String, password: String) async throws {
        try await simulateNetwork()

        guard shouldSucceed else {
            throw AuthError.invalidCredentials
        }

        mockUser = AuthUser(
            id: UUID().uuidString,
            username: username,
            isAdmin: false,
            roles: ["user"],
            permissions: ["service.filevault.read", "service.filevault.write"]
        )
    }

    func logout() async {
        mockUser = nil
    }

    func refreshTokenIfNeeded() async throws {
        // No-op for mock
    }

    // MARK: - Private

    private func simulateNetwork() async throws {
        try await Task.sleep(for: .seconds(simulatedDelay))
    }
}

// MARK: - Mock Data Extensions

extension AuthUser {
    static var mock: AuthUser {
        AuthUser(
            id: "mock-user-id",
            username: "testuser",
            isAdmin: false,
            roles: ["user"],
            permissions: ["service.filevault.read", "service.filevault.write"]
        )
    }

    static var mockAdmin: AuthUser {
        AuthUser(
            id: "mock-admin-id",
            username: "admin",
            isAdmin: true,
            roles: ["admin"],
            permissions: ["*"]
        )
    }
}

extension AuthStatusResponse {
    static func mock(isAuthenticated: Bool) -> AuthStatusResponse {
        // Create using JSONDecoder since init is private
        let json: [String: Any] = [
            "enabled": true,
            "user": isAuthenticated ? [
                "id": "mock-user-id",
                "username": "testuser",
                "display_name": "Test User",
                "is_active": true,
                "is_admin": false
            ] : NSNull(),
            "anonymous_permissions": [],
            "is_first_user": false
        ]

        let data = try! JSONSerialization.data(withJSONObject: json)
        return try! JSONDecoder().decode(AuthStatusResponse.self, from: data)
    }
}
