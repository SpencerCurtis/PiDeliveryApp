import Foundation

// MARK: - APIClient

@MainActor
final class APIClient {

    // MARK: - Properties

    private let baseURL: URL
    private let session: URLSession
    private let keychainManager: KeychainManager
    private let decoder: JSONDecoder

    #if DEBUG
    var isLoggingEnabled = true
    #else
    var isLoggingEnabled = false
    #endif

    // MARK: - Initialization

    init(
        baseURL: URL,
        keychainManager: KeychainManager
    ) {
        self.baseURL = baseURL
        self.keychainManager = keychainManager

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)

        self.decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    // MARK: - Public Methods

    func request<T: Decodable>(
        _ endpoint: APIEndpoint
    ) async throws -> T {
        var request = endpoint.urlRequest(baseURL: baseURL)
        addAuthHeader(to: &request)

        logRequest(request)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        logResponse(httpResponse, data: data)

        switch httpResponse.statusCode {
        case 200...299:
            return try decodeResponse(T.self, from: data)
        case 401:
            // Try to refresh token and retry
            try await refreshToken()
            return try await self.request(endpoint)
        case 403:
            let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data)
            throw APIError.forbidden(errorResponse?.message ?? "")
        case 404:
            let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data)
            throw APIError.notFound(errorResponse?.message ?? "")
        case 507:
            throw APIError.insufficientStorage
        default:
            let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data)
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: errorResponse?.message ?? "Unknown error"
            )
        }
    }

    func requestRaw(_ endpoint: APIEndpoint) async throws -> Data {
        var request = endpoint.urlRequest(baseURL: baseURL)
        addAuthHeader(to: &request)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: "Download failed"
            )
        }

        return data
    }

    func upload(
        fileData: Data,
        fileName: String,
        folder: String,
        progressHandler: @escaping @Sendable (Double) -> Void
    ) async throws {
        let boundary = UUID().uuidString
        var request = URLRequest(url: baseURL.appendingPathComponent("/api/filevault/upload"))
        request.httpMethod = "POST"
        request.setValue(
            "multipart/form-data; boundary=\(boundary)",
            forHTTPHeaderField: "Content-Type"
        )
        addAuthHeader(to: &request)

        let body = createMultipartBody(
            fileData: fileData,
            fileName: fileName,
            folder: folder,
            boundary: boundary
        )

        let delegate = UploadProgressDelegate(progressHandler: progressHandler)
        let uploadSession = URLSession(
            configuration: .default,
            delegate: delegate,
            delegateQueue: nil
        )

        let (data, response) = try await uploadSession.upload(for: request, from: body)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data)
            if httpResponse.statusCode == 507 {
                throw APIError.insufficientStorage
            }
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: errorResponse?.message ?? "Upload failed"
            )
        }
    }

    // MARK: - URL Building

    func buildURL(for endpoint: APIEndpoint) -> URL {
        baseURL.appendingPathComponent(endpoint.path)
    }

    // MARK: - Private Methods

    private func addAuthHeader(to request: inout URLRequest) {
        if let token = keychainManager.accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }

    // MARK: - Logging

    private func logRequest(_ request: URLRequest) {
        guard isLoggingEnabled else { return }

        let method = request.httpMethod ?? "?"
        let url = request.url?.absoluteString ?? "?"
        print("➡️ \(method) \(url)")

        if let body = request.httpBody,
           let bodyString = String(data: body, encoding: .utf8),
           bodyString.count < 1000 {
            print("   Body: \(bodyString)")
        }
    }

    private func logResponse(_ response: HTTPURLResponse, data: Data) {
        guard isLoggingEnabled else { return }

        let statusEmoji = (200...299).contains(response.statusCode) ? "✅" : "❌"
        print("\(statusEmoji) \(response.statusCode) \(response.url?.path ?? "")")

        if !(200...299).contains(response.statusCode),
           let bodyString = String(data: data, encoding: .utf8) {
            print("   Error: \(bodyString)")
        }
    }

    // MARK: - Decoding

    private func decodeResponse<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try decoder.decode(T.self, from: data)
        } catch let DecodingError.keyNotFound(key, context) {
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let message = "Missing '\(key.stringValue)' at \(path.isEmpty ? "root" : path)"
            logDecodingError(message, data: data)
            throw APIError.decodingError(message)
        } catch let DecodingError.typeMismatch(expectedType, context) {
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let message = "Expected \(expectedType) at '\(path)'"
            logDecodingError(message, data: data)
            throw APIError.decodingError(message)
        } catch let DecodingError.valueNotFound(expectedType, context) {
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let message = "Null value for \(expectedType) at '\(path)'"
            logDecodingError(message, data: data)
            throw APIError.decodingError(message)
        } catch {
            logDecodingError(error.localizedDescription, data: data)
            throw APIError.decodingError("Failed to parse response")
        }
    }

    private func logDecodingError(_ message: String, data: Data) {
        guard isLoggingEnabled else { return }
        print("🔴 Decoding Error: \(message)")
        if let json = String(data: data, encoding: .utf8) {
            print("   Response was: \(json.prefix(500))")
        }
    }

    private func refreshToken() async throws {
        guard let refreshToken = keychainManager.refreshToken else {
            throw APIError.unauthorized
        }

        let endpoint = APIEndpoint.refresh(token: refreshToken)
        var request = endpoint.urlRequest(baseURL: baseURL)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            keychainManager.clearTokens()
            throw APIError.unauthorized
        }

        let authResponse = try decoder.decode(AuthResponse.self, from: data)
        keychainManager.accessToken = authResponse.accessToken
        keychainManager.refreshToken = authResponse.refreshToken
    }

    private func createMultipartBody(
        fileData: Data,
        fileName: String,
        folder: String,
        boundary: String
    ) -> Data {
        var body = Data()

        // Folder field
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"folder\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(folder)\r\n".data(using: .utf8)!)

        // File field
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append(
            "Content-Disposition: form-data; name=\"files\"; filename=\"\(fileName)\"\r\n"
                .data(using: .utf8)!
        )
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n".data(using: .utf8)!)

        // End boundary
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        return body
    }
}

