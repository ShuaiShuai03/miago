import UIKit

enum BrandPDF {
    static func lockupSize(height: CGFloat) -> CGSize {
        let text = wordmark(height: height)
        return CGSize(width: height + height * 0.22 + ceil(text.size().width), height: height)
    }

    static func drawLockup(trailing: CGFloat, bottom: CGFloat, height: CGFloat = 14) {
        let size = lockupSize(height: height)
        let origin = CGPoint(x: trailing - size.width, y: bottom - height)
        let accent = UIColor(named: "Accent")?.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)) ?? .brown
        if let mark = UIImage(named: "LogoMark")?.withTintColor(accent, renderingMode: .alwaysOriginal) {
            mark.draw(in: CGRect(x: origin.x, y: origin.y, width: height, height: height))
        }
        let text = wordmark(height: height)
        let textSize = text.size()
        text.draw(at: CGPoint(x: origin.x + height + height * 0.22, y: origin.y + (height - textSize.height) / 2))
    }

    private static func wordmark(height: CGFloat) -> NSAttributedString {
        let base = UIFont.systemFont(ofSize: height * 0.8, weight: .bold)
        let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: height * 0.8) } ?? base
        let ink = UIColor(named: "TextPrimary")?.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)) ?? .black
        return NSAttributedString(string: "Miago", attributes: [.font: font, .foregroundColor: ink])
    }
}
