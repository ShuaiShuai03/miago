import SwiftUI

struct LogoMark: View {
    var size: CGFloat = 36

    var body: some View {
        Image("LogoMark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct LogoLockup: View {
    var markSize: CGFloat = 36
    var font: Font = .mTitle3
    var markColor: Color = .mAccent
    var textColor: Color = .mTextPrimary

    var body: some View {
        HStack(spacing: markSize * 0.22) {
            LogoMark(size: markSize)
                .foregroundStyle(markColor)
            Text(verbatim: "Miago")
                .font(font)
                .foregroundStyle(textColor)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Miago"))
    }
}
