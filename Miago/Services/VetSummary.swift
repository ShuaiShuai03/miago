import Foundation
import MiagoKit
import UIKit

struct VetSummarySection: Hashable, Sendable, Identifiable {
    enum Kind: String, Hashable, Sendable {
        case reason
        case lastThirtyDays
        case treatments
        case vaccines
        case food
    }

    var kind: Kind
    var title: String
    var body: String

    var id: Kind { kind }
}

struct VetSummaryContent: Hashable, Sendable {
    var petName: String
    var identity: String
    var reason: String
    var sections: [VetSummarySection]
    var footer: String
    var photo: Data?
    var fileName: String

    func section(_ kind: VetSummarySection.Kind) -> VetSummarySection? {
        sections.first { $0.kind == kind }
    }
}

enum VetSummary {
    static let recentDays = 30
    static let treatAverageDays = AssessmentOptions.standard.snackWindowDays

    static func suggestedReason(pet: Pet, now: Date = .now, calendar: Calendar = .current) -> String {
        let from = calendar.date(byAdding: .day, value: -AssessmentOptions.standard.symptomWindowDays, to: calendar.startOfDay(for: now)) ?? now
        guard let latest = (pet.symptomChecks ?? []).filter({ $0.date >= from && $0.date <= now }).max(by: { $0.date < $1.date }) else { return "" }
        let signs = SymptomText.phrase(rawIDs: latest.symptomIDs, species: pet.species)
        return String(localized: "\(signs), \(latest.duration.sincePhrase) (checked \(Fmt.day(latest.date))).")
    }

    static func identity(pet: Pet, now: Date, settings: AppSettings) -> String {
        var parts: [String] = [pet.species.label]
        var sexParts: [String] = []
        switch pet.sex {
        case .female: sexParts.append(String(localized: "female"))
        case .male: sexParts.append(String(localized: "male"))
        case .unknown: break
        }
        if pet.isNeutered { sexParts.append(String(localized: "neutered")) }
        if !sexParts.isEmpty { parts.append(Fmt.phrases(sexParts)) }
        if pet.knownBreed != nil { parts.append(pet.breedLabel) }
        if let age = pet.ageText(now: now) { parts.append(age) }
        if let weight = pet.latestWeight { parts.append(Fmt.weight(weight.kilograms, unit: settings.weightUnit)) }
        return parts.joined(separator: " · ")
    }

    static func make(pet: Pet, reason: String, now: Date = .now, settings: AppSettings, calendar: Calendar = .current) -> VetSummaryContent {
        let unit = settings.weightUnit
        let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        var sections: [VetSummarySection] = []
        if !trimmedReason.isEmpty {
            sections.append(VetSummarySection(kind: .reason, title: String(localized: "Reason for visit"), body: trimmedReason))
        }
        sections.append(VetSummarySection(kind: .lastThirtyDays, title: String(localized: "Last \(recentDays) days"), body: recent(pet: pet, now: now, unit: unit, calendar: calendar)))
        sections.append(VetSummarySection(kind: .treatments, title: String(localized: "Treatments"), body: treatments(pet: pet)))
        sections.append(VetSummarySection(kind: .vaccines, title: String(localized: "Vaccines"), body: vaccines(pet: pet)))
        sections.append(VetSummarySection(kind: .food, title: String(localized: "Food"), body: food(pet: pet, now: now, calendar: calendar)))
        return VetSummaryContent(
            petName: pet.name,
            identity: identity(pet: pet, now: now, settings: settings),
            reason: trimmedReason,
            sections: sections,
            footer: String(localized: "Prepared by the owner with Miago on \(Fmt.fullDay(now)). Owner-recorded information."),
            photo: pet.photo,
            fileName: fileName(petName: pet.name)
        )
    }

    static func fileName(petName: String) -> String {
        let allowed = petName.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        let safe = String(String.UnicodeScalarView(allowed))
        return "Miago-\(safe.isEmpty ? "pet" : safe)-summary.pdf"
    }

