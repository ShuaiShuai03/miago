import MiagoKit
import PetStudio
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
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var now: Date = .now
    @State private var textHeight: CGFloat = 0

    private var height: CGFloat {
        max(minHeight, textHeight + topInset + Space.s16 * 3)
    }

    private var figureHeight: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? max(height, textHeight + topInset + 260) : height
    }

    private var figureClearance: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? textHeight + Space.s16 : min(textHeight * 0.72, height * 0.3)
    }

    var body: some View {
        Group {
            if !pet.isGone, pet.status != .remembered, let look = StageLook(pet.figure) {
                figure(look)
            } else {
                HeroPhoto(data: pet.isGone ? nil : pet.photo, placeholderSymbol: pet.isGone ? "pawprint.fill" : pet.species.symbol, height: height) { measuredTexts }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var measuredTexts: some View {
        texts
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { textHeight = $0 }
    }

    private func figure(_ look: StageLook) -> some View {
        let phase = DayPhase.current(now)
        return ZStack(alignment: .bottomLeading) {
            StageBackdrop(phase: phase)
            PetFigureView(pet: pet, look: look, phase: phase, framing: .hero)
                .padding(.top, topInset + Space.s8)
                .padding(.bottom, figureClearance)
            LinearGradient(colors: [.black.opacity(0), .black.opacity(0.62)], startPoint: UnitPoint(x: 0.5, y: 0.55), endPoint: .bottom)
                .allowsHitTesting(false)
            measuredTexts
                .padding(Space.s16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .allowsHitTesting(false)
        }
        .frame(height: figureHeight)
        .overlay(alignment: .topTrailing) {
            Button {
                router.push(.petFigure)
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.mTextPrimary)
                    .frame(width: 44, height: 44)
                    .miagoGlass(nil, in: Circle(), fallback: .mCard, interactive: false)
                    .contentShape(Circle())
            }
            .buttonStyle(.miagoPressable)
            .accessibilityLabel(Text("Open \(pet.displayName) in 3D"))
            .accessibilityIdentifier("today.openFigure")
            .padding(.top, topInset + Space.s12)
            .padding(.trailing, Space.s16)
        }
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
