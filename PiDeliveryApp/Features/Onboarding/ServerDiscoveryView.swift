import SwiftUI

// MARK: - ServerDiscoveryView

struct ServerDiscoveryView: View {

    // MARK: - Properties

    @Bindable var viewModel: OnboardingViewModel
    @State private var discoveryService = LiveDiscoveryService()
    @State private var manualURL = ""
    @State private var isShowingManualEntry = false

    // MARK: - Body

    var body: some View {
        VStack(spacing: 24) {
            headerSection

            if discoveryService.discoveredServers.isEmpty && discoveryService.isSearching {
                searchingView
            } else if discoveryService.discoveredServers.isEmpty {
                noServersView
            } else {
                serverList
            }

            Spacer()

            bottomSection
        }
        .padding()
        .task {
            discoveryService.startDiscovery()
        }
        .onDisappear {
            discoveryService.stopDiscovery()
        }
        .sheet(isPresented: $isShowingManualEntry) {
            manualEntrySheet
        }
    }

    // MARK: - Subviews

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi")
                .font(.system(size: 50))
                .foregroundStyle(Color.accentColor)

            Text("Find Your Server")
                .font(.title.bold())

            Text("Looking for PiDelivery servers on your network")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 32)
    }

    private var searchingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)

            Text("Searching...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private var noServersView: some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)

            Text("No servers found")
                .font(.headline)

            Text("Make sure your Pi is on and connected to the same network")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private var serverList: some View {
        VStack(spacing: 12) {
            ForEach(discoveryService.discoveredServers) { server in
                serverRow(server)
            }
        }
    }

    @ViewBuilder
    private func serverRow(_ server: DiscoveredServer) -> some View {
        Button {
            viewModel.selectServer(server)
        } label: {
            HStack {
                Image(systemName: "externaldrive.fill")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(server.displayName)
                        .font(.headline)

                    Text(server.host)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if viewModel.serverURL == server.url {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(viewModel.serverURL == server.url ? Color.accentColor.opacity(0.1) : Color(.systemGray6))
            )
        }
        .buttonStyle(.plain)
    }

    private var bottomSection: some View {
        VStack(spacing: 16) {
            Button("Enter Address Manually") {
                isShowingManualEntry = true
            }
            .foregroundStyle(Color.accentColor)

            Button("Continue") {
                Task {
                    await viewModel.proceedToNextStep()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.serverURL == nil)
        }
        .padding(.bottom, 16)
    }

    private var manualEntrySheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Enter your server's address")
                    .font(.headline)

                TextField("pidelivery.local or IP address", text: $manualURL)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .keyboardType(.URL)

                Text("Examples: pidelivery.local, 192.168.1.100")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding()
            .navigationTitle("Manual Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isShowingManualEntry = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Connect") {
                        viewModel.setManualURL(manualURL)
                        isShowingManualEntry = false
                    }
                    .disabled(manualURL.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
