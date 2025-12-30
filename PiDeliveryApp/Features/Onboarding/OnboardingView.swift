import SwiftUI

// MARK: - OnboardingView

struct OnboardingView: View {

    // MARK: - Properties

    @Bindable var viewModel: OnboardingViewModel
    let onComplete: () -> Void

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressIndicator

                currentStepView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(.easeInOut, value: viewModel.currentStep)
            }
            .alert(
                "Error",
                isPresented: Binding(
                    get: { viewModel.error != nil },
                    set: { if !$0 { viewModel.error = nil } }
                )
            ) {
                Button("OK") {
                    viewModel.error = nil
                }
            } message: {
                Text(viewModel.error?.localizedDescription ?? "An error occurred")
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var currentStepView: some View {
        switch viewModel.currentStep {
        case .welcome:
            welcomeStep
        case .serverDiscovery:
            ServerDiscoveryView(viewModel: viewModel)
        case .login:
            LoginStepView(viewModel: viewModel)
        case .photoAccess:
            photoAccessStep
        case .complete:
            completeStep
        }
    }

    private var progressIndicator: some View {
        HStack(spacing: 8) {
            ForEach(OnboardingStep.allCases.dropLast(), id: \.self) { step in
                Capsule()
                    .fill(step.rawValue <= viewModel.currentStep.rawValue ? Color.accentColor : Color.secondary.opacity(0.3))
                    .frame(height: 4)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    @ViewBuilder
    private var welcomeStep: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "externaldrive.fill.badge.wifi")
                .font(.system(size: 80))
                .foregroundStyle(Color.accentColor)

            VStack(spacing: 12) {
                Text("PiDelivery")
                    .font(.largeTitle.bold())

                Text("Back up your photos and access your files from anywhere on your home network")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            continueButton
        }
        .padding()
    }

    @ViewBuilder
    private var photoAccessStep: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundStyle(Color.accentColor)

            VStack(spacing: 12) {
                Text("Photo Access")
                    .font(.title.bold())

                Text("Allow access to your photo library to enable backup")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            Button("Allow Photo Access") {
                Task {
                    await viewModel.requestPhotoAccess()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 32)
        }
        .padding()
    }

    @ViewBuilder
    private var completeStep: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.green)

            VStack(spacing: 12) {
                Text("You're All Set!")
                    .font(.title.bold())

                Text("Your photos will be backed up to your personal folder on the server")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            Button("Get Started") {
                onComplete()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 32)
        }
        .padding()
    }

    private var continueButton: some View {
        Button("Continue") {
            Task {
                await viewModel.proceedToNextStep()
            }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!viewModel.canProceed)
        .padding(.bottom, 32)
    }
}
