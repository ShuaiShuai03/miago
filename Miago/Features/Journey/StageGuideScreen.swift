import MiagoKit
import SwiftData
import SwiftUI

struct StageGuideScreen: View {
    let step: JourneyStepKind

    var body: some View {
        switch step {
        case .preparing:
            PreparingScreen()
        case .welcomeHome:
            WelcomeHomeScreen()
        case .comfortCare:
            ComfortCareScreen()
        case .remembrance:
            RemembranceScreen()
        case .juvenile, .adult, .senior:
            JourneyPetGate { pet in
                StageGuideContent(pet: pet, step: step)
                    .id(pet.id)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.hidden, for: .tabBar)
        }
    }
}

private struct StageGuideContent: View {
    let pet: Pet
    let step: JourneyStepKind
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var routinesAdded = false

    private var result: LifeStageResult? { pet.lifeStageResult() }

    private var isCurrent: Bool {
        guard let result, pet.status == .active || pet.status == .comfortCare else { return false }
        return step.lifeStages.contains(result.stage)
    }

    private var mayApply: Bool {
        if isCurrent { return true }
        guard step == .senior, let result, pet.status == .active || pet.status == .comfortCare else { return false }
        return result.seniorThresholdUnknown && result.stage != .juvenile
    }

    var body: some View {
        let result = result
        let guide = StageGuide.make(step: step, species: pet.species, currentStage: result?.stage, petName: pet.displayName)
        Group {
            if let guide {
                content(guide, result: result)
            } else {
                ScreenScroll {
                    EmptyStateView(title: "No guide for this stage", message: "Guides cover the kitten or puppy, adult and senior stages.")
                }
            }
        }
        .navigationTitle(guide?.navigationTitle ?? "")
    }

    private func content(_ guide: StageGuide, result: LifeStageResult?) -> some View {
        ScreenPages(leading: {
            HeroCard(
                photo: pet.photo,
                placeholderSymbol: pet.species.symbol,
                title: StageGuideText.heroTitle(step: step, species: pet.species, petName: pet.displayName),
                subtitle: JourneyText.ageOld(for: pet)
            )
            .accessibilityIdentifier("stageGuide.hero")
            whyCard(result)
        }, trailing: {
            ScreenSection("Easy to miss") {
                easyToMiss(guide)
            }
            ScreenSection("For this stage") {
                actions(guide)
                if !mayApply {
                    WhyLine(text: String(localized: "\(pet.displayName) is not at this stage now, so nothing here needs doing yet."))
                        .padding(.horizontal, Space.s4)
                }
            }
        })
        .modifier(SeniorCheckInBar(isShown: step == .senior && mayApply) {
            router.push(.seniorCheckIn)
        })
    }

