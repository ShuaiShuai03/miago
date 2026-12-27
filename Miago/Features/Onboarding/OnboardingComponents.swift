import SwiftUI
import UIKit

nonisolated enum OnboardingMetrics {
    static let twoColumnMaxWidth: CGFloat = 920
    static let columnSpacing: CGFloat = Space.s24

    static func fitsTwoColumns(containerWidth: CGFloat) -> Bool {
        containerWidth - LayoutMetrics.screenPadding * 2 >= LayoutMetrics.twoColumnMinWidth
    }
}

struct OnboardingStepLayout<Content: View, Aside: View, Actions: View>: View {
    private let spacing: CGFloat
    private let hasAside: Bool
    private let content: () -> Content
    private let aside: () -> Aside
    private let actions: () -> Actions
    @State private var containerWidth: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    init(
        spacing: CGFloat = Space.s16,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder aside: @escaping () -> Aside,
        @ViewBuilder actions: @escaping () -> Actions
    ) {
        self.spacing = spacing
        self.hasAside = true
        self.content = content
        self.aside = aside
        self.actions = actions
    }

    private var actionsScrollWithContent: Bool {
        dynamicTypeSize.isAccessibilitySize || verticalSizeClass == .compact
    }

    private var showsSecondColumn: Bool {
        hasAside || actionsScrollWithContent
    }

    private var usesTwoColumns: Bool {
        showsSecondColumn
            && !dynamicTypeSize.isAccessibilitySize
            && OnboardingMetrics.fitsTwoColumns(containerWidth: containerWidth)
    }

    private var usesPages: Bool {
        PagesEnvironment.isTwoPage(horizontalSizeClass)
    }

    var body: some View {
        Group {
            if usesPages {
                paged
            } else {
                flowing
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !actionsScrollWithContent {
                BottomActionBar(content: actions)
            }
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            containerWidth = width
        }
        .sheetGeometryProbe()
    }

    @ViewBuilder
    private var paged: some View {
        if showsSecondColumn {
            ScreenPages(spacing: spacing, leading: {
                content()
            }, trailing: {
                aside()
                if actionsScrollWithContent {
                    VStack(spacing: Space.s8) {
                        actions()
                    }
                }
            })
        } else {
            ScreenScroll(spacing: spacing) {
                content()
            }
        }
    }

    @ViewBuilder
    private var flowing: some View {
        let layout = usesTwoColumns
            ? AnyLayout(HStackLayout(alignment: .top, spacing: OnboardingMetrics.columnSpacing))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
        ScreenScroll(spacing: spacing, maxWidth: usesTwoColumns ? OnboardingMetrics.twoColumnMaxWidth : LayoutMetrics.readableWidth) {
            layout {
                VStack(alignment: .leading, spacing: spacing) {
                    content()
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                if showsSecondColumn {
                    VStack(alignment: .leading, spacing: spacing) {
                        aside()
                        if actionsScrollWithContent {
                            VStack(spacing: Space.s8) {
                                actions()
                            }
                            .padding(.top, hasAside ? Space.s8 : 0)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
        }
    }
}

extension OnboardingStepLayout where Aside == EmptyView {
    init(
        spacing: CGFloat = Space.s16,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder actions: @escaping () -> Actions
    ) {
        self.spacing = spacing
        self.hasAside = false
        self.content = content
        self.aside = { EmptyView() }
        self.actions = actions
    }
}

struct StepHeader: View {
    let title: Text
    var message: Text?
    var titleFont: Font = .mTitle1

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            title
                .font(titleFont)
                .foregroundStyle(.mTextPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let message {
                message
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct GuidanceRow: View {
    let icon: String
    var tone: Tone = .accent
    let title: Text
    let detail: Text

    var body: some View {
        HStack(alignment: .top, spacing: Space.s12) {
            IconTile(systemName: icon, tone: tone, size: 34)
            VStack(alignment: .leading, spacing: Space.s2) {
                title
                    .font(.mSubheadlineEmphasized)
                    .foregroundStyle(.mTextPrimary)
                detail
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

struct GuidanceCard<Content: View>: View {
    var label: Text?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            if let label {
                label
                    .font(.mFootnoteEmphasized)
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityAddTraits(.isHeader)
            }
            content()
        }
        .miagoCard()
    }
}

struct PhotoPlaceholder: View {
    let icon: String
    let caption: Text
    var isLoading: Bool = false
    var height: CGFloat = 196

    var body: some View {
        VStack(spacing: Space.s12) {
            if isLoading {
                ProgressView()
                    .controlSize(.large)
                Text("Opening your photo…")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            } else {
                Image(systemName: icon)
                    .font(.system(size: 34, weight: .regular))
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityHidden(true)
                caption
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(Space.s16)
        .frame(maxWidth: .infinity, minHeight: height)
        .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.r28, style: .continuous)
                .strokeBorder(.mBorderStrong, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }
        .accessibilityElement(children: .combine)
    }
}

struct PhotoThumbnail: View {
    let image: UIImage?
    var size: CGFloat = 82
    var symbol: String = "pawprint.fill"

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                PhotoView(data: nil, placeholderSymbol: symbol)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct ChoiceOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: LocalizedStringKey
    let identifier: String

    var id: String { identifier }
}

struct ChoiceSegments<Value: Hashable>: View {
    let label: LocalizedStringKey
    let options: [ChoiceOption<Value>]
    @Binding var selection: Value?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(_ label: LocalizedStringKey, options: [ChoiceOption<Value>], selection: Binding<Value?>) {
        self.label = label
        self.options = options
        _selection = selection
    }

    init(_ label: LocalizedStringKey, options: [ChoiceOption<Value>], selection: Binding<Value>) {
        self.label = label
        self.options = options
        _selection = Binding<Value?>(
            get: { selection.wrappedValue },
            set: { newValue in
                if let newValue { selection.wrappedValue = newValue }
            }
        )
    }

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(options) { option in
                let isSelected = selection == option.value
                Button {
                    selection = option.value
                } label: {
                    Text(option.title)
                        .font(isSelected ? .mSubheadlineEmphasized : .mSubheadline)
                        .foregroundStyle(isSelected ? Color.mTextPrimary : Color.mTextSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Space.s8)
                        .padding(.vertical, Space.s8)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: Radius.r12, style: .continuous)
                                    .fill(.mCard)
                                    .miagoCardShadow()
                            }
                        }
                        .padding(Space.s4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier(option.identifier)
            }
        }
        .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(label))
    }
}

struct LinkRow: View {
    let title: LocalizedStringKey
    var icon: String = "book.closed.fill"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                Image(systemName: icon)
                    .font(.footnote)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.mSubheadline)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.mAccent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct SaveFailedBanner: View {
    var body: some View {
        BannerView(
            "Couldn’t save",
            message: "Your entry is still here. Check storage space and try again.",
            tone: .urgent,
            icon: "exclamationmark.circle.fill"
        )
    }
}

enum AppSettingsLink {
    static var url: URL? { URL(string: UIApplication.openSettingsURLString) }
}
