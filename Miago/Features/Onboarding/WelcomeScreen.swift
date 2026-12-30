import MiagoKit
import SwiftData
import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppSettings.self) private var settings
    @Environment(ModelService.self) private var model
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                if usesTwoColumns(in: proxy.size), !hasHorizontalFold(proxy) {
                    sideBySide(proxy)
                } else {
                    stacked(proxy)
                }
            }
            .miagoScreenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        router.present(.language)
                    } label: {
                        Label {
                            Text(verbatim: settings.language == .system ? AppLanguage.systemLanguageName : settings.language.nativeName)
                        } icon: {
                            Image(systemName: "globe")
                        }
                    }
                    .accessibilityLabel(Text("Language"))
                    .accessibilityIdentifier("language.button")
                }
            }
        }
    }

    private var pinsActions: Bool {
        horizontalSizeClass == .compact && verticalSizeClass != .compact && !dynamicTypeSize.isAccessibilitySize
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
                hero(wordmarkInsets: EdgeInsets(top: proxy.safeAreaInsets.top, leading: 0, bottom: 0, trailing: 0), imageLift: imageLift(in: proxy.size))
                    .frame(minHeight: foldAlignedHeroHeight(proxy) ?? minimumHeroHeight(in: proxy.size), maxHeight: foldAlignedHeroHeight(proxy) ?? (pinsActions ? pinnedHeroHeight(in: proxy.size) : .infinity))
                content(includesActions: !pinsActions)
                    .frame(maxWidth: LayoutMetrics.readableWidth, alignment: .leading)
                    .padding(.horizontal, LayoutMetrics.screenPadding)
                    .padding(.top, Space.s16)
                    .padding(.bottom, Space.s12)
                    .frame(maxWidth: .infinity)
                    .background { WelcomeAmbience() }
            }
            .frame(minHeight: proxy.size.height + proxy.safeAreaInsets.top, alignment: .top)
        }
        .scrollBounceBehavior(.basedOnSize)
        .ignoresSafeArea(edges: .top)
        .safeAreaBar(edge: .bottom, spacing: 0) {
            if pinsActions {
                BottomActionBar(content: { actions })
            }
        }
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
                content(includesActions: true)
                    .padding(.leading, OnboardingMetrics.columnSpacing + (fold?.width ?? 0) / 2)
                    .padding(.trailing, OnboardingMetrics.columnSpacing)
                    .padding(.vertical, Space.s24)
                    .frame(minHeight: proxy.size.height)
                    .background { WelcomeAmbience() }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity)
        }
    }

    private func minimumHeroHeight(in size: CGSize) -> CGFloat {
        if verticalSizeClass == .compact { return max(110, size.height * 0.28) }
        if pinsActions, isShort(size) { return max(120, size.height * 0.2) }
        return dynamicTypeSize.isAccessibilitySize ? max(160, size.height * 0.22) : max(180, size.height * 0.24)
    }

    private func pinnedHeroHeight(in size: CGSize) -> CGFloat {
        isShort(size) ? minimumHeroHeight(in: size) : max(minimumHeroHeight(in: size), size.height * 0.32)
    }

    private func imageLift(in size: CGSize) -> CGFloat {
        guard pinsActions else { return 0 }
        return isShort(size) ? 0.2 : 0.06
    }

    private func isShort(_ size: CGSize) -> Bool {
        size.height < 700
    }

    private func hero(wordmarkInsets: EdgeInsets, imageLift: CGFloat = 0) -> some View {
        Color.mSunken
            .overlay(alignment: .top) {
                Image("SampleCorgi")
                    .resizable()
                    .scaledToFill()
                    .alignmentGuide(.top) { dimensions in dimensions.height * imageLift }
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

    private func content(includesActions: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            StepHeader(title: Text("Care for every chapter of their life"), titleFont: .mTitle2)
            WelcomeAIPanel()
            if includesActions {
                VStack(spacing: Space.s8) {
                    actions
                }
            }
            Text("Your pet’s records stay on your devices. A provider you add gets only what you agree to send.")
                .font(.mFootnote)
                .foregroundStyle(.mTextTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var actions: some View {
        Button {
            start(preparing: false)
        } label: {
            Text("Add my pet")
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("onboarding.addPet")
        Button {
            start(preparing: true)
        } label: {
            Text("I’m preparing for a pet")
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("onboarding.preparing")
    }

    private func start(preparing: Bool) {
        model.settings.setupPromptShown = true
        router.present(.addPet(preparing: preparing))
    }
}
