import SwiftUI

struct ContentView: View {
    @State private var store = ProjectStore()
    @State private var sessionManager = SessionManager()
    @State private var selectedProjectID: UUID?
    @State private var showGitPanel = true
    @State private var gitPanelWidth: CGFloat = 280

    private var selectedProject: Project? {
        store.projects.first { $0.id == selectedProjectID }
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(
                store: store,
                selectedProjectID: $selectedProjectID
            )
            .frame(minWidth: 200)
        } detail: {
            HStack(spacing: 0) {
                ZStack {
                    ForEach(store.projects) { project in
                        TerminalTabView(
                            project: project,
                            sessionManager: sessionManager
                        )
                        .opacity(selectedProjectID == project.id ? 1 : 0)
                        .allowsHitTesting(selectedProjectID == project.id)
                    }

                    if selectedProject == nil {
                        Text("Select a project")
                            .foregroundColor(.secondary)
                    }
                }

                if showGitPanel, let project = selectedProject,
                   let panelData = store.gitPanels[project.id] {
                    // Drag handle
                    ZStack {
                        Divider()
                        Rectangle()
                            .fill(Color.clear)
                            .frame(width: 16)
                            .contentShape(Rectangle())
                            .onHover { hovering in
                                if hovering {
                                    NSCursor.resizeLeftRight.push()
                                } else {
                                    NSCursor.pop()
                                }
                            }
                            .gesture(
                                DragGesture(minimumDistance: 1)
                                    .onChanged { value in
                                        let newWidth = gitPanelWidth - value.translation.width
                                        gitPanelWidth = min(max(newWidth, 150), 400)
                                    }
                            )
                    }
                    .frame(width: 16)

                    GitPanelView(data: panelData)
                        .frame(width: gitPanelWidth)
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showGitPanel.toggle() }) {
                        Image(systemName: "arrow.triangle.branch")
                            .foregroundColor(showGitPanel ? .accentColor : .secondary)
                    }
                    .help("Toggle Git Panel")
                }
            }
        }
        .frame(minWidth: 800, minHeight: 500)
        .onChange(of: selectedProjectID) {
            if let project = selectedProject {
                sessionManager.ensureSession(for: project)
            }
        }
    }
}
