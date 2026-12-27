import MiagoKit
import SwiftData
import SwiftUI

struct SayingGoodbyeScreen: View {
    var body: some View {
        JourneyPetGate { pet in
            if pet.status == .remembered {
                RemembranceScreen()
            } else {
                SayingGoodbyeContent(pet: pet)
                    .id(pet.id)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct SayingGoodbyeContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var confirmsPassing = false
    @State private var showsChildrenArticle = false

    var body: some View {
        let summary = pet.diarySummary(windowDays: JourneyDiary.windowDays)
        ScreenPages(header: {
            VStack(alignment: .leading, spacing: Space.s12) {
                Image(systemName: "heart.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Tone.memorial.foreground)
                    .frame(width: 48, height: 48)
                    .background(Tone.memorial.background, in: Circle())
                    .accessibilityHidden(true)
                Text("When the time comes")
                    .font(.mTitle1)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("There is rarely a perfect moment. Most people decide with their vet, looking at how the days have been.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }
        }, leading: {
            diaryCard(summary)
            ScreenSection("Planning the day") {
                RowGroup {
                    ForEach(GoodbyeChecklist.items) { item in
                        CheckRow(
                            title: item.title,
                            detail: item.detail,
                            isOn: pet.welcomeDone.contains(item.id),
                            tone: .memorial,
                            identifier: "goodbye.item.\(item.id.dropFirst(GoodbyeChecklist.prefix.count))"
                        ) {
                            JourneyActions.toggleWelcome(item.id, for: pet, in: context)
                        }
                    }
                }
            }
        }, trailing: {
            ScreenSection("Support") {
                RowGroup {
                    Button {
                        showsChildrenArticle = true
                    } label: {
                        ListRow("Helping children understand", icon: "person.2.fill", tone: .accent, showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("goodbye.children")
                    Button {
                        router.push(.petLossSupport)
                    } label: {
                        ListRow("Pet loss support", subtitle: "Support pages, helplines and groups", icon: "phone.fill", tone: .accent, showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("goodbye.petLossSupport")
                }
            }
        })
        .bottomActions {
            Button {
                confirmsPassing = true
            } label: {
                Text("\(pet.displayName.sentenceCased) has passed away")
            }
            .buttonStyle(.miagoSecondary)
            .accessibilityIdentifier("goodbye.passedAway")
            Text("Take your time. Nothing here is urgent.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .multilineTextAlignment(.center)
        }
        .alert("Mark that \(pet.displayName) has passed away?", isPresented: $confirmsPassing) {
            Button("Not yet", role: .cancel) {}
            Button("Yes") {
                markPassedAway()
            }
        } message: {
            Text(JourneyText.passedAwayMessage(pet.pronouns))
        }
        .sheet(isPresented: $showsChildrenArticle) {
            ChildrenArticleSheet(petName: pet.displayName)
                .miagoSheet()
        }
    }

    private func diaryCard(_ summary: DayDiarySummary) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("What your diary shows")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(DiaryText.sentence(summary))
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .accessibilityIdentifier("goodbye.diarySentence")
            if summary.loggedDays == 0 {
                Text("A short note each day makes the pattern easier to see.")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            } else {
                ShareLink(item: shareText(summary)) {
                    Label("Share with your vet", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.miagoSmall(.memorial))
                .padding(.top, Space.s4)
                .accessibilityIdentifier("goodbye.share")
            }
        }
        .miagoCard()
    }

    private func shareText(_ summary: DayDiarySummary) -> String {
        DiaryText.shareText(
            petName: pet.displayName.sentenceCased,
            summary: summary,
            days: pet.diaryDays(windowDays: JourneyDiary.windowDays),
            pronouns: pet.pronouns
        )
    }

    private func markPassedAway() {
        JourneyActions.markPassedAway(pet, in: context)
        router.replaceCurrentStack(with: [.remembrance])
    }
}

private struct ChildrenArticleSheet: View {
    let petName: String

    var body: some View {
        SheetScaffold(title: "Helping children understand") {
            ProseCard(title: String(localized: "Use plain, true words"), paragraphs: [
                String(localized: "Young children take words literally. “Put to sleep” or “gone away” can confuse or frighten them. It is kinder to say that \(petName) was very ill or very old, that the body stopped working, and that \(petName) has died and will not come back."),
                String(localized: "Say that it was nobody’s fault, and that nothing they did or thought made it happen.")
            ])
            ProseCard(title: String(localized: "Let them take part"), paragraphs: [
                String(localized: "Many children want to say goodbye. Offer the choice, describe what they will see, and let them decide."),
                String(localized: "Drawing a picture, choosing a photo or helping to plant something gives the feeling somewhere to go.")
            ])
            ProseCard(title: String(localized: "Let them see your sadness too"), paragraphs: [
                String(localized: "It helps a child to know that being sad is normal and that grown-ups feel it as well. Questions may come back days or weeks later, often the same ones. Answer them again, simply."),
                String(localized: "If a child stays very upset or worried for a long time, their doctor or school can suggest someone to talk to.")
            ])
            WhyLine(text: String(localized: "General guidance for families, not professional advice."))
        }
    }
}
