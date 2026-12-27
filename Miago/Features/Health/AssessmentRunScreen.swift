import MiagoKit
import SwiftData
import SwiftUI

enum AssessmentStage: Int, CaseIterable, Identifiable, Sendable {
    case weight
    case food
    case treatments
    case symptoms

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .weight: String(localized: "Weight and body condition")
        case .food: String(localized: "Food and treats")
        case .treatments: String(localized: "Treatments and vaccines")
        case .symptoms: String(localized: "Recent symptoms")
        }
    }

    func input(from full: AssessmentInput) -> AssessmentInput {
        var partial = AssessmentInput(profile: full.profile, weights: full.weights, bodyCondition: full.bodyCondition)
        if self == .weight { return partial }
        partial.snackDays = full.snackDays
        partial.appetiteLogs = full.appetiteLogs
        partial.waterLogs = full.waterLogs
        if self == .food { return partial }
        partial.treatments = full.treatments
        partial.vaccineRecords = full.vaccineRecords
        if self == .treatments { return partial }
        return full
    }
}

enum AssessmentRunner {
    static let minimumStageMilliseconds = 280

    static func audience(for pet: Pet) -> String {
        switch (pet.lifeStageResult()?.stage, pet.species) {
        case (.juvenile?, .cat): String(localized: "a kitten")
        case (.juvenile?, .dog): String(localized: "a puppy")
        case (.youngAdult?, .cat), (.matureAdult?, .cat): String(localized: "an adult cat")
        case (.youngAdult?, .dog), (.matureAdult?, .dog): String(localized: "an adult dog")
        case (.senior?, .cat): String(localized: "a senior cat")
        case (.senior?, .dog): String(localized: "a senior dog")
        case (nil, .cat): String(localized: "a cat")
        case (nil, .dog): String(localized: "a dog")
        }
    }

    static func compute(stage: AssessmentStage, full: AssessmentInput, now: Date, calendar: Calendar) async -> AssessmentReport {
        let partial = stage.input(from: full)
        return await Task.detached(priority: .userInitiated) {
            HealthAssessment.run(input: partial, now: now, calendar: calendar)
        }.value
    }

    @discardableResult
    static func store(_ report: AssessmentReport, for pet: Pet, in context: ModelContext) throws -> AssessmentRecord {
        let record = AssessmentRecord(
            date: report.date,
            payload: try report.encoded(),
            watchCount: report.counts.watch + report.counts.urgent,
            onTrackCount: report.counts.onTrack,
            missingCount: report.counts.notEnoughData
        )
        record.pet = pet
        context.insert(record)
        CareActions.saved(context)
        return record
    }
}

struct AssessmentRunScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                AssessmentRunContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Health check")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct AssessmentRunContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var completed: Set<AssessmentStage> = []
    @State private var running: AssessmentStage?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            VStack(spacing: Space.s12) {
                PetAvatar(pet: pet, size: verticalSizeClass == .compact ? 64 : 104, ring: true)
                    .padding(Space.s4)
                    .background(Color.mAccentSubtle, in: Circle())
                Text("Checking \(pet.name)’s records")
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("Comparing what you’ve logged with published veterinary guidance for \(AssessmentRunner.audience(for: pet)).")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, verticalSizeClass == .compact ? 0 : Space.s16)
            if failed {
                Banner.View(
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill",
                    title: "The check didn’t finish",
                    message: "Nothing was saved or lost. Try again."
                ) {
                    Button("Try again") {
                        failed = false
                        completed = []
                        attempt += 1
                    }
                    .buttonStyle(BannerActionButtonStyle())
                }
            }
            RowGroup {
                ForEach(AssessmentStage.allCases) { stage in
                    stageRow(stage)
                }
            }
            Text("Runs on this iPhone. Nothing is uploaded.")
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .bottomActions {
            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.miagoSecondary)
            .accessibilityIdentifier("assessment.cancel")
        }
        .task(id: attempt) {
            await run()
        }
    }

    private func stageRow(_ stage: AssessmentStage) -> some View {
        let isDone = completed.contains(stage)
        let isRunning = running == stage && !isDone
        return HStack(spacing: Space.s12) {
            ZStack {
                if isDone {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Tone.ok.foreground)
                } else if isRunning {
                    ProgressView()
                        .tint(.mAccent)
                } else {
                    Circle()
                        .strokeBorder(.mBorderStrong, lineWidth: 2)
                        .frame(width: 20, height: 20)
                }
            }
            .frame(width: 24, height: 24)
            .accessibilityHidden(true)
            Text(verbatim: stage.title)
                .font(.mBody)
                .foregroundStyle(isDone || isRunning ? Color.mTextPrimary : Color.mTextSecondary)
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isDone ? Text("Done") : (isRunning ? Text("Checking") : Text("Waiting")))
        .accessibilityIdentifier("assessment.stage.\(stage.rawValue)")
    }

    private func run() async {
        let full = pet.assessmentInput()
        let now = Date.now
        let calendar = Calendar.current
        var latest: AssessmentReport?
        for stage in AssessmentStage.allCases {
            running = stage
            async let pause: Void? = try? Task.sleep(for: .milliseconds(HealthDebug.stageMilliseconds))
            let report = await AssessmentRunner.compute(stage: stage, full: full, now: now, calendar: calendar)
            _ = await pause
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.2)) {
                _ = completed.insert(stage)
            }
            latest = report
        }
        running = nil
        try? await Task.sleep(for: .milliseconds(250))
        if Task.isCancelled { return }
        guard let latest, let record = try? AssessmentRunner.store(latest, for: pet, in: context) else {
            failed = true
            return
        }
        HealthNavigation.replaceTop(of: router, with: .assessmentResult(record.id))
    }
}
