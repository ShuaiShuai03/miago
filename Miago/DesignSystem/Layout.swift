import SwiftUI

nonisolated enum LayoutMetrics {
    static let readableWidth: CGFloat = 640
    static let twoColumnMinWidth: CGFloat = 600
    static let screenPadding: CGFloat = Space.s16
    static let sectionSpacing: CGFloat = Space.s24
    static let cardSpacing: CGFloat = Space.s12
}

enum ScreenScrollPages: Sendable {
    case automatic
    case single
}

extension ContainerValues {
    @Entry var keepsWithNext: Bool = false
}

struct ScreenScroll<Content: View>: View {
    var spacing: CGFloat = LayoutMetrics.sectionSpacing
    var maxWidth: CGFloat = LayoutMetrics.readableWidth
    var pages: ScreenScrollPages = .automatic
    @ViewBuilder var content: () -> Content
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        if pages == .automatic, PagesEnvironment.isTwoPage(horizontalSizeClass) {
            FoldReader { size, fold in
                let columns = PageLayout.columns(width: size.width, margin: LayoutMetrics.screenPadding, fold: fold)
                ScrollView {
                    Group(subviews: content()) { subviews in
                        let split = Self.splitIndex(subviews.map { $0.containerValues.keepsWithNext })
                        HStack(alignment: .top, spacing: columns.gutter) {
                            VStack(alignment: .leading, spacing: spacing) {
                                ForEach(subviews[..<split]) { $0 }
                            }
                            .frame(width: columns.leading, alignment: .topLeading)
                            .fixedSize(horizontal: false, vertical: true)
                            VStack(alignment: .leading, spacing: spacing) {
                                ForEach(subviews[split...]) { $0 }
                            }
                            .frame(width: columns.trailing, alignment: .topLeading)
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, LayoutMetrics.screenPadding)
                    .padding(.vertical, Space.s16)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .miagoScreenBackground()
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: spacing) {
                    content()
                }
                .frame(maxWidth: maxWidth, alignment: .leading)
                .padding(.horizontal, LayoutMetrics.screenPadding)
                .padding(.vertical, Space.s16)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .miagoScreenBackground()
        }
    }

    nonisolated static func splitIndex(_ keepsWithNext: [Bool]) -> Int {
        let count = keepsWithNext.count
        guard count > 1 else { return count }
        var index = (count + 1) / 2
        while index < count, index > 0, keepsWithNext[index - 1] {
            index += 1
        }
        if index >= count {
            index = (count + 1) / 2
            while index > 1, keepsWithNext[index - 1] {
                index -= 1
            }
        }
        return index
    }
}

struct ScreenSection<Content: View, Trailing: View>: View {
    let title: LocalizedStringKey?
    @ViewBuilder var trailing: () -> Trailing
    @ViewBuilder var content: () -> Content

    init(
        _ title: LocalizedStringKey? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() },
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.trailing = trailing
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LayoutMetrics.cardSpacing) {
            if let title {
                SectionHeader(title, trailing: trailing)
            }
            content()
        }
    }
}

struct GroupLabel: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.mFootnoteEmphasized)
            .foregroundStyle(.mTextSecondary)
            .padding(.horizontal, Space.s4)
            .accessibilityAddTraits(.isHeader)
            .containerValue(\.keepsWithNext, true)
    }
}

private struct BottomActionsModifier<Actions: View>: ViewModifier {
    @ViewBuilder var actions: () -> Actions
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.safeAreaBar(edge: .bottom, spacing: 0) {
            BottomActionBar(content: actions)
                .environment(\.colorScheme, colorScheme)
        }
    }
}

