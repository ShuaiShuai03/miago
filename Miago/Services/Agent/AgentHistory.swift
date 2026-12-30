import Foundation

struct AgentHistory {
    static let recentTurns = 20

    var url: URL

    static var standard: AgentHistory? {
        guard let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        return AgentHistory(url: folder.appendingPathComponent("AssistantHistory", isDirectory: true).appendingPathComponent("history.json"))
    }

    var undoFolder: URL {
        url.deletingLastPathComponent().appendingPathComponent("undo", isDirectory: true)
    }

    private struct File: Codable {
        var version: Int
        var turns: [AgentTurn]
    }

    private static let version = 2

    private func undoURL(_ id: UUID) -> URL {
        undoFolder.appendingPathComponent("\(id.uuidString).json")
    }

    func load() -> [AgentTurn] {
        guard let data = try? Data(contentsOf: url),
              var file = try? JSONDecoder().decode(File.self, from: data),
              file.version == Self.version else { return [] }
        for turn in file.turns.indices {
            for index in file.turns[turn].activities.indices where file.turns[turn].activities[index].status == .done {
                let id = file.turns[turn].activities[index].id
                file.turns[turn].activities[index].undo = (try? Data(contentsOf: undoURL(id))).flatMap { try? JSONDecoder().decode(AgentUndo.self, from: $0) }
            }
        }
        return file.turns
    }

    func save(_ turns: [AgentTurn]) -> Bool {
        let kept = turns.enumerated().filter { index, turn in
            index < Self.recentTurns || turn.activities.contains { $0.status == .done && $0.undo?.isDestructive == true }
        }.map(\.element)
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        var folder = url.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: undoFolder, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? folder.setResourceValues(values)
            var wanted: Set<String> = []
            for activity in kept.flatMap(\.activities) where activity.status == .done {
                let file = undoURL(activity.id)
                wanted.insert(file.lastPathComponent)
                if let undo = activity.undo, !FileManager.default.fileExists(atPath: file.path) {
                    try JSONEncoder().encode(undo).write(to: file, options: options)
                }
            }
            try JSONEncoder().encode(File(version: Self.version, turns: kept)).write(to: url, options: options)
            for name in (try? FileManager.default.contentsOfDirectory(atPath: undoFolder.path)) ?? [] where !wanted.contains(name) {
                try? FileManager.default.removeItem(at: undoFolder.appendingPathComponent(name))
            }
            return true
        } catch {
            return false
        }
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(at: undoFolder)
    }
}
