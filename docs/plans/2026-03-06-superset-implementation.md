# Superset Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a native macOS app that manages Claude Code agents across multiple project directories with a color-coded sidebar and embedded terminal.

**Architecture:** SwiftUI app using NavigationSplitView for sidebar/detail layout. SwiftTerm (via SPM) provides the embedded terminal. Project list persisted in ~/.superset/config.json. Each terminal tab runs a PTY process with `claude` launched in the project directory.

**Tech Stack:** Swift 6.2, SwiftUI, SwiftTerm (SPM package), macOS 14+

---

### Task 1: Create Xcode Project Structure

**Files:**
- Create: `Superset/Package.swift`
- Create: `Superset/Sources/SupersetApp.swift`
- Create: `Superset/Sources/ContentView.swift`

**Step 1: Create the Swift package with SwiftTerm dependency**

```bash
cd /Users/dominikkeller/Documents/projects/superset
mkdir -p Superset/Sources
```

Create `Superset/Package.swift`:

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Superset",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/migueldeicaza/SwiftTerm.git", from: "1.2.0"),
    ],
    targets: [
        .executableTarget(
            name: "Superset",
            dependencies: [
                .product(name: "SwiftTerm", package: "SwiftTerm"),
            ],
            path: "Sources"
        ),
    ]
)
```

**Step 2: Create minimal app entry point**

Create `Superset/Sources/SupersetApp.swift`:

```swift
import SwiftUI

@main
struct SupersetApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
    }
}
```

Create `Superset/Sources/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            Text("Sidebar")
        } detail: {
            Text("Terminal goes here")
        }
        .frame(minWidth: 800, minHeight: 500)
    }
}
```

**Step 3: Build and verify it compiles**

```bash
cd /Users/dominikkeller/Documents/projects/superset/Superset
swift build
```

Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git init
git add Package.swift Sources/
git commit -m "feat: initial Swift package with SwiftTerm dependency"
```

---

### Task 2: Data Model & Persistence

**Files:**
- Create: `Superset/Sources/Models/Project.swift`
- Create: `Superset/Sources/Models/ProjectStore.swift`

**Step 1: Create the Project model**

Create `Superset/Sources/Models/Project.swift`:

```swift
import Foundation

struct Project: Identifiable, Codable, Equatable {
    var id: UUID
    var path: String
    var colorIndex: Int

    var name: String {
        (path as NSString).lastPathComponent
    }

    var firstLetter: String {
        String(name.prefix(1)).uppercased()
    }

    init(path: String, colorIndex: Int) {
        self.id = UUID()
        self.path = path
        self.colorIndex = colorIndex
    }
}
```

**Step 2: Create the ProjectStore with JSON persistence**

Create `Superset/Sources/Models/ProjectStore.swift`:

```swift
import Foundation
import SwiftUI

@Observable
final class ProjectStore {
    var projects: [Project] = []

    private static let configDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".superset")
    private static let configFile = configDir.appendingPathComponent("config.json")

    static let palette: [Color] = [
        .blue, .purple, .pink, .red, .orange, .yellow, .green, .teal
    ]

    init() {
        load()
    }

    func addProject(path: String) {
        let colorIndex = projects.count % Self.palette.count
        let project = Project(path: path, colorIndex: colorIndex)
        projects.append(project)
        save()
    }

    func removeProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        save()
    }

    func color(for project: Project) -> Color {
        Self.palette[project.colorIndex % Self.palette.count]
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: Self.configFile.path) else { return }
        do {
            let data = try Data(contentsOf: Self.configFile)
            projects = try JSONDecoder().decode([Project].self, from: data)
        } catch {
            print("Failed to load config: \(error)")
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: Self.configDir, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(projects)
            try data.write(to: Self.configFile)
        } catch {
            print("Failed to save config: \(error)")
        }
    }
}
```

**Step 3: Build to verify**

```bash
cd /Users/dominikkeller/Documents/projects/superset/Superset
swift build
```

Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add Sources/Models/
git commit -m "feat: add Project model and ProjectStore with JSON persistence"
```

---

### Task 3: Sidebar UI

**Files:**
- Create: `Superset/Sources/Views/SidebarView.swift`
- Create: `Superset/Sources/Views/ProjectRow.swift`
- Modify: `Superset/Sources/ContentView.swift`

**Step 1: Create ProjectRow view**

Create `Superset/Sources/Views/ProjectRow.swift`:

```swift
import SwiftUI