struct BottomActionBar<Content: View>: View {
    @ViewBuilder var content: () -> Content
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var columns: PageLayout.Columns?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var stack: AnyLayout {
        verticalSizeClass == .compact && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(spacing: Space.s8))
            : AnyLayout(VStackLayout(spacing: Space.s8))
    }

    @ViewBuilder
    private var backing: some View {
        if reduceTransparency {
            Color.mCanvas
        } else {
            VStack(spacing: 0) {
                LinearGradient(colors: [Color.mCanvas.opacity(0), Color.mCanvas.opacity(0.94)], startPoint: .top, endPoint: .bottom)
                    .frame(height: Space.s20)
                Color.mCanvas.opacity(0.94)
            }
            .allowsHitTesting(false)
        }
    }

    var body: some View {
        GlassEffectContainer(spacing: Space.s4) {
            if PagesEnvironment.isTwoPage(horizontalSizeClass), let columns {
                VStack(spacing: Space.s8) {
                    content()
                }
                .frame(maxWidth: columns.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal, LayoutMetrics.screenPadding)
            } else {
                stack {
                    content()
                }
                .frame(maxWidth: LayoutMetrics.readableWidth)
                .padding(.horizontal, LayoutMetrics.screenPadding)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, Space.s12)
        .padding(.bottom, Space.s8)
        .background(alignment: .trailing) {
            if PagesEnvironment.isTwoPage(horizontalSizeClass), let columns {
                backing
                    .frame(width: columns.trailing + LayoutMetrics.screenPadding + columns.gutter / 2)
                    .ignoresSafeArea(edges: .bottom)
            } else {
                backing
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .onGeometryChange(for: PageLayout.Columns.self) { proxy in
            PageLayout.columns(width: proxy.size.width, margin: LayoutMetrics.screenPadding, fold: PageLayout.fold(in: proxy))
        } action: { value in
            columns = value
        }
    }
}

extension View {
    func bottomActions<Actions: View>(@ViewBuilder _ actions: @escaping () -> Actions) -> some View {
        modifier(BottomActionsModifier(actions: actions))
    }

    func miagoSheet(detents: Set<PresentationDetent> = [.large]) -> some View {
        self
            .presentationDetents(Set(detents.map { $0 == .medium ? .custom(RoomyMediumDetent.self) : $0 }))
            .presentationDragIndicator(.visible)
            .presentationBackground { MiagoBackdrop() }
            .presentationCornerRadius(Radius.r28)
    }
}

struct SheetScaffold<Content: View>: View {
    let title: LocalizedStringKey
    var confirmTitle: LocalizedStringKey?
    var confirmDisabled: Bool = false
    var onConfirm: (() -> Void)?
    @ViewBuilder var content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScreenScroll(spacing: Space.s16, pages: .single) {
                content()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Text("Close"))
                }
                if let confirmTitle, let onConfirm {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(action: onConfirm) {
                            SheetConfirmLabel(title: confirmTitle)
                        }
                        .fontWeight(.semibold)
                        .disabled(confirmDisabled)
                    }
                }
            }
        }
    }
}

nonisolated struct RoomyMediumDetent: CustomPresentationDetent {
    static let shortScreenLimit: CGFloat = 700

    static func height(in context: Context) -> CGFloat? {
        fraction(forMaximum: context.maxDetentValue) * context.maxDetentValue
    }

    static func fraction(forMaximum maximum: CGFloat) -> CGFloat {
        maximum < shortScreenLimit ? 0.8 : 0.5
    }
}

struct SheetConfirmLabel: View {
    let title: LocalizedStringKey

    var body: some View {
        if #available(iOS 27.1, *) {
            StripAwareConfirmLabel(title: title)
        } else {
            Text(title)
        }
    }
}

@available(iOS 27.1, *)
private struct StripAwareConfirmLabel: View {
    let title: LocalizedStringKey
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge

    var body: some View {
        if toolbarVerticalEdge == nil {
            Text(title)
        } else {
            Label(title, systemImage: "checkmark")
        }
    }
}

nonisolated struct FlowLayout: Layout {
    var spacing: CGFloat = Space.s8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = fittedSize(subviews[index], width: bounds.width)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: ProposedViewSize(width: size.width, height: size.height))
                x += size.width + spacing
            }
        }
    }

    private func fittedSize(_ subview: LayoutSubview, width: CGFloat) -> CGSize {
        let natural = subview.sizeThatFits(.unspecified)
        guard natural.width > width, width.isFinite else { return natural }
        let wrapped = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
        return CGSize(width: min(wrapped.width, width), height: wrapped.height)
    }

    private struct Row {
        var indices: [Int] = []
        var y: CGFloat = 0
        var height: CGFloat = 0
        var width: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = fittedSize(subviews[index], width: width)
            let itemWidth = size.width
            let needed = current.indices.isEmpty ? itemWidth : current.width + spacing + itemWidth
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = Row(y: current.y + current.height + spacing)
                current.indices = [index]
                current.width = itemWidth
                current.height = size.height
            } else {
                current.indices.append(index)
                current.width = needed
                current.height = max(current.height, size.height)
            }
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}
