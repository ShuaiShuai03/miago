import Foundation
import MiagoKit

enum SharedDocument: Codable, Hashable {
    case vetSummary(pet: UUID, reason: String)
    case keepsakeBook(pet: UUID)
}

enum AgentLink: Codable, Hashable {
    case route(Route)
    case sheet(SheetRoute)
    case share(SharedDocument)
}

struct AgentActivity: Codable, Identifiable {
    enum Status: String, Codable {
        case done
        case opened
        case notDone
        case undone
    }

    var id = UUID()
    var status: Status = .done
    var title: String
    var detail: String = ""
    var warning: TriageResult?
    var alerts: [String] = []
    var link: AgentLink?
    var undo: AgentUndo?
    var undoMessage: String?
    var petID: UUID?

    var canUndo: Bool { status == .done && undo != nil }

    private enum CodingKeys: String, CodingKey {
        case id, status, title, detail, warning, alerts, link, undoMessage, petID
    }

    static func done(_ title: String, _ detail: String = "", link: AgentLink? = nil) -> AgentActivity {
        AgentActivity(title: title, detail: detail, link: link)
    }

    static func opened(_ title: String, _ detail: String = "") -> AgentActivity {
        AgentActivity(status: .opened, title: title, detail: detail)
    }
}

struct AgentRefusal: Error {
    var message: String
    var link: AgentLink?

    init(_ message: String, link: AgentLink? = nil) {
        self.message = message
        self.link = link
    }
}
