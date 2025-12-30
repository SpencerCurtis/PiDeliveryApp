import SwiftUI

// MARK: - ToastModifier

struct ToastModifier: ViewModifier {
    @State private var toastManager = ToastManager.shared

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                VStack(spacing: 8) {
                    ForEach(toastManager.toasts) { toast in
                        ToastView(toast: toast) {
                            toastManager.dismiss(toast.id)
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .padding(.top, 8)
                .animation(.spring, value: toastManager.toasts.count)
            }
    }
}

// MARK: - ToastView

struct ToastView: View {
    let toast: Toast
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: toast.type.iconName)
                .foregroundStyle(iconColor)

            Text(toast.message)
                .font(.subheadline)

            Spacer()

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .shadow(radius: 4)
        )
        .padding(.horizontal)
    }

    private var iconColor: Color {
        switch toast.type {
        case .success:
            return .green
        case .error:
            return .red
        case .info:
            return .blue
        case .warning:
            return .orange
        }
    }
}

// MARK: - View Extension

extension View {
    func withToasts() -> some View {
        modifier(ToastModifier())
    }
}
