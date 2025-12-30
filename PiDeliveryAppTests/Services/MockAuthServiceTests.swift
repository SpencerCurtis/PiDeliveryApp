//
//  MockAuthServiceTests.swift
//  PiDeliveryAppTests
//
//  Tests for MockAuthService - ensures mocks behave correctly for UI testing
//

import Testing
import Foundation
@testable import PiDeliveryApp

// MARK: - Basic Operations Tests

@Suite("MockAuthService Basic Operations")
@MainActor
struct MockAuthServiceBasicTests {

    @Test("Initializes unauthenticated by default")
    func testDefaultInitialization() {
        let service = MockAuthService()

        #expect(service.isAuthenticated == false)
        #expect(service.currentUser == nil)
    }

    @Test("Initializes authenticated when specified")
    func testAuthenticatedInitialization() {
        let service = MockAuthService(isAuthenticated: true)

        #expect(service.isAuthenticated == true)
        #expect(service.currentUser != nil)
    }

    @Test("Login sets current user")
    func testLoginSetsUser() async throws {
        let service = MockAuthService()

        try await service.login(username: "testuser", password: "password")

        #expect(service.isAuthenticated == true)
        #expect(service.currentUser?.username == "testuser")
    }

    @Test("Logout clears current user")
    func testLogoutClearsUser() async {
        let service = MockAuthService(isAuthenticated: true)

        await service.logout()

        #expect(service.isAuthenticated == false)
        #expect(service.currentUser == nil)
    }

    @Test("Register creates new user")
    func testRegisterCreatesUser() async throws {
        let service = MockAuthService()

        try await service.register(username: "newuser", password: "password123")

        #expect(service.isAuthenticated == true)
        #expect(service.currentUser?.username == "newuser")
    }
}

// MARK: - Error Handling Tests

@Suite("MockAuthService Error Handling")
@MainActor
struct MockAuthServiceErrorTests {

    @Test("Login throws when shouldSucceed is false")
    func testLoginFailure() async {
        let service = MockAuthService()
        service.shouldSucceed = false

        await #expect(throws: AuthError.self) {
            try await service.login(username: "test", password: "test")
        }
    }

    @Test("Register throws when shouldSucceed is false")
    func testRegisterFailure() async {
        let service = MockAuthService()
        service.shouldSucceed = false

        await #expect(throws: AuthError.self) {
            try await service.register(username: "test", password: "test")
        }
    }

    @Test("User remains unauthenticated after failed login")
    func testFailedLoginKeepsUnauthenticated() async {
        let service = MockAuthService()
        service.shouldSucceed = false

        try? await service.login(username: "test", password: "test")

        #expect(service.isAuthenticated == false)
    }
}

// MARK: - Mock Data Tests

@Suite("MockAuthService Mock Data")
@MainActor
struct MockAuthServiceMockDataTests {

    @Test("Mock user has expected properties")
    func testMockUserProperties() {
        let user = AuthUser.mock

        #expect(user.id == "mock-user-id")
        #expect(user.username == "testuser")
        #expect(user.isAdmin == false)
    }

    @Test("Mock admin has admin flag set")
    func testMockAdminProperties() {
        let admin = AuthUser.mockAdmin

        #expect(admin.isAdmin == true)
        #expect(admin.username == "admin")
    }

    @Test("getAuthStatus returns expected response")
    func testGetAuthStatus() async throws {
        let service = MockAuthService(isAuthenticated: true)

        let status = try await service.getAuthStatus()

        #expect(status.enabled == true)
    }
}

// MARK: - Delay Configuration Tests

@Suite("MockAuthService Timing")
@MainActor
struct MockAuthServiceTimingTests {

    @Test("Operations complete within expected time")
    func testOperationTiming() async throws {
        let service = MockAuthService()
        service.simulatedDelay = 0.1

        let start = Date()
        try await service.login(username: "test", password: "test")
        let elapsed = Date().timeIntervalSince(start)

        #expect(elapsed >= 0.1)
        #expect(elapsed < 0.5) // Reasonable upper bound
    }

    @Test("Zero delay completes quickly")
    func testZeroDelay() async throws {
        let service = MockAuthService()
        service.simulatedDelay = 0

        let start = Date()
        try await service.login(username: "test", password: "test")
        let elapsed = Date().timeIntervalSince(start)

        #expect(elapsed < 0.1)
    }
}
