import Foundation

// MARK: - APIEndpoint

enum APIEndpoint {
    // Auth
    case authStatus
    case register(username: String, password: String)
    case login(username: String, password: String)
    case refresh(token: String)
    case logout

    // Files
    case browse(path: String)
    case createFolder(name: String, path: String)
    case download(path: String)
    case upload(folder: String)
    case storageStatus
    case thumbnail(path: String, size: Int)

    // System
    case branding
    case systemInfo

    // MARK: - Properties

    var path: String {
        switch self {
        case .authStatus:
            return "/api/auth/status"
        case .register:
            return "/api/auth/register"
        case .login:
            return "/api/auth/login"
        case .refresh:
            return "/api/auth/refresh"
        case .logout:
            return "/api/auth/logout"
        case .browse(let path):
            let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
            return "/api/filevault/browse/\(encodedPath)"
        case .createFolder:
            return "/api/filevault/folder"
        case .download(let path):
            let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
            return "/api/filevault/download/\(encodedPath)"
        case .upload:
            return "/api/filevault/upload"
        case .storageStatus:
            return "/api/filevault/status"
        case .thumbnail(let path, let size):
            let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
            return "/api/filevault/thumbnail/\(encodedPath)?size=\(size)"
        case .branding:
            return "/api/branding"
        case .systemInfo:
            return "/api/system/info"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .authStatus, .browse, .download, .storageStatus, .thumbnail, .branding, .systemInfo:
            return .get
        case .register, .login, .refresh, .logout, .createFolder, .upload:
            return .post
        }
    }

    var body: Data? {
        switch self {
        case .register(let username, let password):
            let request = RegisterRequest(username: username, password: password)
            return try? JSONEncoder().encode(request)
        case .login(let username, let password):
            let request = LoginRequest(username: username, password: password)
            return try? JSONEncoder().encode(request)
        case .refresh(let token):
            let request = RefreshRequest(refreshToken: token)
            return try? JSONEncoder().encode(request)
        case .createFolder(let name, let path):
            // Send as form data (URL encoded)
            let folderName = path.isEmpty ? name : "\(path)/\(name)"
            let encodedName = folderName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? folderName
            return "name=\(encodedName)".data(using: .utf8)
        default:
            return nil
        }
    }

    var contentType: String {
        switch self {
        case .upload:
            return "multipart/form-data"
        case .createFolder:
            return "application/x-www-form-urlencoded"
        default:
            return "application/json"
        }
    }

    // MARK: - URL Request

    func urlRequest(baseURL: URL) -> URLRequest {
        let url = baseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body

        if body != nil {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }

        return request
    }
}

// MARK: - HTTPMethod

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}
