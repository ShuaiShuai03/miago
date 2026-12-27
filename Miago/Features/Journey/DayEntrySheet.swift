import MiagoKit
import SwiftData
import SwiftUI

struct DayEntrySheet: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            DayEntryForm(pet: pet)
        } else {
            SheetScaffold(title: "Day diary") {
                EmptyStateView(tone: .memorial, title: "No pet yet", message: "Add a pet first.")
            }
        }
    }
}

private struct DayEntryForm: View {
    let pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var rating: DayRating?
    @State private var goodTags: Set<String>
    @State private var hardTags: Set<String>
    @State private var note: String

    init(pet: Pet) {
        self.pet = pet
        let existing = pet.dayEntry(on: .now)
        _rating = State(initialValue: existing?.rating)
        _goodTags = State(initialValue: Set(existing?.goodTags ?? []))
        _hardTags = State(initialValue: Set(existing?.hardTags ?? []))
        _note = State(initialValue: existing?.note ?? "")
    }

    var body: some View {
        SheetScaffold(title: "Day diary", confirmTitle: "Save", confirmDisabled: rating == nil, onConfirm: save) {
            Text("How was \(pet.displayName)’s day?")
                .font(.mTitle2)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Space.s8) { ratingCards }
                VStack(spacing: Space.s8) { ratingCards }
            }
            tagSection(title: "What was good?", tags: ComfortCare.goodDayTags, selection: $goodTags, tone: .ok, prefix: "dayEntry.good")
            tagSection(title: "What was hard?", tags: ComfortCare.hardDayTags, selection: $hardTags, tone: .memorial, prefix: "dayEntry.hard")
            MiagoField(label: "A note for yourself") {
                TextField("Optional", text: $note, axis: .vertical)
                    .lineLimit(1...5)
                    .padding(.vertical, Space.s12)
                    .accessibilityIdentifier("dayEntry.note")
            }
            Text("A diary makes it easier to see the pattern, and to talk it through with your vet.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
    }

    @ViewBuilder private var ratingCards: some View {
        ForEach(DayRating.allCases, id: \.self) { option in
            Button {
                rating = option
            } label: {
                VStack(spacing: Space.s4) {
                    Circle()
                        .fill(option.color)
                        .frame(width: 16, height: 16)
                        .accessibilityHidden(true)
                    Text(verbatim: option.label)
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                    Text(DiaryText.ratingDetail(option, pronouns: pet.pronouns))
                        .font(.mCaption)
                        .foregroundStyle(.mTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, Space.s12)
                .padding(.horizontal, Space.s8)
                .frame(maxWidth: .infinity, minHeight: 88)
                .background(rating == option ? tone(option).background : Color.mCard, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.r16, style: .continuous)
                        .strokeBorder(rating == option ? tone(option).foreground : Color.mBorderStrong, lineWidth: rating == option ? 2 : 1)
                }
                .contentShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(rating == option ? .isSelected : [])
            .accessibilityIdentifier("dayEntry.rating.\(option.rawValue)")
        }
    }

    private func tone(_ rating: DayRating) -> Tone {
        switch rating {
        case .good: .ok
        case .mixed: .caution
        case .hard: .memorial
        }
    }

    private func tagSection(title: LocalizedStringKey, tags: [String], selection: Binding<Set<String>>, tone: Tone, prefix: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text(title)
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            ChipStack {
                ForEach(tags, id: \.self) { tag in
                    let isOn = selection.wrappedValue.contains(tag)
                    Button {
                        if isOn {
                            selection.wrappedValue.remove(tag)
                        } else {
                            selection.wrappedValue.insert(tag)
                        }
                    } label: {
                        HStack(spacing: Space.s4) {
                            if isOn {
                                Image(systemName: "checkmark")
                                    .font(.caption.weight(.bold))
                                    .accessibilityHidden(true)
                            }
                            Text(DiaryText.dayTag(tag, pronouns: pet.pronouns))
                                .font(.mSubheadlineEmphasized)
                        }
                        .foregroundStyle(isOn ? tone.foreground : Color.mTextSecondary)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, Space.s12)
                        .padding(.vertical, Space.s4)
                        .frame(minHeight: 36)
                        .background(isOn ? tone.background : Color.mSunken, in: Capsule())
                        .contentShape(Capsule().inset(by: -4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    .accessibilityIdentifier("\(prefix).\(tag)")
                }
            }
        }
    }

    private func save() {
        guard let rating else { return }
        JourneyActions.saveDayEntry(
            for: pet,
            rating: rating,
            goodTags: ComfortCare.goodDayTags.filter(goodTags.contains),
            hardTags: ComfortCare.hardDayTags.filter(hardTags.contains),
            note: note,
            in: context
        )
        dismiss()
    }
}
