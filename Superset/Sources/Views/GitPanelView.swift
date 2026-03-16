import SwiftUI

struct GitPanelView: View {
    let data: GitPanelData

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.branch")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.cyan)
                Text("Source Control")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Button(action: { data.refresh() }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10, weight: .medium))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.white.opacity(0.05)))
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                .help("Refresh")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider().opacity(0.5)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Changed files section
                    sectionHeader(
                        title: "Against \(data.baseBranch)",
                        count: data.fileCount,
                        icon: "doc.badge.plus"
                    )

                    if data.changedFiles.isEmpty {
                        emptyState("No changes")
                    } else {
                        ForEach(data.changedFiles) { file in
                            fileRow(file)
                        }
                    }

                    Divider().opacity(0.3).padding(.vertical, 6)

                    // Commits section
                    sectionHeader(
                        title: "Commits",
                        count: data.commitCount,
                        icon: "clock.arrow.circlepath"
                    )

                    if data.commits.isEmpty {
                        emptyState("No commits")
                    } else {
                        ForEach(data.commits) { commit in
                            commitRow(commit)
                        }
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundColor(.secondary.opacity(0.6))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
    }

    @ViewBuilder
    private func sectionHeader(title: String, count: Int, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(.secondary)
                .frame(width: 14)
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
            Text("\(count)")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.secondary.opacity(0.8))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(
                    Capsule().fill(Color.white.opacity(0.08))
                )
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
    }

    @ViewBuilder
    private func fileRow(_ file: GitChangedFile) -> some View {
        HStack(spacing: 0) {
            // File icon with color based on status
            Image(systemName: fileIcon(for: file))
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(fileColor(for: file))
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 0) {
                Text(file.filename)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.middle)

                if !file.directory.isEmpty {
                    Text(file.directory)
                        .font(.system(size: 9))
                        .foregroundColor(.secondary.opacity(0.6))
                        .lineLimit(1)
                        .truncationMode(.head)
                }
            }

            Spacer(minLength: 4)

            // Diff stats
            HStack(spacing: 2) {
                if file.additions > 0 {
                    Text("+\(file.additions)")
                        .foregroundColor(.green.opacity(0.9))
                }
                if file.deletions > 0 {
                    Text("-\(file.deletions)")
                        .foregroundColor(.red.opacity(0.9))
                }
            }
            .font(.system(size: 9, weight: .semibold, design: .monospaced))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func commitRow(_ commit: GitCommit) -> some View {
        HStack(spacing: 8) {
            // Hash pill
            Text(commit.hash)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundColor(.orange)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.orange.opacity(0.1))
                )

            Text(commit.message)
                .font(.system(size: 11))
                .foregroundColor(.primary.opacity(0.85))
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 4)

            Text(commit.timeAgo)
                .font(.system(size: 9))
                .foregroundColor(.secondary.opacity(0.5))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func fileIcon(for file: GitChangedFile) -> String {
        if file.additions > 0 && file.deletions == 0 {
            return "plus.circle.fill"
        } else if file.deletions > 0 && file.additions == 0 {
            return "minus.circle.fill"
        }
        return "pencil.circle.fill"
    }

    private func fileColor(for file: GitChangedFile) -> Color {
        if file.additions > 0 && file.deletions == 0 {
            return .green.opacity(0.8)
        } else if file.deletions > 0 && file.additions == 0 {
            return .red.opacity(0.8)
        }
        return .yellow.opacity(0.8)
    }
}
