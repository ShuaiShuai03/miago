import MiagoKit
import SwiftData
import SwiftUI

struct WelcomeHomeScreen: View {
    var body: some View {
        JourneyPetGate { pet in
            WelcomeHomeContent(pet: pet)
                .id(pet.id)
        }
        .navigationTitle("First \(LifeStages.welcomeHomeDays) days")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

enum WelcomeHomeText {
    static func dayNumber(homeDate: Date, welcomeDayNumber: Int?, now: Date = .now, calendar: Calendar = .current) -> Int {
        if let welcomeDayNumber { return welcomeDayNumber }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: homeDate), to: calendar.startOfDay(for: now)).day ?? 0
        return max(days, 0) + 1
    }

    static func detail(homeDate: Date?, welcomeDayNumber: Int?, isFinished: Bool, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let homeDate else { return String(localized: "Add the day they came home in the profile") }
        let day = Fmt.day(homeDate)
        if isFinished { return String(localized: "Came home \(day)") }
        let number = dayNumber(homeDate: homeDate, welcomeDayNumber: welcomeDayNumber, now: now, calendar: calendar)
        return String(localized: "Came home \(day) · day \(number)")
    }
}

private struct WelcomeHomeContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var routinesAdded = false

    private var isJuvenile: Bool { pet.lifeStageResult()?.stage == .juvenile }

    private var groups: [ChecklistGroup] {
        let plan = Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: .now, calendar: .current)
        return WelcomeChecklist.groups(
            species: pet.species,
            isJuvenile: isJuvenile,
            petName: pet.displayName,
            clinic: pet.vetClinic,
            vaccineDetail: isJuvenile ? StageGuideText.finalVaccineDetail(plan: plan) : nil
        )
    }

    private var nextStageLabel: String {
        pet.lifeStageLabel() ?? String(localized: "everyday care")
    }

    var body: some View {
        let groups = groups
        let journey = pet.journey()
        let progress = ChecklistProgress(groups: groups, done: pet.welcomeDone)
        if pet.status == .preparing {
            ScreenScroll {
                EmptyStateView(
                    icon: "house.fill",
                    title: "For when they are home",
                    message: "The checklist for the first weeks opens once your pet has arrived."
                ) {
                    Button("Open the preparing checklist") {
                        router.push(.preparing)
                    }
                    .buttonStyle(.miago(.tonal, fullWidth: false))
                }
            }
        } else {
            ScreenPages(header: {
                PetContextRow(
                    pet: pet,
                    detail: WelcomeHomeText.detail(homeDate: pet.homeDate, welcomeDayNumber: journey.welcomeDayNumber, isFinished: pet.welcomeFinished)
                ) {
                    router.present(.petSwitcher)
                }
                .accessibilityIdentifier("welcome.pet")
            }, leading: {
                ProgressRingCard(
                    progress: progress,
                    title: String(localized: "\(progress.done) of \(progress.total) done"),
                    message: pet.welcomeFinished ? String(localized: "The first \(LifeStages.welcomeHomeDays) days are finished. You can still tick things off here.") : WelcomeChecklist.message(progress)
                )
                .accessibilityIdentifier("welcome.progress")
                if let first = groups.first {
                    group(first)
                }
            }, trailing: {
                ForEach(groups.dropFirst()) { item in
                    group(item)
                }
            })
            .modifier(FinishBar(isShown: !pet.welcomeFinished && pet.status == .active, title: String(localized: "Finish and move to \(nextStageLabel)")) {
                JourneyActions.finishWelcome(for: pet, in: context)
                dismiss()
            })
        }
    }

    private func group(_ group: ChecklistGroup) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(LocalizedStringKey(group.title))
            RowGroup {
                ForEach(group.items) { item in
                    row(item)
                }
            }
        }
    }

    private func row(_ item: ChecklistItem) -> some View {
        let isOn = pet.welcomeDone.contains(item.id)
        return CheckRow(title: item.title, detail: detail(item), isOn: isOn, identifier: "welcome.item.\(item.id)") {
            JourneyActions.toggleWelcome(item.id, for: pet, in: context)
        } accessory: {
            if !isOn, pet.status == .active, let action = item.action, let title = actionTitle(action) {
                Button(title) {
                    perform(action, item: item)
                }
                .buttonStyle(.miagoSmall(action == .vaccinePlan ? .medical : .accent))
                .padding(.bottom, Space.s4)
                .accessibilityIdentifier("welcome.action.\(item.id)")
            }
        }
    }

    private func detail(_ item: ChecklistItem) -> String? {
        if item.action == .suggestRoutines, routinesAdded {
            return String(localized: "Reminders added. You can change them in Care.")
        }
        if item.id == "firstWeighIn", let first = (pet.weights ?? []).min(by: { $0.date < $1.date }) {
            return String(localized: "First weight logged \(Fmt.day(first.date)).")
        }
        return item.detail
    }

    private func actionTitle(_ action: ChecklistAction) -> String? {
        switch action {
        case .vaccinePlan: String(localized: "Open the vaccine plan")
        case .logWeight: String(localized: "Log a weight")
        case .suggestRoutines: pet.missingSuggestedRoutines().isEmpty ? nil : String(localized: "Add suggested reminders")
        case .foodsToAvoid: String(localized: "See the list with sources")
        }
    }

    private func perform(_ action: ChecklistAction, item: ChecklistItem) {
        switch action {
        case .vaccinePlan:
            router.open(.vaccinePlan, in: .care)
        case .logWeight:
            router.present(.logWeight)
        case .suggestRoutines:
            CareActions.addSuggestedRoutines(to: pet, in: context)
            routinesAdded = true
            JourneyActions.markWelcome(item.id, for: pet, in: context)
        case .foodsToAvoid:
            router.open(.foodsToAvoid, in: .care)
        }
    }
}

private struct FinishBar: ViewModifier {
    let isShown: Bool
    let title: String
    let action: () -> Void

    func body(content: Content) -> some View {
        if isShown {
            content.bottomActions {
                Button(action: action) {
                    Text(title)
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("welcome.finish")
            }
        } else {
            content
        }
    }
}
