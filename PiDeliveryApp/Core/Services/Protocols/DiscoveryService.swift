import Foundation

// MARK: - DiscoveryService

@MainActor
protocol DiscoveryService {
    var discoveredServers: [DiscoveredServer] { get }
    var isSearching: Bool { get }

    func startDiscovery()
    func stopDiscovery()
    func testConnection(to url: URL) async throws -> ServerInfo
}

// MARK: - DiscoveredServer

struct DiscoveredServer: Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let host: String
    let port: Int
    let version: String?

    var url: URL {
        URL(string: "http://\(host):\(port)")!
    }

    var displayName: String {
        name.isEmpty ? host : name
    }
}

// MARK: - ServerInfo

struct ServerInfo: Codable, Sendable {
    let productName: String
    let version: String
    let hostname: String
    let authRequired: Bool

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case version
        case hostname
        case authRequired = "auth_required"
    }
}

// MARK: - DiscoveryError

enum DiscoveryError: LocalizedError, Sendable {
    case connectionFailed
    case invalidServer
    case timeout

    var errorDescription: String? {
        switch self {
        case .connectionFailed:
            return "Could not connect to server"
        case .invalidServer:
            return "Server is not a valid PiDelivery instance"
        case .timeout:
            return "Connection timed out"
        }
    }
}
