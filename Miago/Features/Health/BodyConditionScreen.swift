import MiagoKit
import SwiftData
import SwiftUI

struct BodyConditionScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                BodyConditionContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Body condition")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct BodyConditionContent: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var ribs: RibFeel?
    @State private var waist: WaistView?
    @State private var tummy: TummyView?

    init(pet: Pet) {
        self.pet = pet
        let latest = pet.latestBodyCondition
        _ribs = State(initialValue: latest.flatMap { RibFeel(rawValue: $0.ribsRaw) })
        _waist = State(initialValue: latest.flatMap { WaistView(rawValue: $0.waistRaw) })
        _tummy = State(initialValue: latest.flatMap { TummyView(rawValue: $0.tummyRaw) })
    }

    private var isRemembered: Bool { pet.status == .remembered }

    private var assessment: BodyConditionAssessment? {
        guard let ribs, let waist, let tummy else { return nil }
        return BodyCondition.assess(ribs: ribs, waist: waist, tummy: tummy, species: pet.species, weightKg: pet.latestWeight?.kilograms)
    }

    var body: some View {
        let pages = ScreenPages {
            Text("Three quick checks with your hands and eyes. No scale needed.")
                .font(.mBody)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } leading: {
            OptionGroup(
                title: Text("Ribs"),
                hint: Text("Run your fingers along the ribcage."),
                options: RibFeel.allCases,
                selection: $ribs,
                label: { BodyConditionText.option($0) },
                identifier: "bodyCondition.ribs"
            )
            OptionGroup(
                title: Text("Waist, from above"),
                hint: Text("Look down at \(pet.name) while \(pet.sex.subject) \(pet.sex.standsVerb)."),
                options: WaistView.allCases,
                selection: $waist,
                label: { BodyConditionText.option($0) },
                identifier: "bodyCondition.waist"
            )
            OptionGroup(
                title: Text("Tummy, from the side"),
                hint: Text("Look at the line from chest to hind legs."),
                options: TummyView.allCases,
                selection: $tummy,
                label: { BodyConditionText.option($0) },
                identifier: "bodyCondition.tummy"
            )
        } trailing: {
            resultCard
        }
        .disabled(isRemembered)
        if isRemembered {
            pages
        } else {
            pages.bottomActions {
                Button("Save score") {
                    save()
                }
                .buttonStyle(.miagoPrimary)
                .disabled(assessment == nil)
                .accessibilityIdentifier("bodyCondition.save")
            }
        }
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .center, spacing: Space.s12) {
                ZStack {
                    RingProgress(
                        fraction: assessment.map { Double($0.score) / Double(BodyCondition.highestScore) } ?? 0,
                        tone: (assessment?.isConcern ?? false) ? .caution : .ok,
                        lineWidth: 6
                    )
                    Text(verbatim: assessment.map { "\($0.score)" } ?? "–")
                        .font(.mTitle3)
                        .foregroundStyle(.mTextPrimary)
                }
                .frame(width: 52, height: 52)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s2) {
                    if let assessment {
                        Text("About \(assessment.score) on the 9-point scale")
                            .font(.mHeadline)
                            .foregroundStyle(.mTextPrimary)
                        Text(verbatim: BodyConditionText.resultSentence(assessment))
                            .font(.mSubheadline)
                            .foregroundStyle(.mTextSecondary)
                    } else {
                        Text("Answer the three checks")
                            .font(.mHeadline)
                            .foregroundStyle(.mTextPrimary)
                        Text("The score appears here as you choose.")
                            .font(.mSubheadline)
                            .foregroundStyle(.mTextSecondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("bodyCondition.result")
            if let assessment {
                if assessment.pointsAboveIdeal > 0, let weight = assessment.weightKg, let ideal = assessment.estimatedIdealWeightKg {
                    WhyLine(text: String(localized: "At \(Fmt.weight(weight, unit: settings.weightUnit)), that puts the estimated ideal weight at about \(Fmt.weight(ideal, unit: settings.weightUnit))."))
                }
                ForEach(assessment.caveats, id: \.self) { caveat in
                    WhyLine(text: BodyConditionText.caveat(caveat, petName: pet.name))
                }
            }
            SourceLine(text: BodyConditionText.sourceLine)
        }
        .miagoCard()
    }

    private func save() {
        guard let ribs, let waist, let tummy else { return }
        let entry = BodyConditionEntry(ribs: ribs, waist: waist, tummy: tummy, score: BodyCondition.estimatedScore(ribs: ribs, waist: waist, tummy: tummy))
        entry.pet = pet
        context.insert(entry)
        CareActions.saved(context)
        dismiss()
    }
}

private struct OptionGroup<Option: Hashable>: View {
    let title: Text
    let hint: Text
    let options: [Option]
    @Binding var selection: Option?
    let label: (Option) -> String
    let identifier: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            VStack(alignment: .leading, spacing: Space.s2) {
                title
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                hint
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .padding(.horizontal, Space.s4)
            ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                let isSelected = selection == option
                Button {
                    selection = option
                } label: {
                    HStack(spacing: Space.s8) {
                        Text(verbatim: label(option))
                            .font(isSelected ? .mBodyEmphasized : .mBody)
                            .foregroundStyle(isSelected ? Color.mAccent : Color.mTextPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: Space.s8)
                        if isSelected {
                            CheckCircle(isOn: true, size: 20)
                        }
                    }
                    .padding(.horizontal, Space.s16)
                    .padding(.vertical, Space.s12)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .background(isSelected ? Color.mAccentSubtle : Color.mCard, in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.r12, style: .continuous)
                            .strokeBorder(isSelected ? Color.mAccent : Color.mBorder, lineWidth: isSelected ? 2 : 1)
                    }
                    .contentShape(RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("\(identifier).\(index)")
            }
        }
    }
}
