import Foundation

@Observable
final class SessionManager {
    var sessionsByProject: [UUID: [TerminalSession]] = [:]
    var selectedSessionByProject: [UUID: UUID] = [:]
    var splitVisibleByProject: [UUID: Bool] = [:]
    var shellSessionByAgentSession: [UUID: TerminalSession] = [:]

    func sessions(for projectID: UUID) -> [TerminalSession] {
        sessionsByProject[projectID] ?? []
    }

    func selectedSessionID(for projectID: UUID) -> UUID? {
        selectedSessionByProject[projectID]
    }

    func addSession(for project: Project) {
        let session = TerminalSession(projectPath: project.path)
        sessionsByProject[project.id, default: []].append(session)
        selectedSessionByProject[project.id] = session.id
    }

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

    func closeSession(_ session: TerminalSession, projectID: UUID) {
        shellSessionByAgentSession.removeValue(forKey: session.id)
        sessionsByProject[projectID]?.removeAll { $0.id == session.id }
        if selectedSessionByProject[projectID] == session.id {
            selectedSessionByProject[projectID] = sessionsByProject[projectID]?.first?.id
        }
    }

    func selectSession(_ sessionID: UUID, projectID: UUID) {
        selectedSessionByProject[projectID] = sessionID
    }

    func sessionCount(for projectID: UUID) -> Int {
        sessionsByProject[projectID]?.count ?? 0
    }

    func ensureSession(for project: Project) {
        if sessions(for: project.id).isEmpty {
            addSession(for: project)
        }
    }
}
