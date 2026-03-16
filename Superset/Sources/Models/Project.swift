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
