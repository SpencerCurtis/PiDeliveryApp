import SwiftUI

@main
struct PiDeliveryApp: App {
    @State private var appState = AppState()
    @State private var container: AppDependencyContainer?

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    if appState.isOnboardingComplete {
                        MainTabView(container: container)
                    } else {
                        OnboardingView(
                            viewModel: OnboardingViewModel(container: container),
                            onComplete: {
                                appState.isOnboardingComplete = true
                            }
                        )
                    }
                } else {
                    ProgressView("Loading...")
                        .task {
                            container = AppDependencyContainer()
                        }
                }
            }
            .environment(appState)
        }
    }
}

// MARK: - AppState

@Observable
@MainActor
final class AppState {
    var isOnboardingComplete: Bool {
        didSet {
            UserDefaults.standard.set(isOnboardingComplete, forKey: "isOnboardingComplete")
        }
    }

    init() {
        self.isOnboardingComplete = UserDefaults.standard.bool(forKey: "isOnboardingComplete")
    }
}

// MARK: - MainTabView

struct MainTabView: View {
    let container: AppDependencyContainer

    var body: some View {
        TabView {
            PhotoBackupView(
                viewModel: PhotoBackupViewModel(
                    photoService: container.photoService,
                    uploadService: container.uploadService,
                    userFolder: container.userSettings.userFolder
                )
            )
            .tabItem {
                Label("Backup", systemImage: "photo.on.rectangle.angled")
            }

            FileBrowserView(
                viewModel: FileBrowserViewModel(
                    fileService: container.fileService
                )
            )
            .tabItem {
                Label("Files", systemImage: "folder")
            }

            SettingsView(
                viewModel: SettingsViewModel(container: container)
            )
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
        }
    }
}
