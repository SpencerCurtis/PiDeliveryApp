import Foundation

// MARK: - ErrorManager

@Observable
@MainActor
final class ErrorManager {

    // MARK: - Singleton

    static let shared = ErrorManager()

    // MARK: - Observable State

    var currentError: UserError?
    var isShowingError = false

    // MARK: - Initialization

    private init() {}

    // MARK: - Public Methods

    func showError(
        _ error: Error,
        title: String? = nil,
        recoveryAction: (() -> Void)? = nil
    ) {
        currentError = UserError(
            title: title ?? "Error",
            message: error.localizedDescription,
            severity: .error,
            recoveryAction: recoveryAction,
            dismissAction: { [weak self] in
                self?.dismiss()
            }
        )
        isShowingError = true
    }

    func showWarning(_ message: String, title: String = "Warning") {
        currentError = UserError(
            title: title,
            message: message,
            severity: .warning,
            recoveryAction: nil,
            dismissAction: { [weak self] in
                self?.dismiss()
            }
        )
        isShowingError = true
    }

    func dismiss() {
        isShowingError = false
        currentError = nil
    }
}

// MARK: - UserError

struct UserError: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let severity: ErrorSeverity
    let recoveryAction: (() -> Void)?
    let dismissAction: (() -> Void)?
}

// MARK: - ErrorSeverity

enum ErrorSeverity {
    case info
    case warning
    case error
    case critical
}
