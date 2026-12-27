import SwiftUI

extension ShapeStyle where Self == Color {
    static var mCanvas: Color { Color("Canvas") }
    static var mGrouped: Color { Color("Grouped") }
    static var mCard: Color { Color("Card") }
    static var mSunken: Color { Color("Sunken") }
    static var mTextPrimary: Color { Color("TextPrimary") }
    static var mTextSecondary: Color { Color("TextSecondary") }
    static var mTextTertiary: Color { Color("TextTertiary") }
    static var mOnAccent: Color { Color("OnAccent") }
    static var mBorder: Color { Color("BorderSubtle") }
    static var mBorderStrong: Color { Color("BorderStrong") }
    static var mAccent: Color { Color("Accent") }
    static var mAccentSubtle: Color { Color("AccentSubtle") }
    static var mScrim: Color { Color("Scrim") }
}

enum Tone: String, CaseIterable, Sendable {
    case neutral
    case accent
    case ok
    case medical
    case caution
    case urgent
    case memorial

    var foreground: Color {
        switch self {
        case .neutral: Color("TextSecondary")
        case .accent: Color("Accent")
        case .ok: Color("OkFg")
        case .medical: Color("MedicalFg")
        case .caution: Color("CautionFg")
        case .urgent: Color("UrgentFg")
        case .memorial: Color("MemorialFg")
        }
    }

    var background: Color {
        switch self {
        case .neutral: Color("Sunken")
        case .accent: Color("AccentSubtle")
        case .ok: Color("OkBg")
        case .medical: Color("MedicalBg")
        case .caution: Color("CautionBg")
        case .urgent: Color("UrgentBg")
        case .memorial: Color("MemorialBg")
        }
    }
}

nonisolated enum Space {
    static let s2: CGFloat = 2
    static let s4: CGFloat = 4
    static let s8: CGFloat = 8
    static let s12: CGFloat = 12
    static let s16: CGFloat = 16
    static let s20: CGFloat = 20
    static let s24: CGFloat = 24
    static let s32: CGFloat = 32
    static let s40: CGFloat = 40
}

nonisolated enum Radius {
    static let r8: CGFloat = 8
    static let r12: CGFloat = 12
    static let r16: CGFloat = 16
    static let r20: CGFloat = 20
    static let r28: CGFloat = 28
}

extension Font {
    static var mLargeTitle: Font { .system(.largeTitle, design: .rounded, weight: .bold) }
    static var mTitle1: Font { .system(.title, design: .rounded, weight: .bold) }
    static var mTitle2: Font { .system(.title2, design: .rounded, weight: .bold) }
    static var mTitle3: Font { .system(.title3, design: .rounded, weight: .semibold) }
    static var mHeadline: Font { .headline }
    static var mBody: Font { .body }
    static var mBodyEmphasized: Font { .body.weight(.semibold) }
    static var mCallout: Font { .callout }
    static var mSubheadline: Font { .subheadline }
    static var mSubheadlineEmphasized: Font { .subheadline.weight(.semibold) }
    static var mFootnote: Font { .footnote }
    static var mFootnoteEmphasized: Font { .footnote.weight(.semibold) }
    static var mCaption: Font { .caption }
    static var mCaptionEmphasized: Font { .caption.weight(.medium) }
    static var mCaption2: Font { .caption2 }
}

extension View {
    func miagoCardShadow() -> some View {
        shadow(color: Color(red: 0.24, green: 0.16, blue: 0.08).opacity(0.07), radius: 6, x: 0, y: 2)
    }

    func miagoRaisedShadow() -> some View {
        shadow(color: Color(red: 0.24, green: 0.16, blue: 0.08).opacity(0.16), radius: 14, x: 0, y: 8)
    }

    func miagoCard(padding: CGFloat = Space.s16, radius: CGFloat = Radius.r20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.mCard, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .miagoCardShadow()
    }

    func miagoScreenBackground() -> some View {
        background(Color.mCanvas.ignoresSafeArea())
    }
}
