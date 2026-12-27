import MiagoKit
import SwiftData
import SwiftUI

struct RemembranceScreen: View {
    var body: some View {
        JourneyPetGate { pet in
            if pet.status == .remembered {
                RemembranceContent(pet: pet)
                    .id(pet.id)
            } else {
                ScreenScroll {
                    EmptyStateView(
                        icon: "heart.fill",
                        tone: .memorial,
                        title: "Nothing here yet",
                        message: "This is where a pet’s story, photos and records are kept after they have gone."
                    )
                }
                .navigationTitle("Remembrance")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct RemembranceContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var sharedBook: SharedFile?
    @State private var exportFailed = false
    @ScaledMetric(relativeTo: .largeTitle) private var heroHeight: CGFloat = 380

    private var line: String {
        JourneyText.remembranceLine(birthDate: pet.birthDate, homeDate: pet.homeDate, passedDate: pet.passedDate ?? .now)
    }

    var body: some View {
        Group {
            if PagesEnvironment.isTwoPage(horizontalSizeClass) {
                ScreenPages(style: .fixedLeading, leading: {
                    hero(height: verticalSizeClass == .compact ? 200 : 320)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                        .padding(.top, Space.s16)
                    banner
                }, trailing: {
                    sections
                })
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: LayoutMetrics.sectionSpacing) {
                        hero(height: verticalSizeClass == .compact ? 200 : min(heroHeight, 460))
                        VStack(alignment: .leading, spacing: LayoutMetrics.sectionSpacing) {
                            banner
                            sections
                        }
                        .frame(maxWidth: LayoutMetrics.readableWidth, alignment: .leading)
                        .padding(.horizontal, LayoutMetrics.screenPadding)
                        .padding(.bottom, Space.s16)
                        .frame(maxWidth: .infinity)
                    }
                }
                .ignoresSafeArea(edges: .top)
                .miagoScreenBackground()
                .toolbarBackground(.hidden, for: .navigationBar)
            }
        }
        .sheet(item: $sharedBook) { file in
            ActivityShareSheet(items: [file.url])
        }
    }

    private func hero(height: CGFloat) -> some View {
        HeroPhoto(data: pet.photo, placeholderSymbol: pet.species.symbol, height: height) {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text(verbatim: pet.displayName.sentenceCased)
                    .font(.mLargeTitle)
                Text(line)
                    .font(.mBody)
            }
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.leading)
            .padding(.bottom, Space.s8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("remembrance.hero")
    }

    private var banner: some View {
        BannerView(
            "\(pet.displayName.sentenceCased)’s reminders have stopped",
            message: LocalizedStringKey(JourneyText.recordsKept(pet.pronouns)),
            tone: .memorial,
            icon: "heart.fill"
        )
        .accessibilityIdentifier("remembrance.banner")
    }

    @ViewBuilder private var sections: some View {
        let photos = pet.photoMemories
        VStack(alignment: .leading, spacing: LayoutMetrics.cardSpacing) {
            HStack(alignment: .firstTextBaseline) {
                Text(JourneyText.storySection(pet.pronouns))
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s8)
                Button("See all") {
                    router.push(.memories)
                }
                .font(.mSubheadline)
                .foregroundStyle(.mAccent)
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityIdentifier("remembrance.seeAll")
            }
            .padding(.horizontal, Space.s4)
            if !photos.isEmpty {
                MemoryStrip(memories: photos) {
                    router.push(.memories)
                }
                .accessibilityIdentifier("remembrance.memoryStrip")
            }
        }
        if exportFailed {
            BannerView(
                "The keepsake book couldn’t be made",
                message: "Nothing was changed. Check storage space and try again.",
                tone: .neutral,
                icon: "exclamationmark.circle.fill"
            )
        }
        RowGroup {
            Button {
                router.present(.addMemory(isLetter: false))
            } label: {
                ListRow("Add a memory", icon: "photo.fill", tone: .accent, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("remembrance.addMemory")
            Button {
                router.present(.addMemory(isLetter: true))
            } label: {
                ListRow("Write a note to \(pet.displayName)", icon: "square.and.pencil", tone: .accent, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("remembrance.writeNote")
            Button {
                makeBook()
            } label: {
                ListRow("Make a keepsake book", subtitle: "Photos and milestones as a PDF", icon: "book.fill", tone: .accent, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("remembrance.keepsake")
            Button {
                router.push(.settingsData)
            } label: {
                ListRow("Export \(pet.displayName)’s records", icon: "square.and.arrow.up.fill", tone: .accent, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("remembrance.export")
        }
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("Looking after yourself")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Grief for a pet is real grief. It helps to talk to someone who understands.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            Button("Pet loss support") {
                router.push(.petLossSupport)
            }
            .buttonStyle(.miagoSmall(.memorial))
            .padding(.top, Space.s4)
            .accessibilityIdentifier("remembrance.petLossSupport")
        }
        .miagoCard()
    }

    private func makeBook() {
        do {
            sharedBook = SharedFile(url: try KeepsakeBook.write(for: pet))
            exportFailed = false
        } catch {
            exportFailed = true
        }
    }
}
