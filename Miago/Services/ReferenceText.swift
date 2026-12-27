import Foundation
import MiagoKit

extension ReferenceTopic {
    var label: String {
        switch self {
        case .weightAndNutrition: String(localized: "Weight and nutrition")
        case .lifeStages: String(localized: "Life stages")
        case .vaccinesAndParasites: String(localized: "Vaccines and parasites")
        case .warningSigns: String(localized: "Warning signs")
        case .dailyCare: String(localized: "Daily care")
        case .breedSuggestions: String(localized: "Breed suggestions")
        case .qualityOfLife: String(localized: "Quality of life")
        }
    }
}

extension Reference {
    var detail: String {
        if let year {
            return "\(publisher), \(year.formatted(.number.grouping(.never).locale(LanguageSwitch.locale)))"
        }
        return publisher
    }

    var shortCitation: String {
        "\(title) · \(detail)"
    }
}
