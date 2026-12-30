import MiagoKit
import SwiftData
import SwiftUI

struct CareScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                CareContent(pet: pet)
            } else {
                ScreenScroll {
                    EmptyStateView(title: "No pet yet", message: "Add a pet to plan their care here.") {
                        Button("Add a pet") {
                            router.present(.addPet(preparing: false))
                        }
                        .buttonStyle(.miago(.primary, fullWidth: false))
                    }
                }
            }
        }
        .navigationTitle("Care")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct CareContent: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var permission = NotificationPermission()
    @Namespace private var actionNamespace

    private var isPreparing: Bool { pet.status == .preparing }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            content(now: .now)
        }
        .toolbar {
            if canAdd {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        add()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(addLabel)
                    .accessibilityIdentifier("care.add")
                }
            }
        }
        .task { await permission.refresh() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await permission.refresh() }
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let medical = medicalSections(now: now)
        ScreenPages(header: {
            header
        }, leading: {
            if isPreparing {
                EmptyStateView(
                    icon: "calendar",
                    title: "Care starts when \(pet.name) comes home",
                    message: "Treatments, snacks and reminders are planned here once \(pet.name) has arrived."
                )
            } else {
                switch router.careSegment {
                case .medical:
                    if medical.hasTreatments {
                        CareMedicalLeading(pet: pet, sections: medical, permission: permission.state, now: now) {
                            Task { await permission.request(settings: settings) }
                        }
                    } else {
                        CareMedicalEmpty(pet: pet)
                    }
                case .snacks:
                    CareSnacksLeading(pet: pet, summary: pet.careSnackSummary(now: now), now: now)
                case .routine:
                    CareRoutineLeading(pet: pet, now: now)
                }
            }
        }, trailing: {
            if !isPreparing {
                switch router.careSegment {
                case .medical:
                    if medical.hasTreatments {
                        CareMedicalTrailing(pet: pet, sections: medical, now: now)
                    }
                case .snacks:
                    CareSnacksTrailing(pet: pet)
                case .routine:
                    CareRoutineTrailing(pet: pet)
                }
            }
        })
        .careBottomActions(showsBottomAction(medical)) {
            bottomAction
                .glassEffectID("care.action", in: actionNamespace)
        }
    }

    private var header: some View {
        @Bindable var router = router
        return VStack(alignment: .leading, spacing: Space.s12) {
            PetContextRow(pet: pet, detail: pet.contextLine(settings: settings)) {
                router.present(.petSwitcher)
            }
            .accessibilityIdentifier("care.pet")
            MiagoSegmented(
                options: [(.medical, "Medical"), (.snacks, "Snacks"), (.routine, "Routine")],
                selection: $router.careSegment
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Care section"))
            .accessibilityIdentifier("care.segment")
        }
    }

    private func medicalSections(now: Date) -> CareMedicalSections {
        let treatments = (pet.treatments ?? []).filter { !$0.isDeleted }
        let courses = treatments.sorted { $0.createdAt < $1.createdAt }.map(\.careCourse)
        let readOnly = pet.isCareReadOnly
        let steps = readOnly ? [] : Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: now, calendar: .current).steps
        return CareMedical.sections(
            courses: courses,
            vaccineSteps: steps,
            includesSchedule: !readOnly,
            recentLimit: readOnly ? 20 : CareMedical.recentLimit,
            now: now,
            calendar: .current
        )
    }

    private var canAdd: Bool {
        switch pet.status {
        case .active: true
        case .comfortCare: router.careSegment != .routine
        case .preparing, .remembered: false
        }
    }

    private func showsBottomAction(_ medical: CareMedicalSections) -> Bool {
        guard canAdd else { return false }
        return router.careSegment != .medical || medical.hasTreatments
    }

    private var addLabel: Text {
        switch router.careSegment {
        case .medical: Text("Add treatment")
        case .snacks: Text("Log a snack")
        case .routine: Text("Add a reminder")
        }
    }

    private func add() {
        switch router.careSegment {
        case .medical: router.present(.addTreatment(nil))
        case .snacks: router.present(.addSnack(planItem: nil))
        case .routine: router.present(.editRoutine(nil))
        }
    }

    @ViewBuilder private var bottomAction: some View {
        switch router.careSegment {
        case .medical:
            Button {
                add()
            } label: {
                Label("Add treatment", systemImage: "plus")
            }
            .buttonStyle(.miagoMedical)
            .accessibilityIdentifier("care.addTreatment")
        case .snacks:
            Button {
                add()
            } label: {
                Label("Log a snack", systemImage: "plus")
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("care.logSnack")
        case .routine:
            Button {
                add()
            } label: {
                Label("Add a reminder", systemImage: "plus")
            }
            .buttonStyle(.miagoTonal)
            .accessibilityIdentifier("care.addReminder")
        }
    }
}
