import Foundation

// MARK: - MockDiscoveryService

@MainActor
final class MockDiscoveryService: DiscoveryService {

    // MARK: - Configuration

    var shouldSucceed = true
    var simulatedDelay: TimeInterval = 0.5
    var autoDiscoverServers = true

    // MARK: - State

    private(set) var discoveredServers: [DiscoveredServer] = []
    private(set) var isSearching = false

    // MARK: - Mock Data

    var mockServers: [DiscoveredServer] = [.mock]
    var mockServerInfo: ServerInfo = .mock

    // MARK: - Call Tracking

    var startDiscoveryCallCount = 0
    var stopDiscoveryCallCount = 0
    var testConnectionCallCount = 0
    var lastTestedURL: URL?

    // MARK: - DiscoveryService Methods

    func startDiscovery() {
        startDiscoveryCallCount += 1
        isSearching = true

        if autoDiscoverServers {
            // Simulate finding servers after a delay
            Task {
                try? await Task.sleep(for: .seconds(simulatedDelay))
                if isSearching {
                    discoveredServers = mockServers
                }
            }
        }
    }

    func stopDiscovery() {
        stopDiscoveryCallCount += 1
        isSearching = false
    }

    func testConnection(to url: URL) async throws -> ServerInfo {
        testConnectionCallCount += 1
        lastTestedURL = url

        try await Task.sleep(for: .seconds(simulatedDelay))

        guard shouldSucceed else {
            throw DiscoveryError.connectionFailed
        }

        return mockServerInfo
    }

    // MARK: - Test Helpers

    func reset() {
        discoveredServers = []
        isSearching = false
        startDiscoveryCallCount = 0
        stopDiscoveryCallCount = 0
        testConnectionCallCount = 0
        lastTestedURL = nil
    }

    func simulateServerFound(_ server: DiscoveredServer) {
        discoveredServers.append(server)
    }

    func simulateServerLost(_ serverID: String) {
        discoveredServers.removeAll { $0.id == serverID }
    }
}

// MARK: - Mock Data

extension DiscoveredServer {
    static var mock: DiscoveredServer {
        DiscoveredServer(
            id: "mock-server-1",
            name: "PiDelivery",
            host: "pidelivery.local",
            port: 8000,
            version: "1.0.0"
        )
    }

    static var mockSecondary: DiscoveredServer {
        DiscoveredServer(
            id: "mock-server-2",
            name: "PiDelivery-2",
            host: "192.168.1.100",
            port: 8000,
            version: "1.0.0"
        )
    }
}

extension ServerInfo {
    static var mock: ServerInfo {
        ServerInfo(
            productName: "PiDelivery",
            version: "1.0.0",
            hostname: "pidelivery",
            authRequired: true
        )
    }

    static var mockNoAuth: ServerInfo {
        ServerInfo(
            productName: "PiDelivery",
            version: "1.0.0",
            hostname: "pidelivery",
            authRequired: false
        )
    }
}
