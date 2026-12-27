import MiagoKit
import SwiftData
import SwiftUI

struct VaccinePlanScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                VaccinePlanContent(pet: pet)
            } else {
                CareMissingView(title: "No pet yet", message: "Add a pet to see a vaccine plan here.")
            }
        }
        .navigationTitle("Vaccine plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

struct VaccineStepBadge: Hashable {
    var text: String
    var tone: Tone

    static func make(for step: VaccineStep) -> VaccineStepBadge? {
        switch step.state {
        case .done:
            VaccineStepBadge(text: String(localized: "Done"), tone: .ok)
        case .dueNow:
            CareVaccineText.basisNeedsLocalCheck(step.basis)
                ? VaccineStepBadge(text: String(localized: "Check now"), tone: .accent)
                : VaccineStepBadge(text: String(localized: "Now"), tone: .accent)
        case .overdue:
            VaccineStepBadge(text: String(localized: "Overdue"), tone: .caution)
        case .askVet:
            VaccineStepBadge(text: String(localized: "Ask your vet"), tone: .neutral)
        case .upcoming:
            nil
        }
    }
}

private struct VaccinePlanContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router

    private var readOnly: Bool { pet.isCareReadOnly }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 3600)) { _ in
            content(now: .now)
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let plan = Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: now, calendar: .current)
        let steps = readOnly ? plan.steps(in: .done) : plan.steps
        ScreenPages(header: {
            PetContextRow(pet: pet, detail: contextDetail(now: now)) {
                router.present(.petSwitcher)
            }
            if readOnly {
                BannerView(
                    "\(pet.name)’s vaccine record",
                    message: "Kept just as it was. Nothing here sends reminders.",
                    tone: .memorial,
                    icon: "heart.fill"
                )
            } else {
                BannerView(
                    "Your vet’s plan comes first",
                    message: "This plan follows WSAVA 2024 and local rabies rules. Vets adjust it to the vaccine used and local risk.",
                    tone: .medical,
                    icon: "cross.case.fill"
                )
                .accessibilityIdentifier("vaccine.banner")
                if plan.needsBirthDate {
                    Banner.View(
                        tone: .neutral,
                        icon: "birthday.cake.fill",
                        title: "Add \(pet.name)’s birthday to see dates",
                        message: "Vaccine timing depends on age. Without a birthday the plan can only list what to ask your vet."
                    ) {
                        Button("Add birthday") {
                            router.push(.petProfile)
                        }
                        .buttonStyle(BannerActionButtonStyle())
                        .accessibilityIdentifier("vaccine.addBirthday")
                    }
                    .accessibilityIdentifier("vaccine.needsBirthDate")
                }
            }
        }, leading: {
            if steps.isEmpty {
                EmptyStateView(
                    icon: "syringe.fill",
                    tone: readOnly ? .memorial : .medical,
                    title: "No vaccines logged",
                    message: readOnly ? "No vaccine was recorded for \(pet.name)." : "Log a vaccine and it appears here with its date."
                )
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                        VaccineStepRow(step: step, species: pet.species, isLast: index == steps.count - 1, now: now)
                    }
                }
                .miagoCard()
            }
        }, trailing: {
            if !readOnly {
                notes(plan: plan)
            }
            ScreenSection("Sources") {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(ReferenceLibrary.references(plan.references)) { reference in
                        CitationRow(title: reference.title, detail: sourceDetail(reference), url: reference.url)
                    }
                }
                .miagoCard(padding: Space.s12)
                .accessibilityIdentifier("vaccine.sources")
            }
        })
        .careBottomActions(!readOnly && pet.status != .preparing) {
            Button {
                router.present(.addTreatment(.vaccine))
            } label: {
                Label("Log a vaccine", systemImage: "plus")
            }
            .buttonStyle(.miagoMedical)
            .accessibilityIdentifier("vaccine.log")
        }
    }

    private func contextDetail(now: Date) -> String {
        var parts: [String] = []
        if let stage = pet.lifeStageLabel(now: now) { parts.append(stage) } else { parts.append(pet.species.label) }
        if let age = pet.ageText(now: now) { parts.append(age) }
        parts.append(pet.region.label)
        return parts.joined(separator: " · ")
    }

    private func sourceDetail(_ reference: Reference) -> String {
        guard let note = CareVaccineText.sourceNote(reference.id) else { return reference.detail }
        return "\(reference.detail) · \(note)"
    }

    @ViewBuilder
    private func notes(plan: VaccinePlan) -> some View {
        let lines = noteLines(plan: plan)
        if !lines.isEmpty {
            ScreenSection("Good to know") {
                VStack(alignment: .leading, spacing: Space.s8) {
                    ForEach(lines, id: \.self) { line in
                        HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                            Text(verbatim: "•")
                                .accessibilityHidden(true)
                            Text(verbatim: line)
                        }
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                    }
                }
                .miagoCard()
                .accessibilityIdentifier("vaccine.notes")
            }
        }
    }

    private func noteLines(plan: VaccinePlan) -> [String] {
        var seen: [VaccineCaveat] = []
        for caveat in plan.caveats + plan.steps.flatMap(\.caveats) where !seen.contains(caveat) {
            seen.append(caveat)
        }
        return seen.compactMap(CareVaccineText.caveat)
    }
}