    private static func recent(pet: Pet, now: Date, unit: WeightUnit, calendar: Calendar) -> String {
        let from = calendar.date(byAdding: .day, value: -recentDays, to: calendar.startOfDay(for: now)) ?? now
        var sentences: [String] = []

        let weights = (pet.weights ?? []).filter { $0.date >= from && $0.date <= now }.sorted { $0.date < $1.date }
        if let first = weights.first, let last = weights.last, weights.count > 1 {
            sentences.append(String(localized: "Weight \(Fmt.weight(first.kilograms, unit: unit)) on \(Fmt.day(first.date)) → \(Fmt.weight(last.kilograms, unit: unit)) on \(Fmt.day(last.date))."))
        } else if let only = weights.first {
            sentences.append(String(localized: "Weight \(Fmt.weight(only.kilograms, unit: unit)) on \(Fmt.day(only.date))."))
        } else if let latest = pet.latestWeight {
            sentences.append(String(localized: "No weight in this period; last was \(Fmt.weight(latest.kilograms, unit: unit)) on \(Fmt.fullDay(latest.date))."))
        } else {
            sentences.append(String(localized: "No weight recorded."))
        }

        if let condition = pet.latestBodyCondition {
            sentences.append(String(localized: "Body condition \(BodyConditionText.scoreOfNine(condition.score)) (owner scored, \(Fmt.day(condition.date)))."))
        }

        var symptoms: [(date: Date, text: String)] = []
        let checks = (pet.symptomChecks ?? []).filter { $0.date >= from && $0.date <= now }
        for check in checks {
            let signs = SymptomText.phrase(rawIDs: check.symptomIDs, species: pet.species)
            symptoms.append((check.date, String(localized: "\(signs) (\(Fmt.day(check.date)), \(check.duration.sincePhrase))")))
        }
        for event in pet.healthEvents ?? [] where event.kind == .symptom && event.date >= from && event.date <= now {
            let duplicatesCheck = checks.contains { abs($0.date.timeIntervalSince(event.date)) < 1 && $0.symptomIDs == event.symptomIDs }
            if duplicatesCheck { continue }
            let title = event.title.isEmpty ? SymptomText.phrase(rawIDs: event.symptomIDs, species: pet.species) : event.title
            symptoms.append((event.date, String(localized: "\(title) (\(Fmt.day(event.date)))")))
        }
        if symptoms.isEmpty {
            sentences.append(String(localized: "No symptoms noted."))
        } else {
            let listed = Fmt.alternatives(symptoms.sorted { $0.date > $1.date }.map(\.text))
            sentences.append(String(localized: "Symptoms noted: \(listed)."))
        }
        return Fmt.sentences(sentences)
    }

    private static func treatments(pet: Pet) -> String {
        let current = pet.activeTreatments.filter(\.isDosed).sorted { $0.createdAt < $1.createdAt }
        guard !current.isEmpty else { return String(localized: "No current medicines recorded.") }
        return Fmt.sentences(current.map { treatment -> String in
            let name = treatment.name.isEmpty ? treatment.kind.label : treatment.name
            let frequency = treatment.frequency.label.lowercasedFirst
            if let last = treatment.lastGivenDate {
                return String(localized: "\(name), \(frequency), last given \(Fmt.fullDay(last)).")
            }
            return String(localized: "\(name), \(frequency), no dose logged yet.")
        })
    }

