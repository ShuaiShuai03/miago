import SwiftUI

enum MiagoButtonKind: Sendable {
    case primary
    case secondary
    case tonal
    case medical
    case destructive
    case plain
}

struct MiagoButtonStyle: ButtonStyle {
    var kind: MiagoButtonKind = .primary
    var fullWidth: Bool = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mHeadline)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .padding(.horizontal, Space.s20)
            .padding(.vertical, Space.s12)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: kind == .plain ? 44 : 50)
            .background(background, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
            .overlay {
                if kind == .secondary {
                    RoundedRectangle(cornerRadius: Radius.r16, style: .continuous)
                        .strokeBorder(.mBorderStrong, lineWidth: 1)
                }
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
            .contentShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary: .mOnAccent
        case .secondary: .mTextPrimary
        case .tonal: .mAccent
        case .medical: .mOnAccent
        case .destructive: Tone.urgent.foreground
        case .plain: .mAccent
        }
    }

    private var background: Color {
        switch kind {
        case .primary: .mAccent
        case .secondary: .mCard
        case .tonal: .mAccentSubtle
        case .medical: Tone.medical.foreground
        case .destructive: Tone.urgent.background
        case .plain: .clear
        }
    }
}

extension ButtonStyle where Self == MiagoButtonStyle {
    static var miagoPrimary: MiagoButtonStyle { MiagoButtonStyle(kind: .primary) }
    static var miagoSecondary: MiagoButtonStyle { MiagoButtonStyle(kind: .secondary) }
    static var miagoTonal: MiagoButtonStyle { MiagoButtonStyle(kind: .tonal) }
    static var miagoMedical: MiagoButtonStyle { MiagoButtonStyle(kind: .medical) }
    static var miagoDestructive: MiagoButtonStyle { MiagoButtonStyle(kind: .destructive) }
    static var miagoPlain: MiagoButtonStyle { MiagoButtonStyle(kind: .plain) }

    static func miago(_ kind: MiagoButtonKind, fullWidth: Bool = true) -> MiagoButtonStyle {
        MiagoButtonStyle(kind: kind, fullWidth: fullWidth)
    }
}

struct LoadingButton: View {
    let title: LocalizedStringKey
    var kind: MiagoButtonKind = .primary
    var isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s8) {
                if isLoading {
                    ProgressView().tint(kind == .primary || kind == .medical ? Color.mOnAccent : Color.mAccent)
                }
                Text(title)
            }
        }
        .buttonStyle(.miago(kind))
        .disabled(isLoading)
    }
}

struct SmallButtonStyle: ButtonStyle {
    var tone: Tone = .accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mSubheadlineEmphasized)
            .foregroundStyle(tone.foreground)
            .padding(.horizontal, Space.s12)
            .frame(minHeight: 34)
            .background(tone.background, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule().inset(by: -5))
    }
}

struct SmallOutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mSubheadlineEmphasized)
            .foregroundStyle(.mTextPrimary)
            .padding(.horizontal, Space.s12)
            .frame(minHeight: 34)
            .background(.mCard, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.mBorderStrong, lineWidth: 1) }
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule().inset(by: -5))
    }
}

extension ButtonStyle where Self == SmallOutlineButtonStyle {
    static var miagoSmallOutline: SmallOutlineButtonStyle { SmallOutlineButtonStyle() }
}

extension ButtonStyle where Self == SmallButtonStyle {
    static var miagoSmall: SmallButtonStyle { SmallButtonStyle() }
    static func miagoSmall(_ tone: Tone) -> SmallButtonStyle { SmallButtonStyle(tone: tone) }
}

struct CheckCircle: View {
    var isOn: Bool
    var tone: Tone = .accent
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            if isOn {
                Circle().fill(tone.foreground)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.46, weight: .bold))
                    .foregroundStyle(.mOnAccent)
            } else {
                Circle().strokeBorder(.mBorderStrong, lineWidth: 2)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct HeaderLinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mSubheadline)
            .foregroundStyle(.mAccent)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == HeaderLinkButtonStyle {
    static var miagoHeaderLink: HeaderLinkButtonStyle { HeaderLinkButtonStyle() }
}