    private func whyCard(_ result: LifeStageResult?) -> some View {
        let lines = StageGuideText.why(
            step: step,
            species: pet.species,
            petName: pet.displayName,
            breedName: pet.knownBreed?.name,
            result: result,
            seniorThresholdUnknown: result?.seniorThresholdUnknown ?? (pet.species == .dog)
        )
        let references: [ReferenceID] = result?.references ?? [pet.species == .cat ? .aahaAafp2021FelineLifeStage : .aaha2019CanineLifeStage]
        return VStack(alignment: .leading, spacing: Space.s8) {
            Text(StageGuideText.whyTitle(step: step, species: pet.species, isCurrent: isCurrent))
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
            if pet.birthDate == nil {
                Text("Add \(pet.displayName)’s birthday in the profile to see which stage applies.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
            SourceLine(text: StageText.citation(references))
        }
        .miagoCard()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stageGuide.why")
    }

    private func easyToMiss(_ guide: StageGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            ForEach(guide.easyToMiss) { point in
                HStack(alignment: .top, spacing: Space.s12) {
                    IconTile(systemName: point.icon, tone: .accent, size: 34)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(point.title)
                            .font(.mSubheadlineEmphasized)
                            .foregroundStyle(.mTextPrimary)
                        Text(point.detail)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let source = guide.easyToMissSource {
                SourceLine(text: ReferenceLibrary.reference(source).shortCitation)
            } else {
                WhyLine(text: String(localized: "General care advice, not about \(pet.displayName) in particular. Your vet knows \(pet.displayName) best."))
            }
        }
        .miagoCard()
    }

    private func actions(_ guide: StageGuide) -> some View {
        RowGroup {
            ForEach(guide.actions) { action in
                actionRow(action, guide: guide)
            }
        }
    }

    @ViewBuilder
    private func actionRow(_ action: GuideAction, guide: StageGuide) -> some View {
        let identifier = "stageGuide.action.\(action.id)"
        switch action.kind {
        case .manual:
            CheckRow(
                title: action.title,
                detail: action.detail,
                isOn: pet.welcomeDone.contains(guide.storageID(action)),
                identifier: identifier
            ) {
                guard mayApply else { return }
                JourneyActions.toggleWelcome(guide.storageID(action), for: pet, in: context)
            }
        case .seniorCheckIn:
            linkRow(action, isOn: pet.hasRoutine(.seniorCheckIn) || !(pet.seniorCheckIns ?? []).isEmpty, detail: seniorCheckInDetail(action), identifier: identifier) {
                router.push(.seniorCheckIn)
            }
        case .logWeight:
            linkRow(action, isOn: pet.hasRoutine(.weighIn), detail: weighInDetail(action), identifier: identifier) {
                router.present(.logWeight)
            }
        case .vaccinePlan:
            linkRow(action, isOn: vaccineSeriesDone, detail: vaccineDetail(action), identifier: identifier) {
                router.open(.vaccinePlan, in: .care)
            }
        case .suggestRoutines:
            let missing = pet.missingSuggestedRoutines()
            CheckRow(
                title: action.title,
                detail: routinesDetail(missingCount: missing.count),
                isOn: missing.isEmpty && !(pet.routines ?? []).isEmpty,
                identifier: identifier
            ) {
                addRoutines()
            }
        }
    }

    private func linkRow(_ action: GuideAction, isOn: Bool, detail: String?, identifier: String, open: @escaping () -> Void) -> some View {
        Button {
            guard pet.status != .remembered else { return }
            open()
        } label: {
            HStack(alignment: .top, spacing: Space.s12) {
                CheckCircle(isOn: isOn)
                CheckRowText(title: action.title, detail: detail, isOn: isOn)
                Spacer(minLength: Space.s8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .padding(.top, Space.s8)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44, alignment: .top)
            .padding(.vertical, Space.s8)
            .padding(.horizontal, Space.s16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isOn ? Text("Set up") : Text("Not set up"))
        .accessibilityIdentifier(identifier)
    }

    private var vaccineSeriesDone: Bool {
        let series = vaccinePlan.steps.filter { $0.kind == .coreSeriesDose }
        return !series.isEmpty && series.allSatisfy { $0.state == .done }
    }

    private var vaccinePlan: VaccinePlan {
        Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: .now, calendar: .current)
    }

    private func vaccineDetail(_ action: GuideAction) -> String? {
        guard step == .juvenile, isCurrent else { return action.detail }
        return StageGuideText.vaccineDetail(plan: vaccinePlan, species: pet.species) ?? action.detail
    }

    private func seniorCheckInDetail(_ action: GuideAction) -> String? {
        guard let latest = (pet.seniorCheckIns ?? []).map(\.date).max() else { return action.detail }
        return String(localized: "Last saved \(Fmt.day(latest)).")
    }

    private func weighInDetail(_ action: GuideAction) -> String? {
        if let latest = pet.latestWeight {
            return String(localized: "Last weighed \(Fmt.day(latest.date)).")
        }
        return action.detail ?? String(localized: "Slow changes show up sooner in a log.")
    }

    private func routinesDetail(missingCount: Int) -> String {
        if routinesAdded { return String(localized: "Added. You can change them in Care.") }
        if pet.status != .active { return String(localized: "Routine reminders are paused for now.") }
        if missingCount == 0 { return String(localized: "The suggested reminders are set. You can change them in Care.") }
        return String(localized: "Tap to add the suggested reminders. You can change them in Care.")
    }

    private func addRoutines() {
        guard mayApply, pet.status == .active, !pet.missingSuggestedRoutines().isEmpty else { return }
        CareActions.addSuggestedRoutines(to: pet, in: context)
        routinesAdded = true
    }
}

private struct SeniorCheckInBar: ViewModifier {
    let isShown: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        if isShown {
            content.bottomActions {
                Button("Start senior check-in", action: action)
                    .buttonStyle(.miagoPrimary)
                    .accessibilityIdentifier("stageGuide.startCheckIn")
            }
        } else {
            content
        }
    }
}
