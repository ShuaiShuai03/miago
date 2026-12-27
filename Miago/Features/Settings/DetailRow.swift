import SwiftUI

struct DetailRow<Accessory: View>: View {
    var icon: String?
    var tone: Tone = .accent
    let title: Text
    var subtitle: Text?
    var value: Text?
    var showsChevron: Bool = true
    @ViewBuilder var accessory: () -> Accessory
    @ScaledMetric(relativeTo: .footnote) private var subtitleMinWidth: CGFloat = 96

    init(
        icon: String? = nil,
        tone: Tone = .accent,
        title: Text,
        subtitle: Text? = nil,
        value: Text? = nil,
        showsChevron: Bool = true,
        @ViewBuilder accessory: @escaping () -> Accessory = { EmptyView() }
    ) {
        self.icon = icon
        self.tone = tone
        self.title = title
        self.subtitle = subtitle
        self.value = value
        self.showsChevron = showsChevron
        self.accessory = accessory
    }

    var body: some View {
        HStack(spacing: Space.s12) {
            if let icon {
                IconTile(systemName: icon, tone: tone, size: 34)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        titleText.fixedSize()
                        subtitleText?
                            .frame(idealWidth: subtitleMinWidth, maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    valueText?
                        .multilineTextAlignment(.trailing)
                        .fixedSize()
                }
                VStack(alignment: .leading, spacing: Space.s2) {
                    titleText
                    subtitleText
                    valueText?.padding(.top, Space.s2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            accessory()
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    private var titleText: some View {
        title
            .font(.mBody)
            .foregroundStyle(.mTextPrimary)
            .multilineTextAlignment(.leading)
    }

    private var subtitleText: (some View)? {
        subtitle?
            .font(.mFootnote)
            .foregroundStyle(.mTextSecondary)
            .multilineTextAlignment(.leading)
    }

    private var valueText: (some View)? {
        value?
            .font(.mBody)
            .foregroundStyle(.mTextSecondary)
    }
}

struct ToggleRow: View {
    var icon: String?
    var tone: Tone = .accent
    let title: Text
    var subtitle: Text?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: Space.s12) {
                if let icon {
                    IconTile(systemName: icon, tone: tone, size: 34)
                }
                VStack(alignment: .leading, spacing: Space.s2) {
                    title
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                    subtitle?
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
            }
        }
        .tint(.mAccent)
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }
}

struct BannerActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mSubheadlineEmphasized)
            .foregroundStyle(.mTextPrimary)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Space.s12)
            .padding(.vertical, Space.s8)
            .frame(minHeight: 36)
            .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.r20, style: .continuous)
                    .strokeBorder(.mBorderStrong, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Rectangle().inset(by: -4))
            .padding(.top, Space.s8)
    }
}

struct InfoCard: View {
    let icon: String
    var tone: Tone = .accent
    let title: Text
    let message: Text
    var chip: Chip?

    var body: some View {
        HStack(alignment: .top, spacing: Space.s12) {
            IconTile(systemName: icon, tone: tone, size: 40)
            VStack(alignment: .leading, spacing: Space.s4) {
                title
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                message
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                if let chip {
                    chip.padding(.top, Space.s4)
                }
            }
            .multilineTextAlignment(.leading)
        }
        .miagoCard()
        .accessibilityElement(children: .combine)
    }
}
