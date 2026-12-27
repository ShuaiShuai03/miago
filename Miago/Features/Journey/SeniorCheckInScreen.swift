import MiagoKit
import SwiftData
import SwiftUI

struct SeniorCheckInScreen: View {
    var body: some View {
        JourneyPetGate { pet in
            SeniorCheckInContent(pet: pet)
                .id(pet.id)
        }
        .navigationTitle("Senior check-in")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

enum SeniorCheckInText {
    static func title(_ group: SeniorCheckInGroup) -> String {
        switch group {
        case .moving: String(localized: "Moving")
        case .sleepAndAwareness: String(localized: "Sleep and awareness")
        case .eatingAndDrinking: String(localized: "Eating and drinking")
        }
    }

    static func title(_ item: SeniorCheckInItemID, species: Species) -> String {
        switch item {
        case .slowerOnStairs: String(localized: "Slower on stairs")
        case .stiffAfterRest: String(localized: "Stiff after resting")
        case .reluctantToJump: String(localized: "Reluctant to jump up or down")
        case .limping: String(localized: "Limping or favouring a leg")
        case .troubleGettingUp: String(localized: "Trouble getting up")
        case .lessKeenOnWalksOrPlay: species == .dog ? String(localized: "Less keen on walks or play") : String(localized: "Less keen on play")
        case .sleepingMore: String(localized: "Sleeping more than usual")
        case .restlessAtNight: String(localized: "Restless or pacing at night")
        case .seemsConfused: String(localized: "Seems lost or stares at walls")
        case .lessInterestedInFamily: String(localized: "Less interested in family")
        case .accidentsIndoors: species == .dog ? String(localized: "Accidents indoors") : String(localized: "Accidents outside the litter box")
        case .groomingLess: String(localized: "Grooming less")
        case .eatingLess: String(localized: "Eating less")
        case .drinkingMore: String(localized: "Drinking more")
        case .troubleChewing: String(localized: "Trouble chewing")
        case .weightLooksDifferent: String(localized: "Weight looks different")
        }
    }

    static func title(rawID: String, species: Species) -> String {
        SeniorCheckInItemID(rawValue: rawID).map { title($0, species: species) } ?? rawID
    }

    static func names(_ ids: [String], species: Species) -> String {
        Fmt.list(ids.map { title(rawID: $0, species: species) })
    }

    static func count(_ value: Int) -> String {
        switch value {
        case 0: String(localized: "Nothing ticked")
        case 1: String(localized: "1 thing noticed")
        default: String(localized: "\(value) things noticed")
        }
    }

    static func heading(hasPrevious: Bool) -> String {
        hasPrevious ? String(localized: "Since last time, have you noticed…") : String(localized: "Since last month, have you noticed…")
    }
}

private struct SeniorCheckInContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String> = []
    @State private var savedComparison: SeniorCheckInComparison?

    private var history: [SeniorCheckIn] {
        (pet.seniorCheckIns ?? []).sorted { $0.date > $1.date }
    }

    var body: some View {
        if pet.status == .remembered || pet.status == .preparing {
            ScreenScroll {
                EmptyStateView(
                    icon: "list.clipboard.fill",
                    tone: pet.status == .remembered ? .memorial : .accent,
                    title: "Nothing to check here",
                    message: "Senior check-ins are for pets in everyday or comfort care."
                )
                historySection
            }
        } else if let savedComparison {
            result(savedComparison)
        } else {
            form
        }
    }

    private var form: some View {
        let groups = ComfortCare.seniorCheckInGroups(for: pet.species)
        return ScreenPages(header: {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text(SeniorCheckInText.heading(hasPrevious: !history.isEmpty))
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Tick anything new or worse for \(pet.displayName).")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
        }, leading: {
            if let first = groups.first {
                group(first)
            }
        }, trailing: {
            ForEach(groups.dropFirst()) { list in
                group(list)
            }
            disclaimer
            historySection
        })
        .bottomActions {
            Button("Save check-in") {
                save()
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("seniorCheckIn.save")
        }
    }

    private var disclaimer: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            BannerView(
                "Your observations, not a clinical score",
                message: "They help your vet see change over time. Vets may also use validated pain and cognition questionnaires.",
                tone: .neutral
            )
            SourceLine(text: ReferenceLibrary.reference(.aahaSeniorPetHandout).shortCitation)
                .padding(.horizontal, Space.s4)
        }
    }

