import Foundation
import SwiftUI

@Observable
final class ProjectStore {
    var projects: [Project] = []
    var gitInfos: [UUID: GitInfo] = [:]
    var gitPanels: [UUID: GitPanelData] = [:]

    private static let configDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".hive")
    private static let configFile = configDir.appendingPathComponent("config.json")

    static let palette: [Color] = [
        .blue, .purple, .pink, .red, .orange, .yellow, .green, .teal
    ]

    init() {
        load()
    }

    func addProject(path: String) {
        guard !projects.contains(where: { $0.path == path }) else { return }
        let colorIndex = projects.count % Self.palette.count
        let project = Project(path: path, colorIndex: colorIndex)
        projects.append(project)
        gitInfos[project.id] = GitInfo(projectPath: path)
        gitPanels[project.id] = GitPanelData(projectPath: path)
        save()
    }

    func setColorIndex(_ index: Int, for project: Project) {
        guard let i = projects.firstIndex(where: { $0.id == project.id }) else { return }
        projects[i].colorIndex = index
        save()
    }

    func removeProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        gitInfos.removeValue(forKey: project.id)
        gitPanels.removeValue(forKey: project.id)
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
            for project in projects {
                gitInfos[project.id] = GitInfo(projectPath: project.path)
                gitPanels[project.id] = GitPanelData(projectPath: project.path)
            }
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
