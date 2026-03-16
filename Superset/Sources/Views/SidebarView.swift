import SwiftUI
import AppKit

struct SidebarView: View {
    @Bindable var store: ProjectStore
    @Binding var selectedProjectID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Workspaces")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                Spacer()
                Button(action: addWorkspace) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Add Workspace")
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 2) {
                    ForEach(store.projects) { project in
                        let isSelected = selectedProjectID == project.id
                        ProjectRow(
                            project: project,
                            color: store.color(for: project),
                            gitInfo: store.gitInfos[project.id],
                            isSelected: isSelected
                        )
                        .onTapGesture {
                            selectedProjectID = project.id
                        }
                        .contextMenu {
                            Menu("Color") {
                                ForEach(Array(ProjectStore.palette.enumerated()), id: \.offset) { index, color in
                                    Button {
                                        store.setColorIndex(index, for: project)
                                    } label: {
                                        Label(
                                            colorName(for: index),
                                            systemImage: project.colorIndex == index ? "checkmark.circle.fill" : "circle.fill"
                                        )
                                    }
                                }
                            }
                            Divider()
                            Button("Remove", role: .destructive) {
                                store.removeProject(project)
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
            }
        }
    }

    private func colorName(for index: Int) -> String {
        switch index {
        case 0: "Blue"
        case 1: "Purple"
        case 2: "Pink"
        case 3: "Red"
        case 4: "Orange"
        case 5: "Yellow"
        case 6: "Green"
        case 7: "Teal"
        default: "Color \(index)"
        }
    }

    private func addWorkspace() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select a project folder"
        if panel.runModal() == .OK, let url = panel.url {
            store.addProject(path: url.path)
        }
    }
}
