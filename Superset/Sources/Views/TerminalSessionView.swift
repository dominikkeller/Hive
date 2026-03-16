import SwiftUI
import SwiftTerm
import AppKit

final class DroppableTerminalView: LocalProcessTerminalView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        if sender.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: nil) {
            return .copy
        }
        return []
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        if sender.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: nil) {
            return .copy
        }
        return []
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] else {
            return false
        }
        let paths = urls.map(\.path).joined(separator: " ")
        insertText(paths as NSString, replacementRange: NSRange(location: 0, length: 0))
        return true
    }
}

struct TerminalSessionView: NSViewRepresentable {
    let session: TerminalSession

    func makeCoordinator() -> Coordinator {
        Coordinator(session: session)
    }

    func makeNSView(context: Context) -> DroppableTerminalView {
        if let cached = session.cachedTerminalView {
            return cached
        }

        let terminalView = DroppableTerminalView(frame: .zero)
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

        session.cachedTerminalView = terminalView
        session.startMonitoring()
        return terminalView
    }

    func updateNSView(_ nsView: DroppableTerminalView, context: Context) {}

    final class Coordinator: NSObject, LocalProcessTerminalViewDelegate, @unchecked Sendable {
        nonisolated(unsafe) let session: TerminalSession

        init(session: TerminalSession) {
            self.session = session
        }

        func processTerminated(source: TerminalView, exitCode: Int32?) {
            let sess = session
            let code = exitCode
            DispatchQueue.main.async {
                sess.activityTimer?.invalidate()
                if let code, code != 0 {
                    sess.status = .error
                    HiveNotifications.send(
                        title: "Agent Error",
                        body: "\(sess.title) exited with code \(code)",
                        projectPath: sess.projectPath
                    )
                } else {
                    sess.status = .finished
                    HiveNotifications.send(
                        title: "Agent Finished",
                        body: "\(sess.title) completed",
                        projectPath: sess.projectPath
                    )
                }
            }
        }

        func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
        func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
        func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    }
}
