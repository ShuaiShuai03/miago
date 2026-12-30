import SwiftUI

struct Chip: View {
    var tone: Tone = .neutral
    let text: LocalizedStringKey
    var icon: String?

    init(_ text: LocalizedStringKey, tone: Tone = .neutral, icon: String? = nil) {
        self.text = text
        self.tone = tone
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: Space.s4) {
            if let icon {
                Image(systemName: icon).font(.caption2.weight(.semibold))
            }
            Text(text).font(.mCaptionEmphasized)
        }
        .foregroundStyle(tone.foreground)
        .padding(.horizontal, Space.s8)
        .padding(.vertical, Space.s4)
        .background(tone.background, in: Capsule())
    }
}

struct IconTile: View {
    let systemName: String
    var tone: Tone = .accent
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(tone.foreground)
            .frame(width: size, height: size)
            .background(tone.background.gradient, in: RoundedRectangle(cornerRadius: size * 0.34, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                    .strokeBorder(tone.foreground.opacity(0.18), lineWidth: 1)
            }
            .accessibilityHidden(true)
    }
}

struct SectionHeader<Trailing: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder var trailing: () -> Trailing

    init(_ title: LocalizedStringKey, @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }) {
        self.title = title
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s8)
            trailing()
                .font(.mSubheadline)
                .foregroundStyle(.mAccent)
        }
        .padding(.horizontal, Space.s4)
        .containerValue(\.keepsWithNext, true)
    }
}

enum Banner {
    struct View<Actions: SwiftUI.View>: SwiftUI.View {
        var tone: Tone
        var icon: String
        let title: LocalizedStringKey
        var message: LocalizedStringKey?
        @ViewBuilder var actions: () -> Actions

        var body: some SwiftUI.View {
            HStack(alignment: .top, spacing: Space.s12) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(tone.foreground)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(title)
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    if let message {
                        Text(message)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    actions()
                }
                Spacer(minLength: 0)
            }
            .padding(Space.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tone.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.r20, style: .continuous)
                    .strokeBorder(tone.foreground.opacity(0.2), lineWidth: 1)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

struct BannerView: View {
    var tone: Tone = .neutral
    var icon: String = "info.circle.fill"
    let title: LocalizedStringKey
    var message: LocalizedStringKey?

    init(_ title: LocalizedStringKey, message: LocalizedStringKey? = nil, tone: Tone = .neutral, icon: String = "info.circle.fill") {
        self.title = title
        self.message = message
        self.tone = tone
        self.icon = icon
    }

    var body: some View {
        Banner.View(tone: tone, icon: icon, title: title, message: message) { EmptyView() }
    }
}

struct ListRow<Trailing: View>: View {
    var icon: String?
    var tone: Tone = .accent
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey?
    var value: LocalizedStringKey?
    var showsChevron: Bool = false
    @ViewBuilder var trailing: () -> Trailing

    init(
        _ title: LocalizedStringKey,
        subtitle: LocalizedStringKey? = nil,
        icon: String? = nil,
        tone: Tone = .accent,
        value: LocalizedStringKey? = nil,
        showsChevron: Bool = false,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.tone = tone
        self.value = value
        self.showsChevron = showsChevron
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: Space.s12) {
            if let icon {
                IconTile(systemName: icon, tone: tone, size: 34)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(title)
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            Spacer(minLength: Space.s8)
            if let value {
                Text(value)
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
                    .multilineTextAlignment(.trailing)
            }
            trailing()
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
}

struct RowGroup<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            _VariadicDivided { content() }
        }
        .miagoSurface()
    }
}

struct _VariadicDivided<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        Group(subviews: content()) { subviews in
            ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                subview
                if index < subviews.count - 1 {
                    Divider()
                        .overlay(Color.mBorder)
                        .padding(.leading, Space.s16)
                }
            }
        }
    }
}

struct CitationRow: View {
    let title: String
    let detail: String
    var url: URL?
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url { openURL(url) }
        } label: {
            HStack(alignment: .top, spacing: Space.s12) {
                Image(systemName: "book.closed.fill")
                    .font(.footnote)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.top, 3)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(title)
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                        .multilineTextAlignment(.leading)
                    Text(detail)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: Space.s8)
                if url != nil {
                    Image(systemName: "arrow.up.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.mTextTertiary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Space.s8)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(url == nil)
        .accessibilityHint(url == nil ? Text(verbatim: "") : Text("Opens the source in your browser"))
    }
}

struct SourceLine: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s4) {
            Image(systemName: "book.closed.fill")
                .font(.caption2)
                .accessibilityHidden(true)
            Text(text).font(.mCaption)
        }
        .foregroundStyle(.mTextSecondary)
    }
}

struct WhyLine: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s4) {
            Image(systemName: "info.circle")
                .font(.caption2)
                .accessibilityHidden(true)
            Text(text)
                .font(.mCaption)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.mTextSecondary)
    }
}

struct RingProgress: View {
    var fraction: Double
    var tone: Tone = .caution
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle().stroke(tone.background, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(fraction, 0), 1))
                .stroke(tone.foreground, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}

struct EmptyStateView<Actions: View>: View {
    var icon: String = "pawprint.fill"
    var tone: Tone = .accent
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    @ViewBuilder var actions: () -> Actions

    init(
        icon: String = "pawprint.fill",
        tone: Tone = .accent,
        title: LocalizedStringKey,
        message: LocalizedStringKey,
        @ViewBuilder actions: @escaping () -> Actions = { EmptyView() }
    ) {
        self.icon = icon
        self.tone = tone
        self.title = title
        self.message = message
        self.actions = actions
    }

    var body: some View {
        VStack(spacing: Space.s12) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(tone.foreground)
                .frame(width: 64, height: 64)
                .background(tone.background, in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .multilineTextAlignment(.center)
            actions()
                .padding(.top, Space.s8)
        }
        .padding(Space.s24)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity)
    }
}

struct SkeletonBlock: View {
    var height: CGFloat = 16
    var width: CGFloat?
    var radius: CGFloat = Radius.r8
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(.mSunken)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
            .opacity(pulse ? 0.55 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
            }
            .accessibilityHidden(true)
    }
}

struct MiagoField<Content: View>: View {
    let label: LocalizedStringKey
    var error: LocalizedStringKey?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text(label)
                .font(.mCaptionEmphasized)
                .foregroundStyle(.mTextSecondary)
            content()
                .font(.mBody)
                .padding(.horizontal, Space.s12)
                .frame(minHeight: 48)
                .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.r12, style: .continuous)
                        .strokeBorder(error == nil ? Color.mBorderStrong : Tone.urgent.foreground, lineWidth: error == nil ? 1 : 2)
                }
            if let error {
                Text(error)
                    .font(.mCaption)
                    .foregroundStyle(Tone.urgent.foreground)
            }
        }
    }
}
