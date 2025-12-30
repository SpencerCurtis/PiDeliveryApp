import SwiftUI

// MARK: - FileRowView

struct FileRowView: View {

    // MARK: - Properties

    let item: FileItem
    let thumbnailURL: URL?

    // MARK: - Body

    var body: some View {
        HStack(spacing: 12) {
            iconView

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.body)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    if !item.displaySize.isEmpty {
                        Text(item.displaySize)
                    }

                    if !item.displayDate.isEmpty {
                        Text(item.displayDate)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            if item.isFolder {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Subviews

    @ViewBuilder
    private var iconView: some View {
        if item.hasThumbnail, let thumbnailURL {
            AsyncImage(url: thumbnailURL) { phase in
                switch phase {
                case .empty:
                    placeholderIcon
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                case .failure:
                    placeholderIcon
                @unknown default:
                    placeholderIcon
                }
            }
            .frame(width: 44, height: 44)
        } else {
            placeholderIcon
        }
    }

    private var placeholderIcon: some View {
        Image(systemName: item.iconName)
            .font(.title2)
            .foregroundStyle(item.isFolder ? Color.accentColor : .secondary)
            .frame(width: 44, height: 44)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.systemGray6))
            )
    }
}