    private func group(_ list: SeniorCheckInGroupList) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(LocalizedStringKey(SeniorCheckInText.title(list.group)))
            RowGroup {
                ForEach(list.items) { item in
                    CheckRow(
                        title: SeniorCheckInText.title(item.id, species: pet.species),
                        isOn: selected.contains(item.id.rawValue),
                        identifier: "seniorCheckIn.item.\(item.id.rawValue)"
                    ) {
                        if selected.contains(item.id.rawValue) {
                            selected.remove(item.id.rawValue)
                        } else {
                            selected.insert(item.id.rawValue)
                        }
                    }
                }
            }
        }
    }

    private func save() {
        JourneyActions.saveSeniorCheckIn(for: pet, itemIDs: Array(selected), in: context)
        savedComparison = ComfortCare.compareLatest(checkIns: pet.seniorCheckInSamples, calendar: .current)
    }

    private func result(_ comparison: SeniorCheckInComparison) -> some View {
        ScreenPages(header: {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("Check-in saved")
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: Fmt.fullDay(comparison.currentDate))
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("seniorCheckIn.saved")
        }, leading: {
            comparisonCard(comparison)
            VStack(alignment: .leading, spacing: Space.s12) {
                Text("Share with your vet")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                Text("These are your own observations. Your vet can say what they mean for \(pet.displayName).")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                Button {
                    router.open(.vetSummary(reason: String(localized: "Senior check-in on \(Fmt.fullDay(comparison.currentDate))")), in: .health)
                } label: {
                    Label("Open the vet summary", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("seniorCheckIn.share")
            }
            .miagoCard()
        }, trailing: {
            disclaimer
            historySection
        })
        .bottomActions {
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("seniorCheckIn.done")
        }
    }

    private func comparisonCard(_ comparison: SeniorCheckInComparison) -> some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            if comparison.isFirstCheckIn {
                Text("This is the first check-in")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                Text("There is nothing to compare it with yet. Next time, Miago will show what has changed.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            } else {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("New since last time")
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                    if let previous = comparison.previousDate {
                        Text("Compared with \(Fmt.fullDay(previous))")
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                }
                if comparison.newItems.isEmpty {
                    Text("Nothing new was ticked this time.")
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                        .accessibilityIdentifier("seniorCheckIn.nothingNew")
                } else {
                    itemList(comparison.newItems, icon: "plus.circle.fill", identifier: "seniorCheckIn.new")
                }
                if !comparison.continuingItems.isEmpty {
                    Divider().overlay(Color.mBorder)
                    Text("Ticked both times")
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    itemList(comparison.continuingItems, icon: "equal.circle.fill", identifier: "seniorCheckIn.continuing")
                }
                if !comparison.resolvedItems.isEmpty {
                    Divider().overlay(Color.mBorder)
                    Text("Not ticked this time")
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    itemList(comparison.resolvedItems, icon: "minus.circle.fill", identifier: "seniorCheckIn.resolved")
                }
            }
        }
        .miagoCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("seniorCheckIn.comparison")
    }

    private func itemList(_ ids: [String], icon: String, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            ForEach(ids, id: \.self) { id in
                HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                    Image(systemName: icon)
                        .font(.footnote)
                        .foregroundStyle(.mTextSecondary)
                        .accessibilityHidden(true)
                    Text(SeniorCheckInText.title(rawID: id, species: pet.species))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextPrimary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("\(identifier).\(id)")
            }
        }
    }

    @ViewBuilder private var historySection: some View {
        let earlier = savedComparison == nil ? history : Array(history.dropFirst())
        if !earlier.isEmpty {
            ScreenSection("Earlier check-ins") {
                RowGroup {
                    ForEach(earlier) { checkIn in
                        VStack(alignment: .leading, spacing: Space.s2) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(verbatim: Fmt.fullDay(checkIn.date))
                                    .font(.mBody)
                                    .foregroundStyle(.mTextPrimary)
                                Spacer(minLength: Space.s8)
                                Text(SeniorCheckInText.count(checkIn.itemIDs.count))
                                    .font(.mFootnote)
                                    .foregroundStyle(.mTextSecondary)
                            }
                            if !checkIn.itemIDs.isEmpty {
                                Text(SeniorCheckInText.names(checkIn.itemIDs, species: pet.species))
                                    .font(.mFootnote)
                                    .foregroundStyle(.mTextSecondary)
                            }
                        }
                        .padding(.vertical, Space.s12)
                        .padding(.horizontal, Space.s16)
                        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("seniorCheckIn.history")
                    }
                }
            }
        }
    }
}
