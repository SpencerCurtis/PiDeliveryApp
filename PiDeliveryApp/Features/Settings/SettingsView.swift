import SwiftUI

// MARK: - SettingsView

struct SettingsView: View {

    // MARK: - Properties

    @Bindable var viewModel: SettingsViewModel
    @Environment(AppState.self) private var appState

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                profileSection

                backupSection

                serverSection

                aboutSection

                dangerSection
            }
            .navigationTitle("Settings")
            .alert("Sign Out", isPresented: $viewModel.isShowingLogout) {
                Button("Cancel", role: .cancel) {}
                Button("Sign Out", role: .destructive) {
                    Task {
                        await viewModel.logout()
                    }
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
    }

    // MARK: - Sections

    private var profileSection: some View {
        Section("Profile") {
            HStack {
                Image(systemName: "person.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Color.accentColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.userName)
                        .font(.headline)

                    Text("Folder: /\(viewModel.userFolder)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var backupSection: some View {
        Section {
            Toggle("Auto-Backup New Photos", isOn: $viewModel.isAutoBackupEnabled)

            HStack {
                Text("Last Backup")
                Spacer()
                Text(viewModel.lastSyncText)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Backup")
        } footer: {
            Text("When enabled, new photos will automatically back up when connected to your server's network.")
        }
    }

    private var serverSection: some View {
        Section("Server") {
            HStack {
                Text("Connected To")
                Spacer()
                Text(viewModel.serverURL)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if viewModel.isAuthenticated {
                Button("Sign Out") {
                    viewModel.isShowingLogout = true
                }
                .foregroundStyle(.red)
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            HStack {
                Text("Version")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    .foregroundStyle(.secondary)
            }

            Link(destination: URL(string: "https://github.com/yourusername/pidelivery")!) {
                HStack {
                    Text("GitHub")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                }
            }
        }
    }

    private var dangerSection: some View {
        Section {
            Button("Reset App") {
                viewModel.resetOnboarding()
                appState.isOnboardingComplete = false
            }
            .foregroundStyle(.red)
        } footer: {
            Text("This will sign you out and return to the setup screen.")
        }
    }
}
