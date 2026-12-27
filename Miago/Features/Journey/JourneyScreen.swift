import MiagoKit
import SwiftData
import SwiftUI

struct JourneyScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context

    var body: some View {
        JourneyPetGate { pet in
            JourneyContent(pet: pet)
                .id(pet.id)
        }
        .navigationTitle("Journey")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    router.present(.addMemory(isLetter: false))
                } label: {
                    Image(systemName: "photo.badge.plus")
                }
                .accessibilityLabel(Text("Add a memory"))
                .accessibilityIdentifier("journey.addMemory")
            }
        }
        #if DEBUG
        .task {
            JourneyDebug.applyIfNeeded(pets: pets, settings: settings, context: context)
        }
        #endif
    }
}

private struct JourneyContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @State private var explained: JourneyStep?

    private var journey: Journey { pet.journey() }
    private var tone: Tone { pet.status == .comfortCare || pet.status == .remembered ? .memorial : .accent }

    var body: some View {
        let journey = journey
        ScreenPages(leading: {
            lead(journey)
        }, trailing: {
            ScreenSection("Life stages") {
                timeline(journey)
                SourceLine(text: StageText.sourceLine(for: pet.species))
                    .padding(.horizontal, Space.s4)
            }
            memoriesSection
        })
    }

    @ViewBuilder
    private func lead(_ journey: Journey) -> some View {
        switch pet.status {
        case .preparing:
            preparingLead
        case .active:
            storyHero(route: .memories)
            stageCard(journey)
            if !pet.welcomeFinished, pet.homeDate != nil, journey.current != .welcomeHome {
                welcomeCard
            }
        case .comfortCare:
            storyHero(route: .memories)
            comfortCard
        case .remembered:
            storyHero(route: .remembrance)
            remembranceCard
        }
    }

    private func storyHero(route: Route) -> some View {
        Button {
            router.push(route)
        } label: {
            HeroCard(
                photo: pet.photo,
                placeholderSymbol: pet.species.symbol,
                title: pet.status == .remembered ? pet.displayName.sentenceCased : pet.storyTitle,
                subtitle: JourneyText.storySubtitle(for: pet)
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint(pet.status == .remembered ? Text("Opens the remembrance page") : Text("Opens all memories"))
        .accessibilityIdentifier("journey.story")
    }

    private var preparingLead: some View {
        let progress = PreparingChecklist.progress(done: pet.preparingDone, species: pet.species)
        return VStack(alignment: .leading, spacing: LayoutMetrics.cardSpacing) {
            HStack {
                Text("Getting ready")
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s8)
                Chip("Now", tone: .accent, icon: "pawprint.fill")
            }
            .padding(.horizontal, Space.s4)
            ProgressRingCard(
                progress: progress,
                title: String(localized: "\(progress.done) of \(progress.total) ready"),
                message: PreparingChecklist.message(progress)
            )
            .accessibilityIdentifier("journey.preparingProgress")
            Button("Open the checklist") {
                router.push(.preparing)
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("journey.openPreparing")
        }
    }

    @ViewBuilder
    private func stageCard(_ journey: Journey) -> some View {
        if journey.current == .welcomeHome {
            statusCard(
                title: String(localized: "Welcome home"),
                text: welcomeDescription(journey),
                primaryTitle: String(localized: "First \(journey.welcomeDaysTotal) days"),
                primaryRoute: .welcomeHome
            )
        } else if let result = journey.lifeStage {
            let step = result.stage.journeyStep
            statusCard(
                title: step.title(for: pet.species),
                text: StageText.currentDescription(species: pet.species, result: result),
                primaryTitle: String(localized: "\(step.title(for: pet.species)) guide"),
                primaryRoute: .stageGuide(step)
            )
        } else {
            VStack(alignment: .leading, spacing: Space.s12) {
                Text("Add a birthday")
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                Text("With \(pet.displayName)’s birthday, or a best guess, Miago can show the life stage and what matters now.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                Button("Pet profile") {
                    router.push(.petProfile)
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("journey.petProfile")
            }
            .miagoCard()
        }
    }

    private func welcomeDescription(_ journey: Journey) -> String {
        let matters = String(localized: "A quiet space, a first vet check and a steady routine matter most.")
        guard let day = journey.welcomeDayNumber else { return matters }
        return String(localized: "Day \(day) of \(journey.welcomeDaysTotal). \(matters)")
    }

    private func statusCard(title: String, text: String, primaryTitle: String, primaryRoute: Route) -> some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s8)
                Chip("Now", tone: .accent, icon: "pawprint.fill")
            }
            Text(text)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) {
                    stageButtons(primaryTitle: primaryTitle, primaryRoute: primaryRoute)
                }
                VStack(spacing: Space.s8) {
                    stageButtons(primaryTitle: primaryTitle, primaryRoute: primaryRoute)
                }
            }
        }
        .miagoCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("journey.stageCard")
    }

    @ViewBuilder
    private func stageButtons(primaryTitle: String, primaryRoute: Route) -> some View {
        Button {
            router.push(primaryRoute)
        } label: {
            Text(primaryTitle).lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.miagoTonal)
        .accessibilityIdentifier("journey.stageGuide")
        Button {
            router.push(.petProfile)
        } label: {
            Text("Pet profile").lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("journey.petProfile")
    }

    private var welcomeCard: some View {
        let isJuvenile = pet.lifeStageResult()?.stage == .juvenile
        let progress = WelcomeChecklist.progress(done: pet.welcomeDone, species: pet.species, isJuvenile: isJuvenile)
        return Button {
            router.push(.welcomeHome)
        } label: {
            HStack(spacing: Space.s12) {
                IconTile(systemName: "house.fill", tone: .accent, size: 40)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("First \(pet.journey().welcomeDaysTotal) days")
                        .font(.mBodyEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    Text("\(progress.done) of \(progress.total) done. Finish whenever you’re ready.")
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .accessibilityHidden(true)
            }
            .miagoCard()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("journey.welcomeCard")
    }

    private var comfortCard: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Comfort care")
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s8)
                HStack(spacing: Space.s4) {
                    Image(systemName: "heart.fill").font(.caption2.weight(.semibold))
                    Text("Now").font(.mCaptionEmphasized)
                }
                .foregroundStyle(Tone.memorial.foreground)
                .padding(.horizontal, Space.s8)
                .padding(.vertical, Space.s4)
                .background(.mCard, in: Capsule())
            }
            Text("Taking each day as it comes. Routine reminders are paused, and the day diary and comfort plan are in one place.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) { comfortButtons }
                VStack(spacing: Space.s8) { comfortButtons }
            }
        }
        .padding(Space.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tone.memorial.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("journey.comfortCard")
    }

    @ViewBuilder private var comfortButtons: some View {
        Button {
            router.push(.comfortCare)
        } label: {
            Text("Comfort care").lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.journeyMemorial)
        .accessibilityIdentifier("journey.openComfortCare")
        Button {
            router.push(.petProfile)
        } label: {
            Text("Pet profile").lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("journey.petProfile")
    }

    private var remembranceCard: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .top, spacing: Space.s12) {
                Image(systemName: "heart.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Tone.memorial.foreground)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text("Remembering \(pet.displayName)")
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(JourneyText.recordsKept(pet.pronouns))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) { remembranceButtons }
                VStack(spacing: Space.s8) { remembranceButtons }
            }
        }
        .padding(Space.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tone.memorial.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("journey.remembranceCard")
    }

    @ViewBuilder private var remembranceButtons: some View {
        Button {
            router.push(.remembrance)
        } label: {
            Text(JourneyText.storySection(pet.pronouns)).lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.journeyMemorial)
        .accessibilityIdentifier("journey.openRemembrance")
        Button {
            router.push(.petProfile)
        } label: {
            Text("Pet profile").lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("journey.petProfile")
    }

    private func timeline(_ journey: Journey) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(journey.steps.enumerated()), id: \.element.id) { index, status in
                TimelineRow(
                    title: JourneyStepKind(status.step).title(for: pet.species),
                    subtitle: subtitle(status, journey: journey),
                    explanation: explained == status.step ? explanation(status.step) : nil,
                    aboutAction: aboutAction(status.step),
                    state: status.state,
                    tone: status.step == .comfortCare || status.step == .remembrance ? .memorial : .accent,
                    isFirst: index == 0,
                    isLast: index == journey.steps.count - 1,
                    lineIsDone: status.state == .done && journey.steps.indices.contains(index + 1) && journey.steps[index + 1].state != .upcoming,
                    opens: destination(status) != nil,
                    identifier: "journey.step.\(status.step.rawValue)"
                ) {
                    open(status)
                }
            }
        }
        .padding(.vertical, Space.s8)
        .padding(.horizontal, Space.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .miagoCardShadow()
    }

    private func subtitle(_ status: JourneyStepStatus, journey: Journey) -> String {
        StageText.timelineSubtitle(
            step: JourneyStepKind(status.step),
            state: status.state,
            species: pet.species,
            petName: pet.displayName,
            pronouns: pet.pronouns,
            result: journey.lifeStage,
            seniorThresholdUnknown: journey.seniorThresholdUnknown,
            homeDate: pet.homeDate,
            welcomeDaysTotal: journey.welcomeDaysTotal
        )
    }

    private func destination(_ status: JourneyStepStatus) -> Route? {
        switch status.step {
        case .preparing: .preparing
        case .welcomeHome: pet.status == .preparing ? nil : .welcomeHome
        case .juvenile: .stageGuide(.juvenile)
        case .adult: .stageGuide(.adult)
        case .senior: .stageGuide(.senior)
        case .comfortCare: pet.status == .comfortCare ? .comfortCare : nil
        case .remembrance: pet.status == .remembered ? .remembrance : nil
        }
    }

    private func explanation(_ step: JourneyStep) -> String? {
        switch step {
        case .comfortCare:
            if pet.status == .remembered {
                return String(localized: "Comfort care was for serious illness and the last stage of life. The diary is kept with \(pet.displayName)’s records.")
            }
            return String(localized: "Comfort care is for serious illness or the last stage of life. It softens the app and pauses routine reminders. It is here if it is ever needed.")
        case .remembrance:
            return String(localized: "A place that keeps a pet’s story, photos and records after they have gone. There is nothing to do here now.")
        case .welcomeHome:
            return String(localized: "A short checklist for the first weeks after your pet arrives.")
        case .preparing, .juvenile, .adult, .senior:
            return nil
        }
    }

    private func aboutAction(_ step: JourneyStep) -> (() -> Void)? {
        guard step == .comfortCare, pet.status == .active, explained == .comfortCare else { return nil }
        return { router.push(.comfortCare) }
    }

    private func open(_ status: JourneyStepStatus) {
        if let route = destination(status) {
            router.push(route)
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                explained = explained == status.step ? nil : status.step
            }
        }
    }

    @ViewBuilder private var memoriesSection: some View {
        let photos = pet.photoMemories
        if pet.status != .preparing {
            ScreenSection("Memories") {
                Button("See all") {
                    router.push(.memories)
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityIdentifier("journey.seeAllMemories")
            } content: {
                if photos.isEmpty {
                    Button {
                        router.present(.addMemory(isLetter: false))
                    } label: {
                        HStack(spacing: Space.s12) {
                            IconTile(systemName: "photo.on.rectangle.angled", tone: tone, size: 40)
                            VStack(alignment: .leading, spacing: Space.s2) {
                                Text("Their story starts here")
                                    .font(.mBodyEmphasized)
                                    .foregroundStyle(.mTextPrimary)
                                Text("Add a first photo.")
                                    .font(.mFootnote)
                                    .foregroundStyle(.mTextSecondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .miagoCard()
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("journey.firstMemory")
                } else {
                    MemoryStrip(memories: photos) {
                        router.push(.memories)
                    }
                    .accessibilityIdentifier("journey.memoryStrip")
                }
            }
        }
    }
}

private struct TimelineRow: View {
    let title: String
    let subtitle: String
    var explanation: String?
    var aboutAction: (() -> Void)?
    let state: JourneyStepState
    var tone: Tone
    var isFirst: Bool
    var isLast: Bool
    var lineIsDone: Bool
    var opens: Bool
    var identifier: String
    var action: () -> Void
    @ScaledMetric(relativeTo: .headline) private var marker: CGFloat = 20

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: action) {
                HStack(alignment: .top, spacing: Space.s12) {
                    markerView
                        .frame(width: marker, height: marker)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                            Text(title)
                                .font(.mHeadline)
                                .foregroundStyle(state == .upcoming ? Color.mTextSecondary : Color.mTextPrimary)
                            if state == .now {
                                Chip("Now", tone: tone)
                            }
                        }
                        Text(subtitle)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44, alignment: .top)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityValue(stateText)
            .accessibilityHint(opens ? Text("Opens this stage") : Text("Explains this stage"))
            .accessibilityIdentifier(identifier)
            if let explanation {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(explanation)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                        .accessibilityIdentifier("\(identifier).explanation")
                    if let aboutAction {
                        Button("About comfort care", action: aboutAction)
                            .font(.mFootnoteEmphasized)
                            .foregroundStyle(Tone.memorial.foreground)
                            .buttonStyle(.plain)
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("journey.aboutComfortCare")
                    }
                }
                .padding(.leading, marker + Space.s12)
                .padding(.top, Space.s4)
                .transition(.opacity)
            }
        }
        .padding(.vertical, Space.s8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topLeading) {
            if !isLast {
                Rectangle()
                    .fill(lineIsDone ? Tone.ok.foreground : Color.mBorderStrong)
                    .frame(width: 2)
                    .padding(.leading, marker / 2 - 1)
                    .padding(.top, Space.s8 + marker + 3)
                    .padding(.bottom, -Space.s8 + 1)
            }
        }
    }

    private var stateText: Text {
        switch state {
        case .done: Text("Done")
        case .now: Text("Now")
        case .upcoming: Text("Later")
        }
    }

    @ViewBuilder private var markerView: some View {
        switch state {
        case .done:
            ZStack {
                Circle().fill(Tone.ok.foreground)
                Image(systemName: "checkmark")
                    .font(.system(size: marker * 0.5, weight: .bold))
                    .foregroundStyle(.mOnAccent)
            }
        case .now:
            ZStack {
                Circle().fill(tone.foreground)
                Circle().fill(Color.mCard).padding(marker * 0.3)
            }
        case .upcoming:
            Circle()
                .strokeBorder(.mBorderStrong, lineWidth: 2)
                .background(Circle().fill(Color.mCard))
        }
    }
}