struct ProjectRow: View {
    let project: Project
    let color: Color
    let agentCount: Int

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: 28, height: 28)
                Text(project.firstLetter)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
            }

            Text(project.name)
                .font(.system(size: 13))
                .foregroundColor(.primary)

            if agentCount > 0 {
                Text("(\(agentCount))")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
    }
}
```

**Step 2: Create SidebarView**

Create `Superset/Sources/Views/SidebarView.swift`:

```swift
import SwiftUI
import AppKit

struct SidebarView: View {
    @Bindable var store: ProjectStore
    @Binding var selectedProjectID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: addWorkspace) {
                HStack {
                    Image(systemName: "plus")
                    Text("New Workspace")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)

            Divider()

            List(selection: $selectedProjectID) {
                ForEach(store.projects) { project in
                    ProjectRow(
                        project: project,
                        color: store.color(for: project),
                        agentCount: 0
                    )
                    .tag(project.id)
                    .contextMenu {
                        Button("Remove", role: .destructive) {
                            store.removeProject(project)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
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
```

**Step 3: Update ContentView to use SidebarView**

Replace `Superset/Sources/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    @State private var store = ProjectStore()
    @State private var selectedProjectID: UUID?

    private var selectedProject: Project? {
        store.projects.first { $0.id == selectedProjectID }
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(store: store, selectedProjectID: $selectedProjectID)
                .frame(minWidth: 200)
        } detail: {
            if let project = selectedProject {
                Text("Terminal for \(project.name)")
            } else {
                Text("Select a project")
                    .foregroundColor(.secondary)
            }
        }
        .frame(minWidth: 800, minHeight: 500)
    }
}
```

**Step 4: Build to verify**

```bash
cd /Users/dominikkeller/Documents/projects/superset/Superset
swift build
```

Expected: BUILD SUCCEEDED

**Step 5: Commit**

```bash
git add Sources/Views/ Sources/ContentView.swift
git commit -m "feat: add sidebar with project list and folder picker"
```

---

### Task 4: Terminal Emulator Integration

**Files:**
- Create: `Superset/Sources/Views/TerminalTabView.swift`
- Create: `Superset/Sources/Views/TerminalSessionView.swift`
- Create: `Superset/Sources/Models/TerminalSession.swift`

**Step 1: Create TerminalSession model**

Create `Superset/Sources/Models/TerminalSession.swift`:

```swift
import Foundation

@Observable
final class TerminalSession: Identifiable {
    let id = UUID()
    let projectPath: String
    var title: String

    init(projectPath: String, title: String = "claude") {
        self.projectPath = projectPath
        self.title = title
    }
}
```

**Step 2: Create TerminalSessionView wrapping SwiftTerm**

Create `Superset/Sources/Views/TerminalSessionView.swift`:

```swift
import SwiftUI
import SwiftTerm
import AppKit

struct TerminalSessionView: NSViewRepresentable {
    let session: TerminalSession

    func makeNSView(context: Context) -> LocalProcessTerminalView {
        let terminalView = LocalProcessTerminalView(frame: .zero)

        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        let claudePath = "/Users/dominikkeller/.local/bin/claude"

        // Set up environment
        var env = Terminal.getEnvironmentVariables(termName: "xterm-256color")
        env.append("HOME=\(NSHomeDirectory())")
        // Inherit PATH
        if let path = ProcessInfo.processInfo.environment["PATH"] {
            env.append("PATH=\(path)")
        }

        // Start shell then run claude
        terminalView.startProcess(
            executable: shell,
            args: [shell, "-l", "-c", "cd \(session.projectPath.shellEscaped) && \(claudePath)"],
            environment: env,
            execName: "claude"
        )

        // Dark theme
        let darkBg = Terminal.Color(red: 30, green: 30, blue: 30)
        let lightFg = Terminal.Color(red: 204, green: 204, blue: 204)
        terminalView.nativeForegroundColor = NSColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1)
        terminalView.nativeBackgroundColor = NSColor(red: 0.118, green: 0.118, blue: 0.118, alpha: 1)

        // Font
        terminalView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)

        return terminalView
    }

    func updateNSView(_ nsView: LocalProcessTerminalView, context: Context) {
        // No dynamic updates needed
    }
}

private extension String {
    var shellEscaped: String {
        "'" + replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
```

**Step 3: Create TerminalTabView with tab management**

Create `Superset/Sources/Views/TerminalTabView.swift`:

```swift
import SwiftUI

struct TerminalTabView: View {
    let project: Project
    @State private var sessions: [TerminalSession] = []
    @State private var selectedSessionID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            // Tab bar
            HStack(spacing: 0) {
                ForEach(sessions) { session in
                    tabButton(for: session)
                }

                Button(action: addSession) {
                    Image(systemName: "plus")
                        .font(.system(size: 12))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(.horizontal, 4)
            .padding(.top, 4)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))

            Divider()

            // Terminal
            if let session = sessions.first(where: { $0.id == selectedSessionID }) {
                TerminalSessionView(session: session)
                    .id(session.id)
            } else {
                Spacer()
                Text("No sessions")
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
        .onAppear {
            if sessions.isEmpty {
                addSession()
            }
        }
        .onChange(of: project.id) {
            sessions = []
            selectedSessionID = nil
            addSession()
        }
    }

    private func addSession() {
        let session = TerminalSession(projectPath: project.path)
        sessions.append(session)
        selectedSessionID = session.id
    }

    @ViewBuilder
    private func tabButton(for session: TerminalSession) -> some View {
        Button(action: { selectedSessionID = session.id }) {
            HStack(spacing: 6) {
                Text(session.title)
                    .font(.system(size: 12))

                Button(action: { closeSession(session) }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                selectedSessionID == session.id
                    ? Color(nsColor: .controlBackgroundColor)
                    : Color.clear
            )
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
    }

    private func closeSession(_ session: TerminalSession) {
        sessions.removeAll { $0.id == session.id }
        if selectedSessionID == session.id {
            selectedSessionID = sessions.first?.id
        }
    }
}
```

**Step 4: Update ContentView to use TerminalTabView**

Replace the detail section in `ContentView.swift`:

```swift
// Replace the detail: block:
} detail: {
    if let project = selectedProject {
        TerminalTabView(project: project)
    } else {
        Text("Select a project")
            .foregroundColor(.secondary)
    }
}
```

**Step 5: Build to verify**

```bash
cd /Users/dominikkeller/Documents/projects/superset/Superset
swift build
```

Expected: BUILD SUCCEEDED

**Step 6: Commit**

```bash
git add Sources/
git commit -m "feat: add terminal emulator with SwiftTerm and tab management"
```

---

### Task 5: Dark Theme & Window Styling

**Files:**
- Modify: `Superset/Sources/SupersetApp.swift`
- Modify: `Superset/Sources/ContentView.swift`

**Step 1: Update app entry point for dark mode and window title**

Update `SupersetApp.swift`:

```swift
import SwiftUI

@main
struct SupersetApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1100, height: 700)
    }
}
```

**Step 2: Style the sidebar background**

Update `ContentView.swift` — add dark background to sidebar:

```swift
NavigationSplitView {
    SidebarView(store: store, selectedProjectID: $selectedProjectID)
        .frame(minWidth: 200)
        .background(Color(nsColor: NSColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)))
} detail: {
    // ...
}
.frame(minWidth: 800, minHeight: 500)
.preferredColorScheme(.dark)
```

**Step 3: Build and run to verify visually**

```bash
cd /Users/dominikkeller/Documents/projects/superset/Superset
swift build && swift run
```

Expected: App launches with dark theme, sidebar on left, terminal area on right.

**Step 4: Commit**

```bash
git add Sources/
git commit -m "feat: add dark theme and window styling"
```

---

### Task 6: Agent Count Tracking & Final Polish

**Files:**
- Modify: `Superset/Sources/ContentView.swift`
- Modify: `Superset/Sources/Views/SidebarView.swift`

**Step 1: Track active sessions per project in ContentView**

Update `ContentView.swift` to track session counts and pass them to the sidebar. Add a `@State private var sessionCounts: [UUID: Int] = [:]` and wire it through.

**Step 2: Update SidebarView to display counts**

Pass the count into `ProjectRow` so the agent count badge shows the real number of active terminal tabs per project.

**Step 3: Build, run, and manually test the full flow**

```bash
cd /Users/dominikkeller/Documents/projects/superset/Superset
swift build && swift run
```

Test:
1. Click "+ New Workspace" -> pick a folder -> project appears in sidebar
2. Click project -> terminal opens with claude
3. Click "+" tab button -> new claude session opens
4. Agent count updates
5. Right-click project -> Remove works
6. Restart app -> projects persist

**Step 4: Commit**

```bash
git add Sources/
git commit -m "feat: add agent count tracking and final polish"
```
