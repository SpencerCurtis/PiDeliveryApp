import SwiftUI

// MARK: - StorageIndicator

struct StorageIndicator: View {

    // MARK: - Properties

    let usedSpace: String
    let totalSpace: String
    let percentage: Double

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "externaldrive.fill")
                    .foregroundStyle(Color.accentColor)

                Text("Storage")
                    .font(.headline)

                Spacer()

                Text("\(usedSpace) / \(totalSpace)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: percentage, total: 100)
                .tint(progressColor)

            Text("\(Int(100 - percentage))% available")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }

    // MARK: - Private

    private var progressColor: Color {
        if percentage > 90 {
            return .red
        } else if percentage > 75 {
            return .orange
        } else {
            return .accentColor
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 20) {
        StorageIndicator(
            usedSpace: "45 GB",
            totalSpace: "128 GB",
            percentage: 35
        )

        StorageIndicator(
            usedSpace: "100 GB",
            totalSpace: "128 GB",
            percentage: 78
        )

        StorageIndicator(
            usedSpace: "120 GB",
            totalSpace: "128 GB",
            percentage: 94
        )
    }
    .padding()
}
