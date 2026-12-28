import Observation
import SwiftData
import SwiftUI
import UIKit

@Observable
final class DockZoom {
    static let shared = DockZoom()

    var source: String?
}

extension EnvironmentValues {
    @Entry var petSwitchingInDock: Bool = false
    @Entry var dockNamespace: Namespace.ID?
}

private struct DockToolbar: ViewModifier {
    let tab: AppTab
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.dockNamespace) private var namespace
    @Namespace private var fallbackNamespace

    func body(content: Content) -> some View {
        content
            .environment(\.petSwitchingInDock, true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    menu
                }
                .matchedTransitionSource(id: sourceID, in: namespace ?? fallbackNamespace)
            }
    }

    private var menu: some View {
        let pet = CurrentPet.resolve(pets, settings: settings)
        return Menu {
            if let pet {
                Button {
                    present(.petSwitcher)
                } label: {
                    Label("Switch pet", systemImage: pet.species.symbol)
                    Text(verbatim: pet.name)
                }
                .accessibilityIdentifier(tab == .today ? "today.petChip" : "\(tab.rawValue).petChip")
            }
            Button {
                present(.language)
            } label: {
                Label("Language", systemImage: "globe")
            }
            .accessibilityIdentifier("language.button")
            Button {
                router.push(.settings)
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .accessibilityIdentifier("\(tab.rawValue).settings")
        } label: {
            Label {
                Text("Pet and settings")
            } icon: {
                DockPetIcon(pet: pet)
            }
        }
        .accessibilityValue(Text(verbatim: pet?.name ?? ""))
        .accessibilityIdentifier("dock.menu")
    }

    private var sourceID: String {
        "menu.\(tab.rawValue)"
    }

    private func present(_ route: SheetRoute) {
        DockZoom.shared.source = sourceID
        router.present(route)
    }
}

private struct DockPetIcon: View {
    let pet: Pet?
    private static let side: CGFloat = 30

    var body: some View {
        if let image = thumbnail {
            Image(uiImage: image)
                .renderingMode(.original)
        } else {
            Image(systemName: pet?.species.symbol ?? "pawprint.fill")
        }
    }

    private var thumbnail: UIImage? {
        guard let photo = PhotoCodec.image(from: pet?.photo), photo.size.width > 0, photo.size.height > 0 else { return nil }
        let side = Self.side
        let scale = side / min(photo.size.width, photo.size.height)
        let size = CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
        let bounds = CGRect(x: 0, y: 0, width: side, height: side)
        return UIGraphicsImageRenderer(bounds: bounds).image { _ in
            UIBezierPath(ovalIn: bounds).addClip()
            photo.draw(in: CGRect(x: (side - size.width) / 2, y: (side - size.height) / 2, width: size.width, height: size.height))
        }
        .withRenderingMode(.alwaysOriginal)
    }
}

private struct DockZoomDestination: ViewModifier {
    let namespace: Namespace.ID?
    @State private var source: String?

    init(route: SheetRoute, namespace: Namespace.ID?) {
        self.namespace = namespace
        let opensFromDock = route == .petSwitcher || route == .language
        _source = State(initialValue: opensFromDock ? DockZoom.shared.source : nil)
    }

    func body(content: Content) -> some View {
        if let namespace, let source {
            content.navigationTransition(.zoom(sourceID: source, in: namespace))
        } else {
            content
        }
    }
}

extension View {
    func miagoDockToolbar(_ tab: AppTab) -> some View {
        modifier(DockToolbar(tab: tab))
    }

    func miagoDockZoom(_ route: SheetRoute, in namespace: Namespace.ID?) -> some View {
        modifier(DockZoomDestination(route: route, namespace: namespace))
    }
}
