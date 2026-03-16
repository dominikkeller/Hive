import Foundation

@Observable
final class GitInfo {
    var branchName: String?
    var isDirty: Bool = false

    private var timer: Timer?
    private let projectPath: String

    init(projectPath: String) {
        self.projectPath = projectPath
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    deinit {
        timer?.invalidate()
    }

    private func refresh() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }
            let branch = self.run("git", "rev-parse", "--abbrev-ref", "HEAD")
            let status = self.run("git", "status", "--porcelain")
            DispatchQueue.main.async {
                self.branchName = branch
                self.isDirty = status != nil && !status!.isEmpty
            }
        }
    }

    private func run(_ args: String...) -> String? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = args
        process.currentDirectoryURL = URL(fileURLWithPath: projectPath)
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }
}
