import SwiftUI

struct TerminalTabView: View {
    let project: Project
    let sessionManager: SessionManager

    private var sessions: [TerminalSession] {
        sessionManager.sessions(for: project.id)
    }

    private var selectedSessionID: UUID? {
        sessionManager.selectedSessionID(for: project.id)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Tab bar
            HStack(spacing: 2) {
                ForEach(sessions) { session in
                    tabButton(for: session)
                }

                Button(action: { sessionManager.addSession(for: project) }) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .help("New Session")

                Button(action: { sessionManager.toggleSplit(for: project.id) }) {
                    Image(systemName: "rectangle.split.2x1")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(
                            sessionManager.isSplitVisible(for: project.id)
                                ? .accentColor
                                : .secondary
                        )
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .help("Toggle Split View")

                Spacer()
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)

            // Terminal area
            ZStack {
                ForEach(sessions) { session in
                    Group {
                        if sessionManager.isSplitVisible(for: project.id) {
                            HStack(spacing: 1) {
                                terminalPane(session: session, label: "Claude", color: .cyan)
                                terminalPane(
                                    session: sessionManager.shellSession(for: session),
                                    label: "Terminal",
                                    color: .orange
                                )
                            }
                            .padding(6)
                        } else {
                            TerminalSessionView(session: session)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                                )
                                .padding(6)
                        }
                    }
                    .opacity(selectedSessionID == session.id ? 1 : 0)
                    .allowsHitTesting(selectedSessionID == session.id)
                }

                if sessions.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "terminal")
                            .font(.system(size: 28))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("No sessions")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func terminalPane(session: TerminalSession, label: String, color: Color) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Circle()
                    .fill(session.kind == .agent ? statusColor(for: session.status) : color)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.3)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)

            TerminalSessionView(session: session)
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func tabButton(for session: TerminalSession) -> some View {
        let isSelected = selectedSessionID == session.id

        Button(action: { sessionManager.selectSession(session.id, projectID: project.id) }) {
            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor(for: session.status))
                    .frame(width: 6, height: 6)

                Text(session.title)
                    .font(.system(size: 12, weight: isSelected ? .medium : .regular))

                Button(action: { sessionManager.closeSession(session, projectID: project.id) }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(.secondary.opacity(0.6))
                        .frame(width: 16, height: 16)
                        .background(Circle().fill(Color.white.opacity(0.05)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected
                        ? Color.white.opacity(0.08)
                        : Color.clear
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func statusColor(for status: AgentStatus) -> Color {
        switch status {
        case .active: .green
        case .idle: .yellow
        case .finished: Color(.systemGray)
        case .error: .red
        }
    }
}
