import MiagoKit
import SwiftData
import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        GeometryReader { proxy in
            if usesTwoColumns(in: proxy.size), !hasHorizontalFold(proxy) {
                sideBySide(proxy)
            } else {
                stacked(proxy)
            }
        }
        .miagoScreenBackground()
    }

    private func usesTwoColumns(in size: CGSize) -> Bool {
        !dynamicTypeSize.isAccessibilitySize && OnboardingMetrics.fitsTwoColumns(containerWidth: size.width)
    }

    private func hasHorizontalFold(_ proxy: GeometryProxy) -> Bool {
        PageLayout.fold(in: proxy).map { $0.width > $0.height } ?? false
    }

    private func foldAlignedHeroHeight(_ proxy: GeometryProxy) -> CGFloat? {
        guard !dynamicTypeSize.isAccessibilitySize, let fold = PageLayout.fold(in: proxy), fold.width > fold.height else { return nil }
        return fold.midY + proxy.safeAreaInsets.top
    }

    private func stacked(_ proxy: GeometryProxy) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                hero(wordmarkInsets: EdgeInsets(top: proxy.safeAreaInsets.top, leading: 0, bottom: 0, trailing: 0))
                    .frame(minHeight: foldAlignedHeroHeight(proxy) ?? minimumHeroHeight(in: proxy.size), maxHeight: foldAlignedHeroHeight(proxy) ?? .infinity)
                content
                    .frame(maxWidth: LayoutMetrics.readableWidth, alignment: .leading)
                    .padding(.horizontal, LayoutMetrics.screenPadding)
                    .padding(.top, Space.s24)
                    .padding(.bottom, Space.s12)
                    .frame(maxWidth: .infinity)
            }
            .frame(minHeight: proxy.size.height + proxy.safeAreaInsets.top, alignment: .top)
        }
        .scrollBounceBehavior(.basedOnSize)
        .ignoresSafeArea(edges: .top)
    }

    private func sideBySide(_ proxy: GeometryProxy) -> some View {
        let fold = PageLayout.fold(in: proxy).flatMap { $0.height > $0.width ? $0 : nil }
        let heroWidth = fold?.midX ?? proxy.size.width / 2
        return HStack(spacing: 0) {
            hero(wordmarkInsets: proxy.safeAreaInsets)
                .frame(width: heroWidth + proxy.safeAreaInsets.leading)
                .frame(maxHeight: .infinity)
                .ignoresSafeArea(edges: [.top, .bottom, .leading])
            ScrollView {
                content
                    .padding(.leading, OnboardingMetrics.columnSpacing + (fold?.width ?? 0) / 2)
                    .padding(.trailing, OnboardingMetrics.columnSpacing)
                    .padding(.vertical, Space.s24)
                    .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity)
        }
    }

    private func minimumHeroHeight(in size: CGSize) -> CGFloat {
        if verticalSizeClass == .compact { return max(110, size.height * 0.28) }
        return dynamicTypeSize.isAccessibilitySize ? max(160, size.height * 0.22) : max(220, size.height * 0.3)
    }

    private func hero(wordmarkInsets: EdgeInsets) -> some View {
        Color.mSunken
            .overlay {
                Image("SampleCorgi")
                    .resizable()
                    .scaledToFill()
                    .accessibilityHidden(true)
            }
            .clipped()
            .overlay {
                LinearGradient(
                    colors: [.black.opacity(0), .black.opacity(0.45)],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .topTrailing) {
                LanguageButton(showsName: true)
                    .foregroundStyle(.white)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .padding(.trailing, LayoutMetrics.screenPadding + wordmarkInsets.trailing)
                    .padding(.top, Space.s12 + wordmarkInsets.top)
            }
            .overlay(alignment: .bottomLeading) {
                wordmark
                    .frame(maxWidth: LayoutMetrics.readableWidth, alignment: .leading)
                    .padding(.leading, LayoutMetrics.screenPadding + Space.s4 + wordmarkInsets.leading)
                    .padding(.trailing, LayoutMetrics.screenPadding)
                    .padding(.bottom, Space.s20 + wordmarkInsets.bottom)
                    .frame(maxWidth: .infinity)
            }
    }

    private var wordmark: some View {
        LogoLockup(markSize: 36, font: .mTitle3, markColor: .white, textColor: .white)
            .accessibilityAddTraits(.isHeader)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Space.s20) {
            StepHeader(
                title: Text("Care for every chapter of their life"),
                message: Text("Health, treatments and daily care for your cat or dog in one calm place, from the first day home to the last.")
            )
            VStack(spacing: Space.s8) {
                Button {
                    router.present(.addPet(preparing: false))
                } label: {
                    Text("Add my pet")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("onboarding.addPet")
                Button {
                    router.present(.addPet(preparing: true))
                } label: {
                    Text("I’m preparing for a pet")
                }
                .buttonStyle(.miagoSecondary)
                .accessibilityIdentifier("onboarding.preparing")
            }
            Text("Your pet’s records stay on your devices.")
                .font(.mFootnote)
                .foregroundStyle(.mTextTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}
