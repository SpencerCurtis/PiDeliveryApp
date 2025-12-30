import Foundation
import Network

// MARK: - LiveDiscoveryService

@Observable
@MainActor
final class LiveDiscoveryService: DiscoveryService {

    // MARK: - Observable State

    private(set) var discoveredServers: [DiscoveredServer] = []
    private(set) var isSearching = false

    // MARK: - Private State

    private var browser: NWBrowser?
    private let serviceType = "_pidelivery._tcp"

    // MARK: - DiscoveryService

    func startDiscovery() {
        guard !isSearching else { return }

        isSearching = true
        discoveredServers = []

        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        browser = NWBrowser(
            for: .bonjour(type: serviceType, domain: nil),
            using: parameters
        )

        browser?.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                switch state {
                case .ready:
                    break
                case .failed, .cancelled:
                    self?.isSearching = false
                default:
                    break
                }
            }
        }

        browser?.browseResultsChangedHandler = { [weak self] results, _ in
            Task { @MainActor in
                self?.handleBrowseResults(results)
            }
        }

        browser?.start(queue: .main)

        // Also try common hostnames
        Task {
            await discoverByHostname()
        }
    }

    func stopDiscovery() {
        browser?.cancel()
        browser = nil
        isSearching = false
    }

    func testConnection(to url: URL) async throws -> ServerInfo {
        var request = URLRequest(url: url.appendingPathComponent("/api/branding"))
        request.timeoutInterval = 5

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw DiscoveryError.invalidServer
        }

        // Parse branding response to get server info
        struct BrandingResponse: Codable {
            let productName: String?
            let systemName: String?
            let hostname: String?

            enum CodingKeys: String, CodingKey {
                case productName = "product_name"
                case systemName = "system_name"
                case hostname
            }
        }

        let branding = try JSONDecoder().decode(BrandingResponse.self, from: data)

        // Check auth status
        var authRequired = false
        if let authURL = URL(string: url.absoluteString + "/api/auth/status") {
            var authRequest = URLRequest(url: authURL)
            authRequest.timeoutInterval = 5

            if let (authData, _) = try? await URLSession.shared.data(for: authRequest) {
                struct AuthStatusResponse: Codable {
                    let authRequired: Bool?

                    enum CodingKeys: String, CodingKey {
                        case authRequired = "auth_required"
                    }
                }
                if let status = try? JSONDecoder().decode(AuthStatusResponse.self, from: authData) {
                    authRequired = status.authRequired ?? false
                }
            }
        }

        return ServerInfo(
            productName: branding.productName ?? "PiDelivery",
            version: "1.0",
            hostname: branding.hostname ?? url.host ?? "unknown",
            authRequired: authRequired
        )
    }

    // MARK: - Private Methods

    private func handleBrowseResults(_ results: Set<NWBrowser.Result>) {
        for result in results {
            if case let .service(name, type, domain, _) = result.endpoint {
                let server = DiscoveredServer(
                    id: "\(name).\(type).\(domain)",
                    name: name,
                    host: "\(name).local",
                    port: 8000,
                    version: nil
                )

                if !discoveredServers.contains(where: { $0.id == server.id }) {
                    discoveredServers.append(server)
                }
            }
        }
    }

    private func discoverByHostname() async {
        let commonHosts = [
            "pidelivery.local",
            "pifi.local",
            "raspberrypi.local"
        ]

        for host in commonHosts {
            guard let url = URL(string: "http://\(host):8000") else { continue }

            do {
                let info = try await testConnection(to: url)
                let server = DiscoveredServer(
                    id: host,
                    name: info.productName,
                    host: host,
                    port: 8000,
                    version: info.version
                )

                if !discoveredServers.contains(where: { $0.host == host }) {
                    discoveredServers.append(server)
                }
            } catch {
                // Host not reachable, continue
            }
        }
    }
}
