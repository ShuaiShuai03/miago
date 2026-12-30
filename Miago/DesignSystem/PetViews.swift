import MiagoKit
import SwiftData
import SwiftUI
import UIKit

enum PhotoCodec {
    static func prepared(_ image: UIImage, maxDimension: CGFloat = 1600, quality: CGFloat = 0.82) -> Data? {
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, maxDimension / longest)
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let rendered = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return rendered.jpegData(compressionQuality: quality)
    }

    static func image(from data: Data?) -> UIImage? {
        guard let data else { return nil }
        return UIImage(data: data)
    }
}

struct PhotoView: View {
    let data: Data?
    var placeholderSymbol: String = "pawprint.fill"

    var body: some View {
        if let image = PhotoCodec.image(from: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                ZStack {
                    Color.mAccentSubtle
                    Image(systemName: placeholderSymbol)
                        .resizable()
                        .scaledToFit()
                        .frame(width: min(72, side * 0.5), height: min(72, side * 0.5))
                        .foregroundStyle(.mAccent)
                }
            }
        }
    }
}

struct PetAvatar: View {
    let pet: Pet?
    var size: CGFloat = 40
    var ring: Bool = false

    var body: some View {
        PhotoView(data: pet?.photo, placeholderSymbol: pet?.species.symbol ?? "pawprint.fill")
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                if ring {
                    Circle().strokeBorder(.mCard, lineWidth: max(2, size * 0.04))
                }
            }
            .accessibilityHidden(true)
    }
}

struct PetContextRow: View {
    let pet: Pet
    let detail: String
    var action: (() -> Void)?
    @Environment(\.petSwitchingInDock) private var switchingInDock

    private var isSwitcher: Bool {
        action != nil && !switchingInDock
    }

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: Space.s12) {
                PetAvatar(pet: pet, size: 40)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: pet.name)
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    Text(verbatim: detail)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                Spacer(minLength: Space.s8)
                if isSwitcher {
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.mTextTertiary)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isSwitcher)
        .accessibilityRemoveTraits(isSwitcher ? [] : .isButton)
        .accessibilityHint(isSwitcher ? Text("Switch pet") : Text(verbatim: ""))
    }
}

struct HeroPhoto<Overlay: View>: View {
    let data: Data?
    var placeholderSymbol: String = "pawprint.fill"
    var height: CGFloat = 340
    @ViewBuilder var overlay: () -> Overlay

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .overlay {
                    PhotoView(data: data, placeholderSymbol: placeholderSymbol)
                }
                .clipped()
            LinearGradient(
                colors: [.black.opacity(0), .black.opacity(0.62)],
                startPoint: .center,
                endPoint: .bottom
            )
            overlay()
                .padding(Space.s16)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: height)
    }
}

extension Pet {
    var profile: PetProfile {
        PetProfile(
            species: species,
            sex: sex,
            isNeutered: isNeutered,
            birthDate: birthDate,
            weightKg: latestWeight?.kilograms,
            region: region,
            lifestyle: lifestyle,
            sizeClass: knownBreed?.sizeClass,
            expectedLifespanYears: knownBreed?.medianLifespanYears,
            breedIsVerified: knownBreed != nil
        )
    }

    func ageText(now: Date = .now) -> String? {
        guard let birthDate else { return nil }
        return Fmt.age(from: birthDate, to: passedDate ?? now)
    }
}

struct CurrentPet {
    static func resolve(_ pets: [Pet], settings: AppSettings) -> Pet? {
        let living = pets.filter { $0.status != .remembered }
        if let id = settings.selectedPetID, let match = pets.first(where: { $0.id == id }) {
            return match
        }
        return living.first ?? pets.first
    }
}
