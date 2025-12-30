import SwiftUI
import QuickLook

// MARK: - FileBrowserView

struct FileBrowserView: View {

    // MARK: - Properties

    @Bindable var viewModel: FileBrowserViewModel
    @State private var previewURL: URL?

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if viewModel.storageStatus != nil {
                    storageHeader
                }

                breadcrumbBar

                contentView
            }
            .navigationTitle("Files")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                toolbarContent
            }
            .refreshable {
                await viewModel.refresh()
            }
            .task {
                await viewModel.loadCurrentFolder()
                await viewModel.loadStorageStatus()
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
            .sheet(isPresented: $viewModel.isShowingCreateFolder) {
                createFolderSheet
            }
            .quickLookPreview($previewURL)
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                viewModel.isShowingCreateFolder = true
            } label: {
                Image(systemName: "folder.badge.plus")
            }
        }
    }

    // MARK: - Subviews

    private var storageHeader: some View {
        Group {
            if let status = viewModel.storageStatus {
                HStack {
                    Image(systemName: "externaldrive.fill")
                        .foregroundStyle(.secondary)

                    Text("\(status.availableSpace) available")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    ProgressView(value: status.usagePercentage, total: 100)
                        .frame(width: 60)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color(.systemGray6))
            }
        }
    }

    private var breadcrumbBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(viewModel.breadcrumbs.enumerated()), id: \.element.id) { index, crumb in
                    if index > 0 {
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            await viewModel.navigate(to: crumb.path)
                        }
                    } label: {
                        Text(crumb.name)
                            .font(.subheadline)
                            .foregroundStyle(
                                index == viewModel.breadcrumbs.count - 1 ? .primary : Color.accentColor
                            )
                    }
                    .disabled(index == viewModel.breadcrumbs.count - 1)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private var contentView: some View {
        if viewModel.isLoading && viewModel.items.isEmpty {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.isEmpty {
            emptyView
        } else {
            fileList
        }
    }

    private var emptyView: some View {
        ContentUnavailableView(
            "No Files",
            systemImage: "folder",
            description: Text("This folder is empty")
        )
    }

    private var fileList: some View {
        List(viewModel.items) { item in
            FileRowView(
                item: item,
                thumbnailURL: viewModel.thumbnailURL(for: item)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                Task {
                    if item.isFolder {
                        await viewModel.navigate(to: item)
                    } else {
                        if let url = await viewModel.download(item) {
                            previewURL = url
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
    }

    private var createFolderSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                TextField("Folder name", text: $viewModel.newFolderName)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)

                Spacer()
            }
            .padding()
            .navigationTitle("New Folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.newFolderName = ""
                        viewModel.isShowingCreateFolder = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task {
                            await viewModel.createFolder()
                        }
                    }
                    .disabled(viewModel.newFolderName.isEmpty || viewModel.isCreatingFolder)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
