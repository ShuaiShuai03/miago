import Foundation
import MiagoKit
import UIKit

struct KeepsakeEntry: Sendable {
    let date: Date
    let caption: String
    let photo: Data?
    let isMilestone: Bool
}

struct KeepsakeContent: Sendable {
    let name: String
    let yearsLine: String
    let togetherLine: String?
    let cover: Data?
    let entries: [KeepsakeEntry]
}

enum KeepsakeBook {
    static let pageSize = CGSize(width: 595, height: 842)
    static let entriesPerPage = 2
    private static let margin: CGFloat = 48

    static func content(for pet: Pet, now: Date = .now, calendar: Calendar = .current) -> KeepsakeContent {
        let entries = (pet.memories ?? [])
            .filter { !$0.isLetter }
            .sorted { $0.date < $1.date }
            .map { KeepsakeEntry(date: $0.date, caption: $0.caption, photo: $0.photo, isMilestone: $0.isMilestone) }
        let yearsLine: String
        if pet.status == .remembered {
            yearsLine = JourneyText.yearRange(birthDate: pet.birthDate, homeDate: pet.homeDate, passedDate: pet.passedDate ?? now, calendar: calendar)
        } else if let start = pet.birthDate ?? pet.homeDate {
            yearsLine = String(localized: "Since \(String(calendar.component(.year, from: start)))")
        } else {
            yearsLine = ""
        }
        let together = (pet.homeDate ?? pet.birthDate).map {
            JourneyText.yearsTogether(from: $0, to: pet.passedDate ?? now, calendar: calendar)
        }
        return KeepsakeContent(name: pet.displayName.sentenceCased, yearsLine: yearsLine, togetherLine: together, cover: pet.photo, entries: entries)
    }

    static func pageCount(entryCount: Int) -> Int {
        1 + Int((Double(entryCount) / Double(entriesPerPage)).rounded(.up))
    }

    static func pdf(for pet: Pet, now: Date = .now) -> Data {
        pdf(content(for: pet, now: now))
    }

    static func pdf(_ content: KeepsakeContent) -> Data {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: content.name]
        let bounds = CGRect(origin: .zero, size: pageSize)
        return UIGraphicsPDFRenderer(bounds: bounds, format: format).pdfData { context in
            context.beginPage()
            drawCover(content, in: bounds)
            var index = 0
            while index < content.entries.count {
                context.beginPage()
                fill(bounds, with: color("Canvas", fallback: .white))
                let slice = content.entries[index..<min(index + entriesPerPage, content.entries.count)]
                let slotHeight = (bounds.height - margin * 2 - 24 * CGFloat(entriesPerPage - 1)) / CGFloat(entriesPerPage)
                for (offset, entry) in slice.enumerated() {
                    let slot = CGRect(x: margin, y: margin + CGFloat(offset) * (slotHeight + 24), width: bounds.width - margin * 2, height: slotHeight)
                    drawEntry(entry, in: slot)
                }
                drawFooter(page: index / entriesPerPage + 2, name: content.name, in: bounds)
                index += entriesPerPage
            }
        }
    }

    static func fileName(for name: String) -> String {
        let cleaned = name.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        let base = cleaned.isEmpty ? String(localized: "Keepsake") : String(localized: "\(cleaned) keepsake book")
        return base + ".pdf"
    }

    static func write(for pet: Pet, now: Date = .now) throws -> URL {
        let content = content(for: pet, now: now)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Keepsake", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(for: content.name))
        try pdf(content).write(to: url, options: .atomic)
        return url
    }

    private static func color(_ name: String, fallback: UIColor) -> UIColor {
        UIColor(named: name)?.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)) ?? fallback
    }

    private static func font(_ size: CGFloat, _ weight: UIFont.Weight, rounded: Bool = false) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard rounded, let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }

    private static func fill(_ rect: CGRect, with color: UIColor) {
        color.setFill()
        UIRectFill(rect)
    }

    @discardableResult
    private static func draw(_ text: String, font: UIFont, color: UIColor, in rect: CGRect, alignment: NSTextAlignment = .left) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byWordWrapping
        let attributed = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: style])
        let needed = attributed.boundingRect(with: CGSize(width: rect.width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        let height = min(ceil(needed.height), rect.height)
        attributed.draw(with: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: height), options: [.usesLineFragmentOrigin, .usesFontLeading, .truncatesLastVisibleLine], context: nil)
        return height
    }

    private static func drawPhoto(_ data: Data?, in rect: CGRect, radius: CGFloat) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState()
        UIBezierPath(roundedRect: rect, cornerRadius: radius).addClip()
        if let image = PhotoCodec.image(from: data), image.size.width > 0, image.size.height > 0 {
            let scale = max(rect.width / image.size.width, rect.height / image.size.height)
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            image.draw(in: CGRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height))
        } else {
            fill(rect, with: color("AccentSubtle", fallback: .systemGray5))
        }
        context.restoreGState()
    }

    private static func drawCover(_ content: KeepsakeContent, in bounds: CGRect) {
        fill(bounds, with: color("Canvas", fallback: .white))
        let photoRect = CGRect(x: margin, y: margin, width: bounds.width - margin * 2, height: bounds.height * 0.56)
        drawPhoto(content.cover, in: photoRect, radius: 24)
        let primary = color("TextPrimary", fallback: .black)
        let secondary = color("TextSecondary", fallback: .darkGray)
        var y = photoRect.maxY + 40
        let width = bounds.width - margin * 2
        y += draw(content.name, font: font(44, .bold, rounded: true), color: primary, in: CGRect(x: margin, y: y, width: width, height: 120)) + 12
        y += draw(content.yearsLine, font: font(20, .medium), color: secondary, in: CGRect(x: margin, y: y, width: width, height: 40)) + 6
        if let together = content.togetherLine {
            draw(together, font: font(16, .regular), color: secondary, in: CGRect(x: margin, y: y, width: width, height: 40))
        }
    }

    private static func drawEntry(_ entry: KeepsakeEntry, in slot: CGRect) {
        let primary = color("TextPrimary", fallback: .black)
        let secondary = color("TextSecondary", fallback: .darkGray)
        let accent = color("Accent", fallback: .brown)
        let textHeight: CGFloat = 76
        var y = slot.minY
        if entry.photo != nil {
            let photoRect = CGRect(x: slot.minX, y: slot.minY, width: slot.width, height: slot.height - textHeight)
            drawPhoto(entry.photo, in: photoRect, radius: 18)
            y = photoRect.maxY + 12
        }
        let captionFont = entry.photo == nil ? font(20, .semibold, rounded: true) : font(16, .semibold)
        let captionLimit = entry.photo == nil ? slot.height - 48 : 40
        y += draw(entry.caption, font: captionFont, color: primary, in: CGRect(x: slot.minX, y: y, width: slot.width, height: captionLimit)) + 4
        var dateLine = Fmt.fullDay(entry.date)
        if entry.isMilestone {
            dateLine += " · " + String(localized: "Milestone")
        }
        draw(dateLine, font: font(12, .regular), color: entry.isMilestone ? accent : secondary, in: CGRect(x: slot.minX, y: y, width: slot.width, height: 20))
    }

    private static func drawFooter(page: Int, name: String, in bounds: CGRect) {
        let secondary = color("TextTertiary", fallback: .gray)
        draw("\(name) · \(page)", font: font(10, .regular), color: secondary, in: CGRect(x: margin, y: bounds.height - margin + 14, width: bounds.width - margin * 2, height: 16), alignment: .center)
        BrandPDF.drawLockup(trailing: bounds.width - margin, bottom: bounds.height - margin + 30, height: 12)
    }
}