    private static func vaccines(pet: Pet) -> String {
        let records = (pet.treatments ?? []).filter { $0.kind == .vaccine }.sorted { first, second in
            let firstDate = first.lastGivenDate ?? first.startDate
            let secondDate = second.lastGivenDate ?? second.startDate
            if firstDate != secondDate { return firstDate > secondDate }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
        guard !records.isEmpty else { return String(localized: "No vaccines recorded.") }
        return Fmt.sentences(records.map { treatment -> String in
            let name = treatment.name.isEmpty ? treatment.kind.label : treatment.name
            let date = treatment.lastGivenDate ?? treatment.startDate
            return String(localized: "\(name), \(Fmt.fullDay(date)).")
        })
    }

    private static func food(pet: Pet, now: Date, calendar: Calendar) -> String {
        var sentences: [String] = []
        let note = pet.foodNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty {
            sentences.append(note.hasSuffix(".") || note.hasSuffix("。") ? note : Fmt.sentence(note))
        }
        let totals = (pet.snackLogs ?? []).map { SnackDayTotal(day: $0.date, kcal: $0.kcal) }
        let window = Nutrition.snackWindow(entries: totals, allowanceKcal: pet.treatAllowance(now: now, calendar: calendar)?.kcal ?? 0, lastDays: treatAverageDays, now: now, calendar: calendar)
        if window.daysLogged > 0 {
            let average = window.totalKcal / Double(window.daysLogged)
            sentences.append(String(localized: "Treats average \(Fmt.kcal(average)) a day over \(Count.days(window.daysLogged)) logged this week."))
        } else {
            sentences.append(String(localized: "No treats logged this week."))
        }
        if sentences.count == 1, note.isEmpty {
            sentences.insert(String(localized: "No food note."), at: 0)
        }
        return Fmt.sentences(sentences)
    }

    static func text(_ content: VetSummaryContent) -> String {
        var lines: [String] = [content.petName, content.identity, ""]
        for section in content.sections {
            lines.append(section.title)
            lines.append(section.body)
            lines.append("")
        }
        lines.append(content.footer)
        return lines.joined(separator: "\n")
    }

    static var pageSize: CGSize {
        Locale.current.measurementSystem == .us ? CGSize(width: 612, height: 792) : CGSize(width: 595, height: 842)
    }

    static func pdf(_ content: VetSummaryContent) -> Data {
        let page = CGRect(origin: .zero, size: pageSize)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: String(localized: "\(content.petName): summary for your vet"),
            kCGPDFContextCreator as String: "Miago"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: page, format: format)
        let margin: CGFloat = 48
        let width = page.width - margin * 2
        let ink = UIColor.black
        let muted = UIColor(white: 0.36, alpha: 1)

        func attributed(_ string: String, size: CGFloat, weight: UIFont.Weight, color: UIColor) -> NSAttributedString {
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 2
            return NSAttributedString(string: string, attributes: [
                .font: UIFont.systemFont(ofSize: size, weight: weight),
                .foregroundColor: color,
                .paragraphStyle: paragraph
            ])
        }

        func height(_ text: NSAttributedString, width: CGFloat) -> CGFloat {
            ceil(text.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height)
        }

        return renderer.pdfData { context in
            context.beginPage()
            var y = margin
            let photoSide: CGFloat = 64
            var textX = margin
            if let image = PhotoCodec.image(from: content.photo) {
                let frame = CGRect(x: margin, y: y, width: photoSide, height: photoSide)
                context.cgContext.saveGState()
                UIBezierPath(roundedRect: frame, cornerRadius: 12).addClip()
                let scale = max(photoSide / max(image.size.width, 1), photoSide / max(image.size.height, 1))
                let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                image.draw(in: CGRect(x: frame.midX - drawn.width / 2, y: frame.midY - drawn.height / 2, width: drawn.width, height: drawn.height))
                context.cgContext.restoreGState()
                textX = margin + photoSide + 16
            }
            let headerWidth = page.width - margin - textX
            let name = attributed(content.petName, size: 24, weight: .bold, color: ink)
            let identity = attributed(content.identity, size: 12, weight: .regular, color: muted)
            let nameHeight = height(name, width: headerWidth)
            let identityHeight = height(identity, width: headerWidth)
            let headerHeight = max(photoSide, nameHeight + 4 + identityHeight)
            let headerTop = y + (headerHeight - (nameHeight + 4 + identityHeight)) / 2
            name.draw(with: CGRect(x: textX, y: headerTop, width: headerWidth, height: nameHeight), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
            identity.draw(with: CGRect(x: textX, y: headerTop + nameHeight + 4, width: headerWidth, height: identityHeight), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
            y += headerHeight + 16

            context.cgContext.setStrokeColor(UIColor(white: 0.8, alpha: 1).cgColor)
            context.cgContext.setLineWidth(0.5)
            context.cgContext.move(to: CGPoint(x: margin, y: y))
            context.cgContext.addLine(to: CGPoint(x: page.width - margin, y: y))
            context.cgContext.strokePath()
            y += 18

            let footer = attributed(content.footer, size: 9, weight: .regular, color: muted)
            let footerHeight = height(footer, width: width)
            let bottomLimit = page.height - margin - footerHeight - 12

            for section in content.sections {
                let title = attributed(section.title, size: 10, weight: .semibold, color: muted)
                let body = attributed(section.body, size: 12, weight: .regular, color: ink)
                let titleHeight = height(title, width: width)
                let available = bottomLimit - y - titleHeight - 4
                guard available > 14 else { break }
                let bodyHeight = min(height(body, width: width), available)
                title.draw(with: CGRect(x: margin, y: y, width: width, height: titleHeight), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                y += titleHeight + 4
                body.draw(with: CGRect(x: margin, y: y, width: width, height: bodyHeight), options: [.usesLineFragmentOrigin, .usesFontLeading, .truncatesLastVisibleLine], context: nil)
                y += bodyHeight + 16
            }

            let lockup = BrandPDF.lockupSize(height: 14)
            footer.draw(with: CGRect(x: margin, y: page.height - margin - footerHeight, width: width - lockup.width - 12, height: footerHeight), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
            BrandPDF.drawLockup(trailing: page.width - margin, bottom: page.height - margin)
        }
    }

    static func writePDF(_ content: VetSummaryContent) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("MiagoVetSummary", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(content.fileName)
        try pdf(content).write(to: url, options: .atomic)
        return url
    }
}
