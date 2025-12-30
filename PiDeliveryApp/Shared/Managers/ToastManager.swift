import Foundation

// MARK: - ToastManager

@Observable
@MainActor
final class ToastManager {

    // MARK: - Singleton

    static let shared = ToastManager()

    // MARK: - Observable State

    private(set) var toasts: [Toast] = []

    // MARK: - Initialization

    private init() {}

    // MARK: - Public Methods

    func show(_ toast: Toast) {
        toasts.append(toast)

        Task {
            try? await Task.sleep(for: .seconds(toast.duration))
            dismiss(toast.id)
        }
    }

    func showSuccess(_ message: String) {
        show(Toast(type: .success, message: message))
    }

    func showError(_ message: String) {
        show(Toast(type: .error, message: message))
    }

    func showInfo(_ message: String) {
        show(Toast(type: .info, message: message))
    }

    func dismiss(_ id: UUID) {
        toasts.removeAll { $0.id == id }
    }
}

// MARK: - Toast

struct Toast: Identifiable {
    let id = UUID()
    let type: ToastType
    let message: String
    let duration: TimeInterval

    init(
        type: ToastType,
        message: String,
        duration: TimeInterval = 3
    ) {
        self.type = type
        self.message = message
        self.duration = duration
    }
}

// MARK: - ToastType

enum ToastType {
    case success
    case error
    case info
    case warning

    var iconName: String {
        switch self {
        case .success:
            return "checkmark.circle.fill"
        case .error:
            return "xmark.circle.fill"
        case .info:
            return "info.circle.fill"
        case .warning:
            return "exclamationmark.triangle.fill"
        }
    }
}
