#if DEBUG
import SwiftUI

struct DebugGeometryProbe: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical
    @Environment(\.dynamicTypeSize) private var typeSize

    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-MiagoGeometryProbe")
    }

    func body(content: Content) -> some View {
        if Self.isEnabled {
            content.overlay(alignment: .topLeading) {
                GeometryReader { proxy in
                    let insets = proxy.safeAreaInsets
                    let size = proxy.size
                    let fold = Self.foldDescription(proxy)
                    let text = "fold \(fold) size \(Int(size.width))x\(Int(size.height)) safe t\(Int(insets.top)) l\(Int(insets.leading)) b\(Int(insets.bottom)) r\(Int(insets.trailing)) h:\(label(horizontal)) v:\(label(vertical)) type:\(String(describing: typeSize))"
                    Text(verbatim: text)
                        .font(.caption2.monospaced())
                        .padding(4)
                        .background(.yellow.opacity(0.85))
                        .foregroundStyle(.black)
                        .accessibilityIdentifier("debug.geometry")
                }
                .allowsHitTesting(false)
            }
        } else {
            content
        }
    }

    private static func foldDescription(_ proxy: GeometryProxy) -> String {
        if #available(iOS 27.1, *) {
            let regions = proxy.reservedRegions(kind: .division, options: [.includeInactive])
            guard let region = regions.first else { return "none" }
            let frame = region.frame
            return "x\(Int(frame.minX)) y\(Int(frame.minY)) w\(Int(frame.width)) h\(Int(frame.height)) \(region.isActive ? "active" : "inactive")"
        }
        return "n/a"
    }

    private func label(_ value: UserInterfaceSizeClass?) -> String {
        switch value {
        case .compact: "compact"
        case .regular: "regular"
        default: "nil"
        }
    }
}

extension View {
    func debugGeometryProbe() -> some View {
        modifier(DebugGeometryProbe())
    }
}
#endif