private struct VaccineStepRow: View {
    let step: VaccineStep
    let species: Species
    let isLast: Bool
    let now: Date
    @ScaledMetric(relativeTo: .body) private var markerSize: CGFloat = 24

    var body: some View {
        let badge = VaccineStepBadge.make(for: step)
        HStack(alignment: .top, spacing: Space.s12) {
            VStack(spacing: Space.s4) {
                marker
                    .frame(width: markerSize, height: markerSize)
                if !isLast {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(step.state == .done ? Tone.ok.foreground : Color.mBorderStrong)
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s4) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: Space.s8) {
                        titleText.lineLimit(1)
                        chip(badge)
                    }
                    VStack(alignment: .leading, spacing: Space.s4) {
                        titleText
                        chip(badge)
                    }
                }
                Text(verbatim: CareVaccineText.detail(step, now: now))
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, isLast ? 0 : Space.s16)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: accessibilityText(badge)))
        .accessibilityIdentifier("vaccine.step.\(step.id)")
    }

    private var titleText: some View {
        Text(verbatim: CareVaccineText.title(step, species: species))
            .font(.mBodyEmphasized)
            .foregroundStyle(step.state == .upcoming ? Color.mTextSecondary : Color.mTextPrimary)
            .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private func chip(_ badge: VaccineStepBadge?) -> some View {
        if let badge, step.state == .dueNow || step.state == .overdue {
            Chip("\(badge.text)", tone: badge.tone)
        }
    }

    private func accessibilityText(_ badge: VaccineStepBadge?) -> String {
        var parts = [CareVaccineText.title(step, species: species)]
        if let badge { parts.append(badge.text) } else { parts.append(String(localized: "Coming up")) }
        parts.append(CareVaccineText.detail(step, now: now))
        return parts.joined(separator: ", ")
    }

    @ViewBuilder private var marker: some View {
        switch step.state {
        case .done:
            ZStack {
                Circle().fill(Tone.ok.foreground)
                Image(systemName: "checkmark")
                    .font(.system(size: markerSize * 0.46, weight: .bold))
                    .foregroundStyle(.mOnAccent)
            }
        case .dueNow:
            ZStack {
                Circle().strokeBorder(Color.mAccent, lineWidth: markerSize * 0.25)
                Circle().fill(Color.mCard).padding(markerSize * 0.25)
            }
        case .overdue:
            ZStack {
                Circle().fill(Tone.caution.background)
                Circle().strokeBorder(Tone.caution.foreground, lineWidth: 2)
                Image(systemName: "exclamationmark")
                    .font(.system(size: markerSize * 0.5, weight: .bold))
                    .foregroundStyle(Tone.caution.foreground)
            }
        case .upcoming:
            Circle().strokeBorder(Color.mBorderStrong, lineWidth: 2)
        case .askVet:
            ZStack {
                Circle().strokeBorder(Color.mBorderStrong, style: StrokeStyle(lineWidth: 2, dash: [3, 3]))
                Image(systemName: "questionmark")
                    .font(.system(size: markerSize * 0.46, weight: .bold))
                    .foregroundStyle(.mTextSecondary)
            }
        }
    }
}