// MARK: - UploadProgressDelegate

private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    private let progressHandler: @Sendable (Double) -> Void

    init(progressHandler: @escaping @Sendable (Double) -> Void) {
        self.progressHandler = progressHandler
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        let progress = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
        progressHandler(progress)
    }
}

// MARK: - APIError

enum APIError: LocalizedError, Sendable {
    case invalidResponse
    case unauthorized
    case forbidden(String)
    case notFound(String)
    case insufficientStorage
    case decodingError(String)
    case serverError(statusCode: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Unable to connect to server"
        case .unauthorized:
            return "Please sign in to continue"
        case .forbidden(let message):
            return message.isEmpty ? "You don't have permission for this action" : message
        case .notFound(let message):
            return message.isEmpty ? "The requested item was not found" : message
        case .insufficientStorage:
            return "Not enough storage space on the server"
        case .decodingError(let context):
            return "Unable to process server response: \(context)"
        case .serverError(let statusCode, let message):
            if message.isEmpty || message == "Unknown error" {
                return "Server error (\(statusCode))"
            }
            return message
        }
    }
}

// MARK: - APIErrorResponse

/// Handles both simple string errors and nested error objects from the API
struct APIErrorResponse: Decodable, Sendable {
    let message: String

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Try to decode detail as a nested object first
        if let detailObject = try? container.decode(ErrorDetail.self, forKey: .detail) {
            self.message = detailObject.message ?? detailObject.error ?? "Unknown error"
        }
        // Then try as a simple string
        else if let detailString = try? container.decode(String.self, forKey: .detail) {
            self.message = detailString
        }
        // Try top-level message field
        else if let topMessage = try? container.decode(String.self, forKey: .message) {
            self.message = topMessage
        }
        // Try top-level error field
        else if let topError = try? container.decode(String.self, forKey: .error) {
            self.message = topError
        }
        else {
            self.message = "Unknown error"
        }
    }

    private enum CodingKeys: String, CodingKey {
        case detail
        case message
        case error
    }

    private struct ErrorDetail: Codable {
        let error: String?
        let message: String?
        let requiredPermission: String?

        enum CodingKeys: String, CodingKey {
            case error
            case message
            case requiredPermission = "required_permission"
        }
    }
}
