import SwiftUI

struct ProjectRow: View {
    let project: Project
    let color: Color
    var gitInfo: GitInfo?
    var isSelected: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            // Project icon
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(color.opacity(isSelected ? 0.3 : 0.15))
                    .frame(width: 28, height: 28)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(color.opacity(isSelected ? 0.8 : 0.4), lineWidth: 1)
                    )
                Text(project.firstLetter)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(project.name)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(.primary)

                if let branch = gitInfo?.branchName {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 8, weight: .semibold))
                        Text(branch)
                            .font(.system(size: 10, weight: .medium))
                        if gitInfo?.isDirty == true {
                            Circle()
                                .fill(Color.orange)
                                .frame(width: 5, height: 5)
                        }
                    }
                    .foregroundColor(isSelected ? color.opacity(0.8) : .secondary)
                }
            }

            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? color.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
    }
}
