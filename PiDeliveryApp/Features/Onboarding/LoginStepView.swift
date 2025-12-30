import SwiftUI

// MARK: - LoginStepView

struct LoginStepView: View {

    // MARK: - Properties

    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var focusedField: Field?

    private enum Field {
        case username
        case password
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Spacer(minLength: 40)

                headerSection

                formSection

                Spacer(minLength: 40)

                actionButton
            }
            .padding()
            .frame(minHeight: UIScreen.main.bounds.height - 150)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            focusedField = .username
        }
    }

    // MARK: - Subviews

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: viewModel.isFirstUser ? "person.badge.plus" : "person.circle")
                .font(.system(size: 60))
                .foregroundStyle(Color.accentColor)

            Text(viewModel.loginButtonTitle)
                .font(.title.bold())

            Text(viewModel.loginSubtitle)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    private var formSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Username")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextField("Enter username", text: $viewModel.username)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.username)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($focusedField, equals: .username)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .password
                    }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Password")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                SecureField("Enter password (min 8 characters)", text: $viewModel.password)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(viewModel.isFirstUser ? .newPassword : .password)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.go)
                    .onSubmit {
                        if viewModel.canProceed {
                            Task {
                                await viewModel.proceedToNextStep()
                            }
                        }
                    }
            }

            if viewModel.password.count > 0 && viewModel.password.count < 8 {
                Text("Password must be at least 8 characters")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(.horizontal)
    }

    private var actionButton: some View {
        VStack(spacing: 16) {
            Button {
                Task {
                    await viewModel.proceedToNextStep()
                }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(viewModel.loginButtonTitle)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!viewModel.canProceed || viewModel.isLoading)

            if !viewModel.isFirstUser {
                Button(viewModel.toggleAuthModeTitle) {
                    viewModel.toggleAuthMode()
                }
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
            }
        }
        .padding(.bottom, 32)
    }
}
