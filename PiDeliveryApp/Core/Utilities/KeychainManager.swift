import Foundation
import Security

// MARK: - KeychainManager

@MainActor
final class KeychainManager {

    // MARK: - Constants

    private enum Keys {
        static let accessToken = "com.pidelivery.accessToken"
        static let refreshToken = "com.pidelivery.refreshToken"
        static let tokenExpiry = "com.pidelivery.tokenExpiry"
    }

    // MARK: - Properties

    var accessToken: String? {
        get { getString(for: Keys.accessToken) }
        set {
            if let value = newValue {
                setString(value, for: Keys.accessToken)
            } else {
                delete(key: Keys.accessToken)
            }
        }
    }

    var refreshToken: String? {
        get { getString(for: Keys.refreshToken) }
        set {
            if let value = newValue {
                setString(value, for: Keys.refreshToken)
            } else {
                delete(key: Keys.refreshToken)
            }
        }
    }

    var tokenExpiry: Date? {
        get {
            guard let timestamp = getDouble(for: Keys.tokenExpiry) else { return nil }
            return Date(timeIntervalSince1970: timestamp)
        }
        set {
            if let date = newValue {
                setDouble(date.timeIntervalSince1970, for: Keys.tokenExpiry)
            } else {
                delete(key: Keys.tokenExpiry)
            }
        }
    }

    var hasValidToken: Bool {
        guard accessToken != nil else { return false }
        if let expiry = tokenExpiry {
            return expiry > Date()
        }
        return true
    }

    // MARK: - Public Methods

    func saveAuthResponse(_ response: AuthResponse) {
        accessToken = response.accessToken
        refreshToken = response.refreshToken
        tokenExpiry = Date().addingTimeInterval(TimeInterval(response.expiresIn))
    }

    func clearTokens() {
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
    }

    // MARK: - Private Methods

    private func setString(_ value: String, for key: String) {
        guard let data = value.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    private func getString(for key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }

        return string
    }

    private func setDouble(_ value: Double, for key: String) {
        setString(String(value), for: key)
    }

    private func getDouble(for key: String) -> Double? {
        guard let string = getString(for: key) else { return nil }
        return Double(string)
    }

    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
