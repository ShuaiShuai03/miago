import MiagoKit
import SwiftData
import SwiftUI

struct SupportResource: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let publisher: String
    let purpose: String
    let url: URL

    static var all: [SupportResource] {
        let candidates: [SupportResource?] = [
            make(
                "cornell",
                String(localized: "Pet Loss Resources and Support"),
                String(localized: "Cornell University College of Veterinary Medicine · United States"),
                String(localized: "A support line run by student volunteers, with articles and reading lists about grief."),
                "https://www.vet.cornell.edu/about-us/outreach/pet-loss-support-hotline"
            ),
            make(
                "tufts",
                String(localized: "Pet Loss Support Helpline"),
                String(localized: "Cummings School of Veterinary Medicine at Tufts University · United States"),
                String(localized: "A helpline open on some weekday evenings, with articles and links to other helplines and groups."),
                "https://vet.tufts.edu/pet-loss-support-helpline"
            ),
            make(
                "ohioState",
                String(localized: "Pet Loss Support and Online Resources"),
                String(localized: "The Ohio State University Veterinary Medical Center · United States"),
                String(localized: "A list of helplines, online groups and reading, open to anyone."),
                "https://vmc.vet.osu.edu/resources/pet-loss-support"
            ),
            make(
                "aplb",
                String(localized: "Association for Pet Loss and Bereavement"),
                String(localized: "Non-profit association · United States"),
                String(localized: "Hosted chat rooms, video support groups and articles about pet loss."),
                "https://aplb.org/"
            ),
            make(
                "catsProtection",
                String(localized: "Grief and loss: Paws to Listen"),
                String(localized: "Cats Protection · United Kingdom"),
                String(localized: "A free listening line on weekdays, an online form and articles about losing a cat."),
                "https://www.cats.org.uk/what-we-do/grief"
            ),
            make(
                "rspca",
                String(localized: "Pet Bereavement Toolkit"),
                String(localized: "RSPCA · England and Wales"),
                String(localized: "Articles and owners’ stories about grief, guilt and remembering a pet."),
                "https://www.rspca.org.uk/adviceandwelfare/pets/bereavement"
            )
        ]
        return candidates.compactMap { $0 }
    }

    private static func make(_ id: String, _ name: String, _ publisher: String, _ purpose: String, _ address: String) -> SupportResource? {
        URL(string: address).map { SupportResource(id: id, name: name, publisher: publisher, purpose: purpose, url: $0) }
    }
}

struct PetLossSupportScreen: View {
    private var ideas: [String] {
        [
            String(localized: "Tell someone who knew them. Saying it aloud often helps."),
            String(localized: "Keep eating, sleeping and going outside, even when it is hard to care about."),
            String(localized: "Put away bowls and beds when you feel ready, not before. There is no right week for it."),
            String(localized: "Mark it in a way that suits you: a photo, a note, a walk on a favourite route."),
            String(localized: "Other pets may be unsettled too. Keeping their routine steady helps them."),
            String(localized: "If the sadness stays heavy for a long time or you feel unable to cope, talk to your doctor.")
        ]
    }

    var body: some View {
        ScreenPages(header: {
            VStack(alignment: .leading, spacing: Space.s12) {
                Image(systemName: "heart.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Tone.memorial.foreground)
                    .frame(width: 48, height: 48)
                    .background(Tone.memorial.background, in: Circle())
                    .accessibilityHidden(true)
                Text("Grief for a pet is real grief")
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("It can feel as heavy as losing a person, and it can come in waves long after the first days. Sadness, guilt, relief and numbness can all be part of it, sometimes in the same hour. There is no right way to feel and no timetable.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }
        }, leading: {
            ScreenSection("Things that can help") {
                VStack(alignment: .leading, spacing: Space.s12) {
                    ForEach(ideas, id: \.self) { idea in
                        HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 6))
                                .foregroundStyle(Tone.memorial.foreground)
                                .accessibilityHidden(true)
                            Text(idea)
                                .font(.mSubheadline)
                                .foregroundStyle(.mTextPrimary)
                        }
                    }
                }
                .miagoCard()
            }
        }, trailing: {
            ScreenSection("People to talk to") {
                BannerView(
                    "Your own vet often knows what is nearby",
                    message: "Most of these pages are in English and based in the United States or the United Kingdom. Vet clinics usually know local groups and counsellors, in your language.",
                    tone: .memorial,
                    icon: "mappin.and.ellipse"
                )
                RowGroup {
                    ForEach(SupportResource.all) { resource in
                        ExternalLinkRow(
                            title: resource.name,
                            publisher: resource.publisher,
                            purpose: resource.purpose,
                            url: resource.url,
                            identifier: "petLoss.resource.\(resource.id)"
                        )
                    }
                }
                WhyLine(text: String(localized: "Miago links to each organisation’s own page, so hours and contact details are always theirs and up to date."))
                    .padding(.horizontal, Space.s4)
            }
        })
        .navigationTitle("Pet loss support")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}
