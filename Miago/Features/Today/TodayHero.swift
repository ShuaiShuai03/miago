import MiagoKit
import SwiftUI

struct TodayHeroContent {
    var greeting: String
    var summary: String
    var stage: String?
}

struct TodayPetChip: View {
    let pet: Pet
    var showsAvatar = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s8) {
                if showsAvatar {
                    PetAvatar(pet: pet, size: 28)
                }
                Text(verbatim: pet.name.isEmpty ? String(localized: "Your pet") : pet.name)
                    .font(.mSubheadlineEmphasized)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .padding(.leading, showsAvatar ? Space.s4 : Space.s12)
            .padding(.trailing, Space.s12)
            .frame(minHeight: 36)
            .contentShape(Capsule().inset(by: -4))
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Switch pet"))
        .accessibilityIdentifier("today.petChip")
    }
}

struct TodaySettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "gearshape.fill")
                .font(.body.weight(.semibold))
                .frame(width: 36, height: 36)
                .contentShape(Circle().inset(by: -4))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Settings"))
        .accessibilityIdentifier("today.settings")
    }
}

struct TodayHero: View {
    let pet: Pet
    let content: TodayHeroContent
    var topInset: CGFloat = 0
    var minHeight: CGFloat = 340
    var cornerRadius: CGFloat = 0
    let onSwitchPet: () -> Void
    let onSettings: () -> Void
    @State private var controlsHeight: CGFloat = 0
    @State private var textHeight: CGFloat = 0

    private var height: CGFloat {
        max(minHeight, controlsHeight + textHeight + topInset + Space.s16 * 3)
    }

    var body: some View {
        HeroPhoto(data: pet.photo, placeholderSymbol: pet.species.symbol, height: height) {
            VStack(alignment: .leading, spacing: 0) {
                controls
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { controlsHeight = $0 }
                Spacer(minLength: Space.s16)
                texts
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { textHeight = $0 }
            }
            .padding(.top, topInset)
            .frame(maxHeight: .infinity)
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var controls: some View {
        HStack(spacing: Space.s8) {
            TodayPetChip(pet: pet, showsAvatar: pet.photo != nil, action: onSwitchPet)
                .foregroundStyle(.white)
                .glassEffect(.regular.interactive(), in: .capsule)
            Spacer(minLength: Space.s8)
            LanguageButton()
                .foregroundStyle(.white)
                .glassEffect(.regular.interactive(), in: .circle)
            TodaySettingsButton(action: onSettings)
                .foregroundStyle(.white)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            if let stage = content.stage {
                Text(verbatim: stage)
                    .font(.mCaptionEmphasized)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Space.s8)
                    .padding(.vertical, Space.s4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .environment(\.colorScheme, .dark)
                    .accessibilityIdentifier("today.stage")
            }
            Text(verbatim: content.greeting)
                .font(.mTitle1)
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("today.greeting")
            Text(verbatim: content.summary)
                .font(.mCallout)
                .foregroundStyle(.white.opacity(0.92))
                .accessibilityIdentifier("today.summary")
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .shadow(color: .black.opacity(0.35), radius: 6, x: 0, y: 1)
    }
}

struct TodayCompactHeader: View {
    let pet: Pet
    let content: TodayHeroContent
    let onSwitchPet: () -> Void
    let onSettings: () -> Void
    @ScaledMetric(relativeTo: .title2) private var textIdealWidth: CGFloat = 240

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s12) {
                PetAvatar(pet: pet, size: 48)
                texts.frame(idealWidth: textIdealWidth, maxWidth: .infinity, alignment: .leading)
                chip
                gear
            }
            VStack(alignment: .leading, spacing: Space.s12) {
                HStack(spacing: Space.s12) {
                    PetAvatar(pet: pet, size: 48)
                    chip
                    Spacer(minLength: Space.s8)
                    gear
                }
                texts
            }
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: content.greeting)
                .font(.mTitle2)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("today.greeting")
            Text(verbatim: content.summary)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .accessibilityIdentifier("today.summary")
        }
        .multilineTextAlignment(.leading)
    }

    private var chip: some View {
        TodayPetChip(pet: pet, showsAvatar: false, action: onSwitchPet)
            .foregroundStyle(.mTextPrimary)
            .frame(minHeight: 44)
            .background(.mCard, in: Capsule())
            .miagoCardShadow()
    }

    private var gear: some View {
        HStack(spacing: Space.s8) {
            LanguageButton()
                .foregroundStyle(.mTextPrimary)
                .frame(width: 44, height: 44)
                .background(.mCard, in: Circle())
                .miagoCardShadow()
            TodaySettingsButton(action: onSettings)
                .foregroundStyle(.mTextPrimary)
                .frame(width: 44, height: 44)
                .background(.mCard, in: Circle())
                .miagoCardShadow()
        }
    }
}
