import Foundation

struct SplitFile: Decodable {
    let splits: [String: [String: [String]]]
    let heldOut: [String: [String]]
}

struct SpeciesEntry: Decodable {
    let id: String
    let species: String
}

struct SpeciesConfig: Decodable {
    let classes: [SpeciesEntry]
}

enum SplitSupport {
    static func load(_ path: String) throws -> SplitFile {
        try JSONDecoder().decode(SplitFile.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
    }

    static func speciesByClass(_ path: String) throws -> [String: String] {
        let config = try JSONDecoder().decode(SpeciesConfig.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        return Dictionary(uniqueKeysWithValues: config.classes.map { ($0.id, $0.species) })
    }

    static func files(
        _ split: [String: [String]], cropDirectory: URL, species: String, speciesByClass: [String: String]
    ) -> [String: [URL]] {
        var result: [String: [URL]] = [:]
        for (classId, names) in split where species == "all" || speciesByClass[classId] == species {
            result[classId] = names.map { cropDirectory.appendingPathComponent($0) }
        }
        return result
    }
}
