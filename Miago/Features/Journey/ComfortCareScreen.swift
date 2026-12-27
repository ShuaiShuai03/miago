import MiagoKit
import SwiftData
import SwiftUI
import UIKit

struct ComfortCareScreen: View {
    var body: some View {
        JourneyPetGate { pet in
            ComfortCareContent(pet: pet)
                .id(pet.id)
        }
        .navigationTitle("Comfort care")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ComfortDose: Identifiable {
    let treatment: Treatment
    let occurrence: DoseOccurrence

    var id: String { occurrence.id }

    static func today(for pet: Pet, now: Date = .now, calendar: Calendar = .current) -> [ComfortDose] {
        let start = calendar.startOfDay(for: now)
        let end = (calendar.date(byAdding: .day, value: 1, to: start) ?? start).addingTimeInterval(-1)
        let interval = DateInterval(start: start, end: max(end, start))
        return pet.activeTreatments
            .filter { $0.isComfortCare && $0.isDosed }
            .flatMap { treatment in
                TreatmentScheduling.occurrences(course: treatment.course, in: interval, now: now, calendar: calendar)
                    .map { ComfortDose(treatment: treatment, occurrence: $0) }
            }
            .sorted { $0.occurrence.scheduledDate < $1.occurrence.scheduledDate }
    }
}

private struct VetQuestion: Identifiable {
    let id: String
    let question: String
    let context: String

    static var all: [VetQuestion] {
        [
            VetQuestion(
                id: "expect",
                question: String(localized: "What should we expect next?"),
                context: String(localized: "Knowing what may change makes it easier to plan, and to notice what is new.")
            ),
            VetQuestion(
                id: "time",
                question: String(localized: "How will we know when it’s time?"),
                context: String(localized: "Many people agree the signs with their vet in advance. Your day diary can help that conversation.")
            ),
            VetQuestion(
                id: "options",
                question: String(localized: "What are the options for the day itself?"),
                context: String(localized: "Where it can happen, who can be there, and what happens afterwards.")
            )
        ]
    }
}

private struct ComfortCareContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var expandedQuestion: String?
    @State private var copiedQuestion: String?
    @State private var showsAddLoved = false
    @State private var newLoved = ""
    @State private var confirmsEnd = false
    @ScaledMetric(relativeTo: .footnote) private var dotSize: CGFloat = 16

    var body: some View {
        switch pet.status {
        case .comfortCare:
            active
        case .active:
            introduction
        case .remembered:
            ScreenScroll {
                EmptyStateView(
                    icon: "heart.fill",
                    tone: .memorial,
                    title: "Comfort care has ended",
                    message: "\(pet.displayName)’s diary and records are kept with the rest of the story."
                ) {
                    Button(JourneyText.storySection(pet.pronouns)) {
                        router.replaceCurrentStack(with: [.remembrance])
                    }
                    .buttonStyle(MemorialButtonStyle(fullWidth: false))
                }
            }
        case .preparing:
            ScreenScroll {
                EmptyStateView(
                    icon: "heart.fill",
                    tone: .memorial,
                    title: "Not needed now",
                    message: "Comfort care is for serious illness or the last stage of life."
                )
            }
        }
    }

    private var introduction: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: Space.s12) {
                Image(systemName: "heart.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Tone.memorial.foreground)
                    .frame(width: 48, height: 48)
                    .background(Tone.memorial.background, in: Circle())
                    .accessibilityHidden(true)
                Text("When comfort matters most")
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Comfort care is for serious illness or the last stage of life, when the aim becomes comfort and good days.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }
            ProseCard(title: String(localized: "What changes"), paragraphs: [
                String(localized: "Routine reminders are paused. Medicine reminders keep going."),
                String(localized: "A short day diary helps you and your vet see how the days have been."),
                String(localized: "Miago uses gentler wording, and keeps the things \(pet.displayName) loves in view.")
            ])
            Text("You can end comfort care at any time, here or in the profile. Nothing is lost either way.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .padding(.horizontal, Space.s4)
            Button("Start comfort care") {
                JourneyActions.startComfortCare(for: pet, in: context)
            }
            .buttonStyle(.journeyMemorial)
            .accessibilityIdentifier("comfort.start")
            linkRows
        }
    }

