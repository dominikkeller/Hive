import Foundation

struct GitChangedFile: Identifiable {
    let id = UUID()
    let path: String
    let directory: String
    let filename: String
    let additions: Int
    let deletions: Int
}

struct GitCommit: Identifiable {
    let id = UUID()
    let hash: String
    let message: String
    let timeAgo: String
}

@Observable
final class GitPanelData {
    var baseBranch: String = "main"
    var changedFiles: [GitChangedFile] = []
    var commits: [GitCommit] = []
    var fileCount: Int { changedFiles.count }
    var commitCount: Int { commits.count }

    private var timer: Timer?
    private let projectPath: String

    init(projectPath: String) {
        self.projectPath = projectPath
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    deinit {
        timer?.invalidate()
    }

    func refresh() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }

            // Detect base branch
            let base = self.detectBaseBranch()

            // Get current branch
            let currentBranch = self.run("git", "rev-parse", "--abbrev-ref", "HEAD") ?? ""

            // Changed files against base
            let diffOutput: String
            if currentBranch == base {
                // On base branch — show uncommitted changes
                diffOutput = self.run("git", "diff", "--numstat", "HEAD") ?? ""
            } else {
                diffOutput = self.run("git", "diff", "--numstat", "\(base)...HEAD") ?? ""
            }

            let files = diffOutput.split(separator: "\n").compactMap { line -> GitChangedFile? in
                let parts = line.split(separator: "\t", maxSplits: 2)
                guard parts.count == 3 else { return nil }
                let adds = Int(parts[0]) ?? 0
                let dels = Int(parts[1]) ?? 0
                let filePath = String(parts[2])
                let nsPath = filePath as NSString
                let dir = nsPath.deletingLastPathComponent
                let file = nsPath.lastPathComponent
                return GitChangedFile(
                    path: filePath,
                    directory: dir.isEmpty ? "" : dir,
                    filename: file,
                    additions: adds,
                    deletions: dels
                )
            }

            // Recent commits (up to 10)
            let logOutput = self.run(
                "git", "log", "--format=%h\t%s\t%cr", "-10"
            ) ?? ""

            let commitList = logOutput.split(separator: "\n").compactMap { line -> GitCommit? in
                let parts = line.split(separator: "\t", maxSplits: 2)
                guard parts.count == 3 else { return nil }
                return GitCommit(
                    hash: String(parts[0]),
                    message: String(parts[1]),
                    timeAgo: String(parts[2])
                )
            }

            DispatchQueue.main.async {
                self.baseBranch = base
                self.changedFiles = files
                self.commits = commitList
            }
        }
    }

    private func detectBaseBranch() -> String {
        // Check if 'main' exists, else try 'master'
        if run("git", "rev-parse", "--verify", "main") != nil {
            return "main"
        } else if run("git", "rev-parse", "--verify", "master") != nil {
            return "master"
        }
        return "main"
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
