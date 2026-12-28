import MiagoKit
import SwiftUI

struct TodayHeroContent {
    var greeting: String
    var summary: String
    var stage: String?
}

struct TodayHero: View {
    let pet: Pet
    let content: TodayHeroContent
    var topInset: CGFloat = 0
    var minHeight: CGFloat = 340
    var cornerRadius: CGFloat = 0
    @State private var textHeight: CGFloat = 0

    private var height: CGFloat {
        max(minHeight, textHeight + topInset + Space.s16 * 3)
    }

    var body: some View {
        HeroPhoto(data: pet.photo, placeholderSymbol: pet.species.symbol, height: height) {
            texts
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { textHeight = $0 }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            if let stage = content.stage {
                Text(verbatim: stage)
                    .font(.mCaptionEmphasized)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Space.s12)
                    .padding(.vertical, Space.s4)
                    .miagoGlass(.black.opacity(0.25), in: Capsule(), fallback: .black.opacity(0.75), interactive: false)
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

    var body: some View {
        HStack(spacing: Space.s12) {
            PetAvatar(pet: pet, size: 48)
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
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
