# Split-View Terminal Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add an optional right-side shell terminal paired with each agent tab, toggled via a button in the tab bar.

**Architecture:** Each agent `TerminalSession` gets a lazily-created companion shell `TerminalSession`. `TerminalSessionView` is parameterized to run either Claude or a plain shell. `TerminalTabView` uses `HSplitView` when split is active. Split visibility is tracked per-project in `SessionManager`.

**Tech Stack:** SwiftUI, SwiftTerm (LocalProcessTerminalView), macOS 14+

---

### Task 1: Add `TerminalKind` to `TerminalSession`

**Files:**
- Modify: `Superset/Sources/Models/TerminalSession.swift`

**Step 1: Add the kind enum and property**

Replace the full contents of `TerminalSession.swift` with:

```swift
import Foundation

enum TerminalKind {
    case agent
    case shell
}

@Observable
final class TerminalSession: Identifiable {
    let id = UUID()
    let projectPath: String
    let kind: TerminalKind
    var title: String

    init(projectPath: String, kind: TerminalKind = .agent, title: String? = nil) {
        self.projectPath = projectPath
        self.kind = kind
        self.title = title ?? (kind == .agent ? "claude" : "terminal")
    }
}
```

**Step 2: Build to verify no regressions**

Run: `cd Superset && swift build`
Expected: BUILD SUCCEEDED (existing code passes `TerminalSession(projectPath:)` which still works via default parameter)

**Step 3: Commit**

```bash
git add -A && git commit -m "feat: add TerminalKind enum to TerminalSession"
```

---

### Task 2: Parameterize `TerminalSessionView` for agent vs shell

**Files:**
- Modify: `Superset/Sources/Views/TerminalSessionView.swift`

**Step 1: Update `makeNSView` to branch on session kind**

Replace the `makeNSView` method body so it uses `session.kind` to decide the command:

```swift
func makeNSView(context: Context) -> LocalProcessTerminalView {
    let terminalView = LocalProcessTerminalView(frame: .zero)
    terminalView.processDelegate = context.coordinator

    let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"

    var env = Terminal.getEnvironmentVariables(termName: "xterm-256color")
    env.append("HOME=\(NSHomeDirectory())")
    if let path = ProcessInfo.processInfo.environment["PATH"] {
        env.append("PATH=\(path)")
    }

    switch session.kind {
    case .agent:
        let claudePath = "/Users/dominikkeller/.local/bin/claude --dangerously-skip-permissions"
        terminalView.startProcess(
            executable: shell,
            args: ["-l", "-c", claudePath],
            environment: env,
            execName: shell,
            currentDirectory: session.projectPath
        )
    case .shell:
        terminalView.startProcess(
            executable: shell,
            args: ["-l"],
            environment: env,
            execName: shell,
            currentDirectory: session.projectPath
        )
    }

    terminalView.nativeForegroundColor = NSColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1)
    terminalView.nativeBackgroundColor = NSColor(red: 0.118, green: 0.118, blue: 0.118, alpha: 1)
    terminalView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)

    return terminalView
}
```

**Step 2: Build to verify**

Run: `cd Superset && swift build`
Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add -A && git commit -m "feat: parameterize TerminalSessionView for agent vs shell"
```

---

### Task 3: Add shell session tracking to `SessionManager`

**Files:**
- Modify: `Superset/Sources/Models/SessionManager.swift`

**Step 1: Add split state and shell session storage**

Add these properties to `SessionManager`:

```swift
var splitVisibleByProject: [UUID: Bool] = [:]
var shellSessionByAgentSession: [UUID: TerminalSession] = [:]
```

Add these methods:

```swift
func isSplitVisible(for projectID: UUID) -> Bool {
    splitVisibleByProject[projectID] ?? false
}

func toggleSplit(for projectID: UUID) {
    splitVisibleByProject[projectID] = !isSplitVisible(for: projectID)
}

func shellSession(for agentSession: TerminalSession) -> TerminalSession {
    if let existing = shellSessionByAgentSession[agentSession.id] {
        return existing
    }
    let shell = TerminalSession(projectPath: agentSession.projectPath, kind: .shell)
    shellSessionByAgentSession[agentSession.id] = shell
    return shell
}
```

**Step 2: Clean up shell sessions when agent sessions are closed**

In `closeSession(_:projectID:)`, add cleanup before the existing `removeAll` line:

```swift
shellSessionByAgentSession.removeValue(forKey: session.id)
```

**Step 3: Build to verify**

Run: `cd Superset && swift build`
Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add -A && git commit -m "feat: add split state and shell session tracking to SessionManager"
```

---

### Task 4: Update `TerminalTabView` with split toggle and `HSplitView`

**Files:**
- Modify: `Superset/Sources/Views/TerminalTabView.swift`

**Step 1: Add the split toggle button**

In the `HStack` in the tab bar, after the "+" button and before `Spacer()`, add:

```swift
Button(action: { sessionManager.toggleSplit(for: project.id) }) {
    Image(systemName: "rectangle.split.2x1")
        .font(.system(size: 12))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .foregroundColor(
            sessionManager.isSplitVisible(for: project.id)
                ? .accentColor
                : .secondary
        )
}
.buttonStyle(.plain)
```

**Step 2: Replace the terminal ZStack body to support split view**

Replace the `ZStack` block (that contains `ForEach(sessions)` and the empty state) with:

```swift
ZStack {
    ForEach(sessions) { session in
        Group {
            if sessionManager.isSplitVisible(for: project.id) {
                HSplitView {
                    TerminalSessionView(session: session)
                    TerminalSessionView(session: sessionManager.shellSession(for: session))
                }
            } else {
                TerminalSessionView(session: session)
            }
        }
        .opacity(selectedSessionID == session.id ? 1 : 0)
        .allowsHitTesting(selectedSessionID == session.id)
    }

    if sessions.isEmpty {
        Text("No sessions")
            .foregroundColor(.secondary)
    }
}
```

**Step 3: Build to verify**

Run: `cd Superset && swift build`
Expected: BUILD SUCCEEDED

**Step 4: Manual test**

Run the app. Select a project. Verify:
1. Agent terminal works as before (no split visible by default).
2. Click the split icon — a shell terminal appears on the right in a draggable split.
3. Click the split icon again — shell hides, agent goes full width.
4. Switch agent tabs — each tab has its own shell.
5. Shell state persists when toggling off and back on.

**Step 5: Commit**

```bash
git add -A && git commit -m "feat: add optional split-view terminal to TerminalTabView"
```

## What stays the same
- Sidebar, project model, tab management, app structure — all untouched.
- Agent terminal behavior is identical.
