import MiagoKit
import SwiftData
import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        GeometryReader { proxy in
            if usesTwoColumns(in: proxy.size) {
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

    private func stacked(_ proxy: GeometryProxy) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                hero(wordmarkInsets: EdgeInsets())
                    .frame(minHeight: minimumHeroHeight(in: proxy.size), maxHeight: .infinity)
                content
                    .frame(maxWidth: LayoutMetrics.readableWidth, alignment: .leading)
                    .padding(.horizontal, LayoutMetrics.screenPadding)
                    .padding(.top, Space.s24)
                    .padding(.bottom, Space.s12)
                    .frame(maxWidth: .infinity)
            }
            .frame(minHeight: proxy.size.height + proxy.safeAreaInsets.top)
        }
        .scrollBounceBehavior(.basedOnSize)
        .ignoresSafeArea(edges: .top)
    }

    private func sideBySide(_ proxy: GeometryProxy) -> some View {
        HStack(spacing: 0) {
            hero(wordmarkInsets: proxy.safeAreaInsets)
                .frame(width: proxy.size.width / 2 + proxy.safeAreaInsets.leading)
                .frame(maxHeight: .infinity)
                .ignoresSafeArea(edges: [.top, .bottom, .leading])
            ScrollView {
                content
                    .padding(.horizontal, OnboardingMetrics.columnSpacing)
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
        HStack(spacing: Space.s8) {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(.white.opacity(0.24), in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                .accessibilityHidden(true)
            Text("Miago")
                .font(.mTitle3)
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .combine)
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
