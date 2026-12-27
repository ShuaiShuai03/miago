import MiagoKit
import SwiftData
import SwiftUI
import UIKit

struct CheckRow<Accessory: View>: View {
    let title: String
    var detail: String?
    var isOn: Bool
    var tone: Tone = .accent
    var identifier: String
    var onToggle: () -> Void
    @ViewBuilder var accessory: () -> Accessory

    init(
        title: String,
        detail: String? = nil,
        isOn: Bool,
        tone: Tone = .accent,
        identifier: String,
        onToggle: @escaping () -> Void,
        @ViewBuilder accessory: @escaping () -> Accessory = { EmptyView() }
    ) {
        self.title = title
        self.detail = detail
        self.isOn = isOn
        self.tone = tone
        self.identifier = identifier
        self.onToggle = onToggle
        self.accessory = accessory
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggle) {
                HStack(alignment: .top, spacing: Space.s12) {
                    CheckCircle(isOn: isOn, tone: tone)
                    CheckRowText(title: title, detail: detail, isOn: isOn)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityValue(isOn ? Text("Done") : Text("Not done"))
            .accessibilityAddTraits(isOn ? .isSelected : [])
            .accessibilityIdentifier(identifier)
            accessory()
                .padding(.leading, 28 + Space.s12)
        }
        .padding(.vertical, Space.s8)
        .padding(.horizontal, Space.s16)
    }
}

struct CheckRowText: View {
    let title: String
    var detail: String?
    var isOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(title)
                .font(.mBody)
                .foregroundStyle(isOn ? Color.mTextSecondary : Color.mTextPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let detail {
                Text(detail)
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.top, 3)
    }
}

struct ProgressRingCard: View {
    let progress: ChecklistProgress
    let title: String
    let message: String
    var tone: Tone = .accent
    @ScaledMetric(relativeTo: .title3) private var ringSize: CGFloat = 56

    var body: some View {
        HStack(spacing: Space.s16) {
            ZStack {
                RingProgress(fraction: progress.fraction, tone: tone, lineWidth: 8)
                Text(verbatim: Fmt.number(Double(progress.done), maxFraction: 0))
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
            }
            .frame(width: ringSize, height: ringSize)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(title)
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                Text(message)
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
            Spacer(minLength: 0)
        }
        .miagoCard()
        .accessibilityElement(children: .combine)
    }
}

struct MemorialButtonStyle: ButtonStyle {
    var fullWidth = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mHeadline)
            .multilineTextAlignment(.center)
            .foregroundStyle(.mOnAccent)
            .padding(.horizontal, Space.s20)
            .padding(.vertical, Space.s12)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 50)
            .background(Tone.memorial.foreground, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
            .contentShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
    }
}

extension ButtonStyle where Self == MemorialButtonStyle {
    static var journeyMemorial: MemorialButtonStyle { MemorialButtonStyle() }
}

struct HeroCard: View {
    let photo: Data?
    var placeholderSymbol: String = "pawprint.fill"
    let title: String
    var subtitle: String?
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @ScaledMetric(relativeTo: .title2) private var baseHeight: CGFloat = 190

    var body: some View {
        HeroPhoto(data: photo, placeholderSymbol: placeholderSymbol, height: verticalSizeClass == .compact ? 150 : baseHeight) {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(title)
                    .font(.mTitle2)
                if let subtitle {
                    Text(subtitle)
                        .font(.mSubheadline)
                }
            }
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.leading)
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .miagoCardShadow()
        .accessibilityElement(children: .combine)
    }
}

struct MemoryStrip: View {
    let memories: [Memory]
    var onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: Space.s8) {
                ForEach(Array(memories.prefix(3))) { memory in
                    VStack(alignment: .leading, spacing: Space.s4) {
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                            .overlay { PhotoView(data: memory.photo) }
                            .clipShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                        if !memory.caption.isEmpty {
                            Text(verbatim: memory.caption)
                                .font(.mCaption)
                                .foregroundStyle(.mTextSecondary)
                                .multilineTextAlignment(.leading)
                                .padding(.horizontal, Space.s2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                ForEach(0..<max(0, 3 - memories.prefix(3).count), id: \.self) { _ in
                    Color.clear.frame(maxWidth: .infinity)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Opens all memories"))
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct SharedFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct ExternalLinkRow: View {
    let title: String
    let publisher: String
    let purpose: String
    let url: URL
    var tone: Tone = .memorial
    var identifier: String
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            openURL(url)
        } label: {
            HStack(alignment: .top, spacing: Space.s12) {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(title)
                        .font(.mBodyEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    Text(publisher)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                    Text(purpose)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                    Text(verbatim: url.host() ?? url.absoluteString)
                        .font(.mCaption)
                        .foregroundStyle(tone.foreground)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, Space.s12)
            .padding(.horizontal, Space.s16)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Opens the publisher’s page in your browser"))
        .accessibilityIdentifier(identifier)
    }
}

struct JourneyPetGate<Content: View>: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @ViewBuilder var content: (Pet) -> Content

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings), !pet.isDeleted {
            content(pet)
        } else {
            ScreenScroll {
                EmptyStateView(title: "No pet yet", message: "Add your cat or dog to start their journey here.") {
                    Button("Add my pet") {
                        router.present(.addPet(preparing: false))
                    }
                    .buttonStyle(.miago(.primary, fullWidth: false))
                    .accessibilityIdentifier("journey.addPet")
                }
            }
        }
    }
}

struct ProseCard: View {
    let title: String
    let paragraphs: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text(title)
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(paragraphs, id: \.self) { paragraph in
                Text(paragraph)
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
        }
        .miagoCard()
    }
}

struct ChipStack<Content: View>: View {
    @ViewBuilder var content: () -> Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.s8) {
                content()
            }
        } else {
            FlowLayout(spacing: Space.s8) {
                content()
            }
        }
    }
}
