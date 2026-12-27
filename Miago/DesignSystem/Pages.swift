import SwiftUI

nonisolated enum PageLayout {
    static let minimumGutter: CGFloat = 40
    static let flatGutter: CGFloat = 32

    static var isTwoPageEnabled: Bool {
        if ProcessInfo.processInfo.arguments.contains("-MiagoSinglePage") { return false }
        if ProcessInfo.processInfo.arguments.contains("-MiagoTwoPage") { return true }
        return twoPageDefault
    }

    static let twoPageDefault = true

    struct Columns: Equatable, Sendable {
        var leading: CGFloat
        var gutter: CGFloat
        var trailing: CGFloat
    }

    static func fold(in proxy: GeometryProxy) -> CGRect? {
        if #available(iOS 27.1, *) {
            return proxy.reservedRegions(kind: .division, options: [.includeInactive]).first?.frame
        }
        return nil
    }

    static func columns(width: CGFloat, margin: CGFloat, fold: CGRect?) -> Columns {
        let usable = max(0, width - margin * 2)
        if let fold, fold.height > fold.width, fold.minX > margin + 160, fold.maxX < width - margin - 160 {
            let gutter = max(minimumGutter, fold.width)
            let centre = fold.midX
            let leading = max(0, centre - gutter / 2 - margin)
            let trailing = max(0, width - margin - (centre + gutter / 2))
            return Columns(leading: leading, gutter: gutter, trailing: trailing)
        }
        let column = max(0, (usable - flatGutter) / 2)
        return Columns(leading: column, gutter: flatGutter, trailing: column)
    }
}

struct FoldReader<Content: View>: View {
    @ViewBuilder var content: (_ size: CGSize, _ fold: CGRect?) -> Content

    var body: some View {
        GeometryReader { proxy in
            content(proxy.size, PageLayout.fold(in: proxy))
        }
    }
}

enum PageStyle: Sendable {
    case scrollTogether
    case fixedLeading
}

struct ScreenPages<Header: View, Leading: View, Trailing: View>: View {
    var style: PageStyle = .scrollTogether
    var spacing: CGFloat = LayoutMetrics.sectionSpacing
    @ViewBuilder var header: () -> Header
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    init(
        style: PageStyle = .scrollTogether,
        spacing: CGFloat = LayoutMetrics.sectionSpacing,
        @ViewBuilder header: @escaping () -> Header = { EmptyView() },
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.style = style
        self.spacing = spacing
        self.header = header
        self.leading = leading
        self.trailing = trailing
    }

    private var usesTwoPages: Bool {
        PageLayout.isTwoPageEnabled && horizontalSizeClass == .regular
    }

    var body: some View {
        if usesTwoPages {
            FoldReader { size, fold in
                twoPages(size: size, fold: fold)
            }
            .miagoScreenBackground()
        } else {
            ScreenScroll(spacing: spacing) {
                header()
                leading()
                trailing()
            }
        }
    }

    @ViewBuilder
    private func twoPages(size: CGSize, fold: CGRect?) -> some View {
        let margin = LayoutMetrics.screenPadding
        let columns = PageLayout.columns(width: size.width, margin: margin, fold: fold)
        switch style {
        case .scrollTogether:
            ScrollView {
                HStack(alignment: .top, spacing: columns.gutter) {
                    VStack(alignment: .leading, spacing: spacing) {
                        header()
                        leading()
                    }
                    .frame(width: columns.leading, alignment: .topLeading)
                    .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: spacing) { trailing() }
                        .frame(width: columns.trailing, alignment: .topLeading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, margin)
                .padding(.vertical, Space.s16)
            }
            .scrollDismissesKeyboard(.interactively)
        case .fixedLeading:
            HStack(alignment: .top, spacing: columns.gutter) {
                VStack(alignment: .leading, spacing: spacing) {
                    header()
                    leading()
                }
                .frame(width: columns.leading, alignment: .topLeading)
                .frame(maxHeight: .infinity, alignment: .top)
                ScrollView {
                    VStack(alignment: .leading, spacing: spacing) { trailing() }
                        .padding(.vertical, Space.s16)
                }
                .frame(width: columns.trailing)
                .scrollDismissesKeyboard(.interactively)
            }
            .padding(.horizontal, margin)
        }
    }
}

struct PagesEnvironment {
    static func isTwoPage(_ sizeClass: UserInterfaceSizeClass?) -> Bool {
        PageLayout.isTwoPageEnabled && sizeClass == .regular
    }
}
