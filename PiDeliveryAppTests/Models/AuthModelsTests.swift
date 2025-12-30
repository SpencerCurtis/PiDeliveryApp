//
//  AuthModelsTests.swift
//  PiDeliveryAppTests
//
//  Tests for authentication models
//

import Testing
import Foundation
@testable import PiDeliveryApp

// MARK: - AuthUser Decoding Tests

@Suite("AuthUser Decoding")
struct AuthUserDecodingTests {

    @Test("Decodes complete user")
    func testCompleteUser() throws {
        let json = """
        {
            "id": "user-123",
            "username": "testuser",
            "is_admin": true,
            "roles": ["admin", "user"],
            "permissions": ["read", "write"]
        }
        """
        let data = json.data(using: .utf8)!

        let user = try JSONDecoder().decode(AuthUser.self, from: data)

        #expect(user.id == "user-123")
        #expect(user.username == "testuser")
        #expect(user.isAdmin == true)
        #expect(user.roles == ["admin", "user"])
        #expect(user.permissions == ["read", "write"])
    }

    @Test("Decodes user with missing optional fields")
    func testMissingOptionals() throws {
        let json = """
        {
            "id": "user-123",
            "username": "testuser",
            "is_admin": false
        }
        """
        let data = json.data(using: .utf8)!

        let user = try JSONDecoder().decode(AuthUser.self, from: data)

        #expect(user.id == "user-123")
        #expect(user.roles.isEmpty)
        #expect(user.permissions.isEmpty)
    }

    @Test("Decodes user with null roles and permissions")
    func testNullArrays() throws {
        let json = """
        {
            "id": "user-123",
            "username": "testuser",
            "is_admin": false,
            "roles": null,
            "permissions": null
        }
        """
        let data = json.data(using: .utf8)!

        let user = try JSONDecoder().decode(AuthUser.self, from: data)

        #expect(user.roles.isEmpty)
        #expect(user.permissions.isEmpty)
    }
}

// MARK: - AuthResponse Decoding Tests

@Suite("AuthResponse Decoding")
struct AuthResponseDecodingTests {

    @Test("Decodes complete auth response")
    func testCompleteResponse() throws {
        let json = """
        {
            "access_token": "eyJhbGciOiJIUzI1NiIs...",
            "refresh_token": "refresh-token-123",
            "token_type": "bearer",
            "expires_in": 3600,
            "user": {
                "id": "user-123",
                "username": "testuser",
                "is_admin": false
            },
            "password_change_required": false
        }
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(AuthResponse.self, from: data)

        #expect(response.accessToken.hasPrefix("eyJ"))
        #expect(response.refreshToken == "refresh-token-123")
        #expect(response.tokenType == "bearer")
        #expect(response.expiresIn == 3600)
        #expect(response.user.username == "testuser")
        #expect(response.passwordChangeRequired == false)
    }
}

// MARK: - AuthStatusResponse Decoding Tests

@Suite("AuthStatusResponse Decoding")
struct AuthStatusResponseDecodingTests {

    @Test("Decodes status with authenticated user")
    func testAuthenticatedStatus() throws {
        let json = """
        {
            "enabled": true,
            "user": {
                "id": "user-123",
                "username": "testuser",
                "display_name": "Test User",
                "is_active": true,
                "is_admin": false
            },
            "anonymous_permissions": [],
            "is_first_user": false
        }
        """
        let data = json.data(using: .utf8)!

        let status = try JSONDecoder().decode(AuthStatusResponse.self, from: data)

        #expect(status.enabled == true)
        #expect(status.user != nil)
        #expect(status.user?.username == "testuser")
        #expect(status.isFirstUser == false)
    }

    @Test("Decodes status without user")
    func testUnauthenticatedStatus() throws {
        let json = """
        {
            "enabled": true,
            "user": null,
            "anonymous_permissions": ["read"],
            "is_first_user": true
        }
        """
        let data = json.data(using: .utf8)!

        let status = try JSONDecoder().decode(AuthStatusResponse.self, from: data)

        #expect(status.enabled == true)
        #expect(status.user == nil)
        #expect(status.anonymousPermissions == ["read"])
        #expect(status.isFirstUser == true)
    }

    @Test("Defaults isFirstUser to false when missing")
    func testMissingFirstUser() throws {
        let json = """
        {
            "enabled": true,
            "user": null,
            "anonymous_permissions": []
        }
        """
        let data = json.data(using: .utf8)!

        let status = try JSONDecoder().decode(AuthStatusResponse.self, from: data)

        #expect(status.isFirstUser == false)
    }
}

// MARK: - Request Models Tests

@Suite("Request Models")
struct RequestModelsTests {

    @Test("RegisterRequest encodes correctly")
    func testRegisterRequestEncoding() throws {
        let request = RegisterRequest(
            username: "newuser",
            password: "password123",
            displayName: "New User"
        )

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(request)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        #expect(json["username"] as? String == "newuser")
        #expect(json["password"] as? String == "password123")
        #expect(json["display_name"] as? String == "New User")
    }

    @Test("LoginRequest encodes correctly")
    func testLoginRequestEncoding() throws {
        let request = LoginRequest(username: "user", password: "pass")

        let data = try JSONEncoder().encode(request)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        #expect(json["username"] as? String == "user")
        #expect(json["password"] as? String == "pass")
    }

    @Test("RefreshRequest encodes correctly")
    func testRefreshRequestEncoding() throws {
        let request = RefreshRequest(refreshToken: "token-123")

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(request)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        #expect(json["refresh_token"] as? String == "token-123")
    }
}
