import MiagoKit
import SwiftData
import SwiftUI

struct PublishedTool: Identifiable, Hashable, Sendable {
    enum Kind: Sendable {
        case qualityOfLife
        case pain
    }

    let id: String
    let kind: Kind
    let name: String
    let publisher: String
    let purpose: String
    let url: URL

    static var all: [PublishedTool] {
        let lapOfLove = ReferenceLibrary.reference(.lapOfLoveQualityOfLifeScale)
        let ohioState = ReferenceLibrary.reference(.ohioStateHowDoIKnow)
        let candidates: [PublishedTool?] = [
            PublishedTool(
                id: "lapOfLove",
                kind: .qualityOfLife,
                name: String(localized: "Pet Quality-of-Life Scale"),
                publisher: lapOfLove.publisher,
                purpose: String(localized: "A scale owners fill in at home and talk through with their vet."),
                url: lapOfLove.url
            ),
            PublishedTool(
                id: "ohioState",
                kind: .qualityOfLife,
                name: String(localized: "How Will I Know?"),
                publisher: String(localized: "\(ohioState.publisher), Honoring the Bond programme"),
                purpose: String(localized: "A guide for owners with a quality-of-life worksheet and questions to think through before a decision."),
                url: ohioState.url
            ),
            make(
                "hhhhhmm",
                .qualityOfLife,
                String(localized: "Quality of Life Scale (the HHHHHMM Scale)"),
                String(localized: "Dr Alice Villalobos, in Veterinary Practice News"),
                String(localized: "A scale carers can use to think through a seriously ill pet’s quality of life."),
                "https://www.veterinarypracticenews.com/quality-of-life-scale/"
            ),
            make(
                "felineGrimace",
                .pain,
                String(localized: "Feline Grimace Scale"),
                String(localized: "Université de Montréal"),
                String(localized: "Reads sudden, short-term pain in cats from the face. For vets and cat owners."),
                "https://www.felinegrimacescale.com/"
            ),
            make(
                "glasgow",
                .pain,
                String(localized: "Glasgow Composite Measure Pain Scale, short form"),
                String(localized: "University of Glasgow, hosted by the World Small Animal Veterinary Association"),
                String(localized: "A form used in the clinic, by the person examining the dog, for sudden, short-term pain."),
                "https://wsava.org/wp-content/uploads/2020/01/Canine-CMPS-SF.pdf"
            ),
            make(
                "canineBriefPain",
                .pain,
                String(localized: "Canine Brief Pain Inventory"),
                String(localized: "University of Pennsylvania School of Veterinary Medicine"),
                String(localized: "Owners rate how strong a dog’s long-term pain is and how much it gets in the way of daily life."),
                "https://www.vet.upenn.edu/ryan-hospital/clinical-trials/pennchart"
            ),
            make(
                "helsinki",
                .pain,
                String(localized: "Helsinki Chronic Pain Index"),
                String(localized: "University of Helsinki, DogRisk research group"),
                String(localized: "An owner questionnaire about long-term pain in dogs. This page describes it; your vet can help you find and use the form."),
                "https://www.helsinki.fi/en/researchgroups/dogrisk-health-via-nutrition-epidemiology-and-disease-detection-dogs/about-the-group"
            )
        ]
        return candidates.compactMap { $0 }
    }

    private static func make(_ id: String, _ kind: Kind, _ name: String, _ publisher: String, _ purpose: String, _ address: String) -> PublishedTool? {
        URL(string: address).map { PublishedTool(id: id, kind: kind, name: name, publisher: publisher, purpose: purpose, url: $0) }
    }
}

struct QualityOfLifeToolsScreen: View {
    var body: some View {
        let tools = PublishedTool.all
        ScreenPages(header: {
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("Tools vets use")
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Vets use published, tested questionnaires to look at quality of life and pain in a steady, repeatable way.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }
            BannerView(
                "These belong to their publishers",
                message: "Miago links to each one and does not copy its questions. They work best gone through with your vet, who can say what the answers mean.",
                tone: .memorial,
                icon: "book.closed.fill"
            )
        }, leading: {
            section("Quality of life", tools: tools.filter { $0.kind == .qualityOfLife })
        }, trailing: {
            section("Pain", tools: tools.filter { $0.kind == .pain })
            WhyLine(text: String(localized: "Your day diary in Miago is separate: your own notes and plain counts, not one of these tools and not a score."))
                .padding(.horizontal, Space.s4)
            WhyLine(text: String(localized: "The links open the publishers’ own pages, mostly in English."))
                .padding(.horizontal, Space.s4)
        })
        .navigationTitle("Quality-of-life tools")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }

    private func section(_ title: LocalizedStringKey, tools: [PublishedTool]) -> some View {
        ScreenSection(title) {
            RowGroup {
                ForEach(tools) { tool in
                    ExternalLinkRow(
                        title: tool.name,
                        publisher: tool.publisher,
                        purpose: tool.purpose,
                        url: tool.url,
                        identifier: "qualityOfLife.tool.\(tool.id)"
                    )
                }
            }
        }
    }
}
