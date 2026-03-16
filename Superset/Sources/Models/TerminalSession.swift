import Foundation
import SwiftTerm
import AppKit

enum TerminalKind {
    case agent
    case shell
}

enum AgentStatus: String {
    case active    // producing output
    case idle      // no output for a few seconds, process alive
    case finished  // process exited cleanly
    case error     // process exited with non-zero code

    var color: String {
        switch self {
        case .active: "green"
        case .idle: "yellow"
        case .finished: "gray"
        case .error: "red"
        }
    }

    var sfSymbol: String {
        switch self {
        case .active: "circle.fill"
        case .idle: "circle.fill"
        case .finished: "checkmark.circle.fill"
        case .error: "exclamationmark.circle.fill"
        }
    }
}

@Observable
final class TerminalSession: Identifiable {
    let id = UUID()
    let projectPath: String
    let kind: TerminalKind
    var title: String
    var status: AgentStatus = .active
    var lastActivityDate: Date = Date()

    @ObservationIgnored
    nonisolated(unsafe) var cachedTerminalView: DroppableTerminalView?

    @ObservationIgnored
    nonisolated(unsafe) var activityTimer: Timer?

    @ObservationIgnored
    nonisolated(unsafe) var lastBufferHash: Int = 0

    init(projectPath: String, kind: TerminalKind = .agent, title: String? = nil) {
        self.projectPath = projectPath
        self.kind = kind
        self.title = title ?? (kind == .agent ? "claude" : "terminal")
    }

    func startMonitoring() {
        guard kind == .agent else { return }
        activityTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.checkActivity()
            }
        }
    }

    @MainActor private func checkActivity() {
        guard let tv = cachedTerminalView else { return }
        guard status != .finished && status != .error else { return }

        let terminal = tv.getTerminal()
        let rows = terminal.rows
        var hash = 0
        for row in 0..<rows {
            let line = terminal.getLine(row: row)
            hash = hash &+ line.debugDescription.hashValue
        }

        if hash != lastBufferHash {
            lastBufferHash = hash
            lastActivityDate = Date()
            if status != .active {
                status = .active
            }
        } else if status == .active && Date().timeIntervalSince(lastActivityDate) > 4.0 {
            status = .idle
            let projectName = (projectPath as NSString).lastPathComponent
            HiveNotifications.send(
                title: "Agent Ready",
                body: "\(title) in \(projectName) is waiting for input",
                projectPath: projectPath
            )
        }
    }
}
