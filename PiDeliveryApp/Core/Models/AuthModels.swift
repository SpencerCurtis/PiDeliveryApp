import Foundation

// MARK: - AuthResponse

struct AuthResponse: Codable, Sendable {
    let accessToken: String
    let refreshToken: String
    let tokenType: String
    let expiresIn: Int
    let user: AuthUser
    let passwordChangeRequired: Bool

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case user
        case passwordChangeRequired = "password_change_required"
    }
}

// MARK: - AuthUser

struct AuthUser: Codable, Sendable {
    let id: String
    let username: String
    let isAdmin: Bool
    let roles: [String]
    let permissions: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case isAdmin = "is_admin"
        case roles
        case permissions
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        username = try container.decode(String.self, forKey: .username)
        isAdmin = try container.decode(Bool.self, forKey: .isAdmin)
        roles = try container.decodeIfPresent([String].self, forKey: .roles) ?? []
        permissions = try container.decodeIfPresent([String].self, forKey: .permissions) ?? []
    }

    init(id: String, username: String, isAdmin: Bool, roles: [String], permissions: [String]) {
        self.id = id
        self.username = username
        self.isAdmin = isAdmin
        self.roles = roles
        self.permissions = permissions
    }
}

// MARK: - AuthStatusResponse

struct AuthStatusResponse: Codable, Sendable {
    let enabled: Bool
    let user: AuthUserInfo?
    let anonymousPermissions: [String]
    let isFirstUser: Bool

    enum CodingKeys: String, CodingKey {
        case enabled
        case user
        case anonymousPermissions = "anonymous_permissions"
        case isFirstUser = "is_first_user"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try container.decode(Bool.self, forKey: .enabled)
        user = try container.decodeIfPresent(AuthUserInfo.self, forKey: .user)
        anonymousPermissions = try container.decode([String].self, forKey: .anonymousPermissions)
        // Default to false if not present (Pi may not include this yet)
        isFirstUser = try container.decodeIfPresent(Bool.self, forKey: .isFirstUser) ?? false
    }
}

// MARK: - AuthUserInfo

struct AuthUserInfo: Codable, Sendable {
    let id: String
    let username: String
    let displayName: String?
    let isActive: Bool
    let isAdmin: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case displayName = "display_name"
        case isActive = "is_active"
        case isAdmin = "is_admin"
    }
}

// MARK: - RegisterRequest

struct RegisterRequest: Codable, Sendable {
    let username: String
    let password: String
    let displayName: String?

    init(username: String, password: String, displayName: String? = nil) {
        self.username = username
        self.password = password
        self.displayName = displayName
    }

    enum CodingKeys: String, CodingKey {
        case username
        case password
        case displayName = "display_name"
    }
}

// MARK: - LoginRequest

struct LoginRequest: Codable, Sendable {
    let username: String
    let password: String
}

// MARK: - RefreshRequest

struct RefreshRequest: Codable, Sendable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}