    private var active: some View {
        ScreenPages(header: {
            petCard
            Banner.View(
                tone: .memorial,
                icon: "heart.fill",
                title: "Routine reminders are paused",
                message: "Only comfort and medical reminders remain. You can change this any time."
            ) { EmptyView() }
            .accessibilityIdentifier("comfort.pausedBanner")
        }, leading: {
            diaryCard
            ScreenSection("Comfort plan") {
                comfortPlan
            }
        }, trailing: {
            lovedCard
            ScreenSection("Talking with your vet") {
                questions
            }
            linkRows
            Button("End comfort care") {
                confirmsEnd = true
            }
            .buttonStyle(.miagoPlain)
            .accessibilityIdentifier("comfort.end")
        })
        .alert("Add something \(pet.displayName) loves", isPresented: $showsAddLoved) {
            TextField("A place, a food, a game", text: $newLoved)
                .accessibilityIdentifier("comfort.loved.field")
            Button("Add") { addLoved() }
            Button("Cancel", role: .cancel) { newLoved = "" }
        }
        .alert("End comfort care for \(pet.displayName)?", isPresented: $confirmsEnd) {
            Button("End comfort care") {
                JourneyActions.endComfortCare(for: pet, in: context)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Miago returns to everyday care and turns routine reminders back on. The diary is kept.")
        }
    }

    private var petCard: some View {
        VStack(spacing: Space.s8) {
            PetAvatar(pet: pet, size: 88, ring: true)
            Text(JourneyText.nameAndAge(for: pet))
                .font(.mTitle2)
                .foregroundStyle(.mTextPrimary)
                .multilineTextAlignment(.center)
            Text("Taking each day as it comes.")
                .font(.mBody)
                .foregroundStyle(.mTextSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(Space.s20)
        .frame(maxWidth: .infinity)
        .background(Tone.memorial.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("comfort.petCard")
    }

    private var diaryCard: some View {
        let summary = pet.diarySummary(windowDays: JourneyDiary.windowDays)
        let days = pet.diaryDays(windowDays: JourneyDiary.windowDays)
        let hasToday = pet.dayEntry(on: .now) != nil
        return VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Good days and hard days")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s8)
                Text("\(summary.windowDays) days")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            FlowLayout(spacing: Space.s8) {
                ForEach(days) { day in
                    dot(day.entry?.rating)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(DiaryText.sentence(summary)))
            .accessibilityIdentifier("comfort.diary.dots")
            FlowLayout(spacing: Space.s12) {
                legend(.good, count: summary.goodDays)
                legend(.mixed, count: summary.mixedDays)
                legend(.hard, count: summary.hardDays)
            }
            WhyLine(text: String(localized: "Plain counts from your diary, not a score."))
            Button(hasToday ? "Change today’s entry" : "How was today?") {
                router.present(.dayEntry)
            }
            .buttonStyle(.journeyMemorial)
            .accessibilityIdentifier("comfort.dayEntry")
        }
        .miagoCard()
    }

    @ViewBuilder
    private func dot(_ rating: DayRating?) -> some View {
        if let rating {
            Circle().fill(rating.color).frame(width: dotSize, height: dotSize)
        } else {
            Circle().strokeBorder(.mBorderStrong, lineWidth: 1.5).frame(width: dotSize, height: dotSize)
        }
    }

    private func legend(_ rating: DayRating, count: Int) -> some View {
        HStack(spacing: Space.s4) {
            Circle().fill(rating.color).frame(width: 8, height: 8).accessibilityHidden(true)
            Text(verbatim: legendText(rating, count: count))
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("comfort.diary.\(rating.rawValue)")
    }

    private func legendText(_ rating: DayRating, count: Int) -> String {
        switch rating {
        case .good: String(localized: "\(count) good")
        case .mixed: String(localized: "\(count) mixed")
        case .hard: String(localized: "\(count) hard")
        }
    }

    @ViewBuilder private var comfortPlan: some View {
        let doses = ComfortDose.today(for: pet)
        if doses.isEmpty {
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("No comfort medicines for today")
                    .font(.mBodyEmphasized)
                    .foregroundStyle(.mTextPrimary)
                Text("When your vet prescribes something for comfort, add it in Care and mark it as part of comfort care. Today’s doses then appear here.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                Button("Open Care") {
                    router.careSegment = .medical
                    router.selectedTab = .care
                }
                .buttonStyle(.miagoSmall(.medical))
                .accessibilityIdentifier("comfort.openCare")
            }
            .miagoCard()
        } else {
            ViewThatFits(in: .horizontal) {
                RowGroup {
                    ForEach(doses) { dose in
                        doseRow(dose, isWide: true)
                    }
                }
                RowGroup {
                    ForEach(doses) { dose in
                        doseRow(dose, isWide: false)
                    }
                }
            }
        }
    }

    private func doseRow(_ dose: ComfortDose, isWide: Bool) -> some View {
        Group {
            if isWide {
                HStack(spacing: Space.s12) {
                    doseTime(dose).frame(minWidth: 56, alignment: .leading)
                    doseName(dose).fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: Space.s8)
                    doseStatus(dose).fixedSize()
                }
            } else {
                VStack(alignment: .leading, spacing: Space.s8) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Space.s12) {
                            doseTime(dose)
                            Spacer(minLength: Space.s8)
                            doseStatus(dose).fixedSize()
                        }
                        VStack(alignment: .leading, spacing: Space.s8) {
                            doseTime(dose)
                            doseStatus(dose)
                        }
                    }
                    doseName(dose)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("comfort.dose")
    }

    private func doseTime(_ dose: ComfortDose) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: Fmt.time(dose.occurrence.scheduledDate))
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(.mTextPrimary)
            Text("Today")
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private func doseName(_ dose: ComfortDose) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: dose.treatment.name.isEmpty ? dose.treatment.kind.label : dose.treatment.name)
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
            if !dose.treatment.prescriber.isEmpty {
                Text("As prescribed by \(dose.treatment.prescriber)")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            } else if !dose.treatment.doseSummary.isEmpty {
                Text(verbatim: dose.treatment.doseSummary)
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func doseStatus(_ dose: ComfortDose) -> some View {
        switch dose.occurrence.state {
        case .given, .givenLate:
            Chip("Given", tone: .ok)
        case .skipped:
            Chip("Skipped", tone: .neutral)
        case .upcoming, .due, .missed:
            Button("Log dose") {
                router.present(.logDose(treatment: dose.treatment.id, scheduled: dose.occurrence.scheduledDate))
            }
            .buttonStyle(.miagoSmall(.medical))
            .accessibilityIdentifier("comfort.logDose")
        }
    }

    private var lovedCard: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            Text("Things \(pet.displayName) loves")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            ChipStack {
                ForEach(pet.lovedThings, id: \.self) { thing in
                    Menu {
                        Button("Remove", systemImage: "minus.circle", role: .destructive) {
                            removeLoved(thing)
                        }
                    } label: {
                        lovedChip(Text(verbatim: thing), tone: .memorial)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Opens a menu to remove it"))
                    .accessibilityIdentifier("comfort.loved.chip")
                }
                Button {
                    newLoved = ""
                    showsAddLoved = true
                } label: {
                    lovedChip(Text("\(Image(systemName: "plus")) Add"), tone: .neutral)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Add something \(pet.displayName) loves"))
                .accessibilityIdentifier("comfort.loved.add")
            }
        }
        .miagoCard()
    }

    private func lovedChip(_ text: Text, tone: Tone) -> some View {
        text
            .font(.mSubheadlineEmphasized)
            .foregroundStyle(tone == .neutral ? Color.mTextSecondary : Color.mTextPrimary)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Space.s12)
            .padding(.vertical, Space.s4)
            .frame(minHeight: 34)
            .background(tone.background, in: Capsule())
            .contentShape(Capsule().inset(by: -5))
    }

    private func addLoved() {
        let trimmed = newLoved.trimmingCharacters(in: .whitespacesAndNewlines)
        newLoved = ""
        guard !trimmed.isEmpty, !pet.lovedThings.contains(trimmed) else { return }
        pet.lovedThings = pet.lovedThings + [trimmed]
        try? context.save()
    }

    private func removeLoved(_ thing: String) {
        pet.lovedThings = pet.lovedThings.filter { $0 != thing }
        try? context.save()
    }

    private var questions: some View {
        RowGroup {
            ForEach(VetQuestion.all) { item in
                VStack(alignment: .leading, spacing: Space.s8) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            expandedQuestion = expandedQuestion == item.id ? nil : item.id
                        }
                    } label: {
                        HStack(alignment: .top, spacing: Space.s12) {
                            IconTile(systemName: "questionmark.circle", tone: .memorial, size: 34)
                            Text(item.question)
                                .font(.mSubheadlineEmphasized)
                                .foregroundStyle(.mTextPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, Space.s8)
                            Spacer(minLength: Space.s8)
                            Image(systemName: expandedQuestion == item.id ? "chevron.up" : "chevron.down")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.mTextTertiary)
                                .frame(minHeight: 34)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(expandedQuestion == item.id ? Text("Expanded") : Text("Collapsed"))
                    .accessibilityIdentifier("comfort.question.\(item.id)")
                    if expandedQuestion == item.id {
                        VStack(alignment: .leading, spacing: Space.s8) {
                            Text(item.context)
                                .font(.mFootnote)
                                .foregroundStyle(.mTextSecondary)
                            Button(copiedQuestion == item.id ? "Copied" : "Copy the question") {
                                UIPasteboard.general.string = item.question
                                copiedQuestion = item.id
                            }
                            .buttonStyle(.miagoSmall(.memorial))
                            .accessibilityIdentifier("comfort.question.copy")
                        }
                        .padding(.leading, 34 + Space.s12)
                        .padding(.bottom, Space.s4)
                    }
                }
                .padding(.vertical, Space.s8)
                .padding(.horizontal, Space.s16)
            }
        }
    }

    private var linkRows: some View {
        RowGroup {
            Button {
                router.push(.qualityOfLifeTools)
            } label: {
                ListRow("Quality-of-life tools vets use", subtitle: "Links to the published questionnaires", icon: "book.closed.fill", tone: .accent, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("comfort.qualityOfLife")
            Button {
                router.push(.sayingGoodbye)
            } label: {
                ListRow("When the time comes", subtitle: "Read whenever you’re ready", icon: "heart.fill", tone: .accent, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("comfort.sayingGoodbye")
        }
    }
}
