import Foundation
import MiagoKit

struct GuidePoint: Identifiable, Hashable, Sendable {
    let id: String
    let icon: String
    let title: String
    let detail: String
}

enum GuideActionKind: Hashable, Sendable {
    case seniorCheckIn
    case vaccinePlan
    case logWeight
    case suggestRoutines
    case manual
}

struct GuideAction: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    var detail: String?
    let kind: GuideActionKind
}

struct StageGuide: Sendable {
    let step: JourneyStepKind
    let species: Species
    let stage: LifeStage
    let navigationTitle: String
    let easyToMiss: [GuidePoint]
    let easyToMissSource: ReferenceID?
    let actions: [GuideAction]

    static func isAvailable(for step: JourneyStepKind) -> Bool {
        !step.lifeStages.isEmpty
    }

    static func make(step: JourneyStepKind, species: Species, currentStage: LifeStage?, petName: String, now: Date = .now, calendar: Calendar = .current) -> StageGuide? {
        guard let first = step.lifeStages.first else { return nil }
        let stage = currentStage.flatMap { step.lifeStages.contains($0) ? $0 : nil } ?? first
        let exam = LifeStages.wellnessExam(species: species, stage: stage)
        let weighIn = ReminderEngine.suggestedRoutines(profile: PetProfile(species: species), now: now, calendar: calendar).first { $0.kind == .weighIn }
        let weighTitle = weighIn.map { String(localized: "Weigh \($0.frequency.label.lowercased())") } ?? String(localized: "Regular weigh-ins")
        switch step {
        case .juvenile:
            return StageGuide(
                step: step,
                species: species,
                stage: stage,
                navigationTitle: species == .dog ? String(localized: "Puppyhood") : String(localized: "Kittenhood"),
                easyToMiss: [
                    GuidePoint(
                        id: "vaccineTiming",
                        icon: "syringe.fill",
                        title: String(localized: "The vaccine series has a timetable"),
                        detail: String(localized: "Doses come a few weeks apart. The vaccine plan shows what is next.")
                    ),
                    GuidePoint(
                        id: "earlyExperiences",
                        icon: "sparkles",
                        title: String(localized: "Early experiences shape confidence"),
                        detail: String(localized: "Short, gentle introductions to people, sounds and handling help. Ask your vet what is safe before the vaccine series is finished.")
                    ),
                    GuidePoint(
                        id: "fastGrowth",
                        icon: "chart.line.uptrend.xyaxis",
                        title: String(localized: "Growth is fast"),
                        detail: String(localized: "Weight changes week by week, so it is worth checking food amounts with your vet as \(petName) grows.")
                    )
                ],
                easyToMissSource: nil,
                actions: [
                    GuideAction(id: "vaccinePlan", title: String(localized: "Follow the vaccine plan"), kind: .vaccinePlan),
                    GuideAction(
                        id: "vetVisits",
                        title: exam.followsVaccineSeries ? String(localized: "Vet visits follow the vaccine series") : StageText.examPhrase(exam).sentenceCased,
                        detail: String(localized: "Each visit is a chance to ask about food, teeth and neutering."),
                        kind: .manual
                    ),
                    GuideAction(id: "weighIn", title: weighTitle, detail: String(localized: "A log shows steady growth better than memory."), kind: .logWeight),
                    GuideAction(
                        id: "socialisation",
                        title: String(localized: "Gentle socialisation"),
                        detail: species == .dog
                            ? String(localized: "New people, places and calm dogs, a little at a time.")
                            : String(localized: "Handling, carriers and visitors, a little at a time."),
                        kind: .manual
                    ),
                    GuideAction(id: "routines", title: String(localized: "Set the daily care routine"), kind: .suggestRoutines)
                ]
            )
        case .adult:
            return StageGuide(
                step: step,
                species: species,
                stage: stage,
                navigationTitle: String(localized: "Adult years"),
                easyToMiss: [
                    GuidePoint(
                        id: "slowWeightGain",
                        icon: "scalemass.fill",
                        title: String(localized: "Weight creeps up slowly"),
                        detail: String(localized: "A little each month is hard to see by eye. A regular weigh-in shows it early.")
                    ),
                    GuidePoint(
                        id: "teeth",
                        icon: "mouth.fill",
                        title: String(localized: "Teeth and gums"),
                        detail: String(localized: "Bad breath or red gums are worth mentioning at the next check-up.")
                    ),
                    GuidePoint(
                        id: "boredom",
                        icon: species == .dog ? "figure.walk" : "figure.play",
                        title: species == .dog ? String(localized: "Walks and things to think about") : String(localized: "Play is exercise"),
                        detail: species == .dog
                            ? String(localized: "Daily walks and a little training or sniffing time keep an adult dog settled.")
                            : String(localized: "Indoor cats rely on play for exercise. Short sessions every day help.")
                    )
                ],
                easyToMissSource: nil,
                actions: [
                    GuideAction(
                        id: "checkUp",
                        title: StageText.examPhrase(exam).sentenceCased,
                        detail: String(localized: "Bring your log. It shows change better than memory."),
                        kind: .manual
                    ),
                    GuideAction(id: "weighIn", title: weighTitle, kind: .logWeight),
                    GuideAction(
                        id: "vaccinePlan",
                        title: String(localized: "Keep vaccines up to date"),
                        detail: String(localized: "The vaccine plan shows what is next and what to ask your vet."),
                        kind: .vaccinePlan
                    ),
                    GuideAction(id: "routines", title: String(localized: "Set the daily care routine"), kind: .suggestRoutines)
                ]
            )
        case .senior:
            let questions = ComfortCare.seniorCheckInGroups(for: species).reduce(0) { $0 + $1.items.count }
            return StageGuide(
                step: step,
                species: species,
                stage: stage,
                navigationTitle: String(localized: "Senior years"),
                easyToMiss: [
                    GuidePoint(
                        id: "slowingDown",
                        icon: "figure.walk",
                        title: String(localized: "Slowing down can be pain"),
                        detail: String(localized: "Stiffness on stairs or after rest is worth a vet visit, not just “getting old”.")
                    ),
                    GuidePoint(
                        id: "sleepAwareness",
                        icon: "moon.zzz.fill",
                        title: String(localized: "Changes in sleep or awareness"),
                        detail: species == .dog
                            ? String(localized: "Restless nights, seeming lost, or new accidents indoors.")
                            : String(localized: "Restless nights, seeming lost, or accidents outside the litter box.")
                    ),
                    GuidePoint(
                        id: "thirstAppetiteWeight",
                        icon: "drop.fill",
                        title: String(localized: "Thirst, appetite and weight"),
                        detail: String(localized: "Small shifts over weeks are easier to see in a log.")
                    )
                ],
                easyToMissSource: .aahaSeniorPetHandout,
                actions: [
                    GuideAction(
                        id: "seniorCheckIn",
                        title: String(localized: "Monthly senior check-in"),
                        detail: String(localized: "\(questions) things to look for in movement, sleep and appetite."),
                        kind: .seniorCheckIn
                    ),
                    GuideAction(id: "weighIn", title: weighTitle, kind: .logWeight),
                    GuideAction(
                        id: "checkUp",
                        title: StageText.examPhrase(exam).sentenceCased,
                        detail: String(localized: "Ask your vet how often to visit now. Bring your log. It shows change better than memory."),
                        kind: .manual
                    ),
                    GuideAction(
                        id: "easierHome",
                        title: String(localized: "Make home easier"),
                        detail: species == .dog
                            ? String(localized: "Non-slip rugs, a lower bed, shorter walks more often.")
                            : String(localized: "A low-sided litter box, steps up to favourite spots, food and water on one level."),
                        kind: .manual
                    )
                ]
            )
        case .preparing, .welcomeHome, .comfortCare, .remembrance:
            return nil
        }
    }

    func storageID(_ action: GuideAction) -> String {
        "guide.\(step.rawValue).\(action.id)"
    }
}

enum StageGuideText {
    static func heroTitle(step: JourneyStepKind, species: Species, petName: String) -> String {
        switch step {
        case .juvenile:
            species == .dog ? String(localized: "\(petName)’s puppyhood") : String(localized: "\(petName)’s kittenhood")
        case .adult:
            String(localized: "\(petName)’s adult years")
        case .senior:
            String(localized: "\(petName)’s senior years")
        case .preparing, .welcomeHome, .comfortCare, .remembrance:
            petName
        }
    }

    static func whyTitle(step: JourneyStepKind, species: Species, isCurrent: Bool) -> String {
        guard isCurrent else { return String(localized: "About this stage") }
        switch step {
        case .juvenile:
            return species == .dog ? String(localized: "Why puppy now") : String(localized: "Why kitten now")
        case .adult:
            return String(localized: "Why adult now")
        case .senior:
            return String(localized: "Why senior now")
        case .preparing, .welcomeHome, .comfortCare, .remembrance:
            return String(localized: "About this stage")
        }
    }

    static func why(step: JourneyStepKind, species: Species, petName: String, breedName: String?, result: LifeStageResult?, seniorThresholdUnknown: Bool) -> [String] {
        var lines: [String] = []
        switch (species, step) {
        case (.cat, .juvenile):
            let end = StageText.bandStart(.cat, .youngAdult) ?? ""
            lines.append(String(localized: "Cats are counted as kittens from birth to \(end)."))
        case (.cat, .adult):
            let start = StageText.bandStart(.cat, .youngAdult) ?? ""
            let mature = StageText.bandStart(.cat, .matureAdult) ?? ""
            lines.append(String(localized: "Cats are counted as adults from \(start): young adults first, then mature adults from \(mature) until their \(ordinal(LifeStages.catSeniorAfterYears)) birthday."))
        case (.cat, .senior):
            lines.append(String(localized: "Cats are counted as senior after their \(ordinal(LifeStages.catSeniorAfterYears)) birthday."))
            if let date = result?.seniorStartDate, result?.stage != .senior {
                lines.append(String(localized: "For \(petName) that is from \(date.formatted(.dateTime.month(.wide).year().locale(LanguageSwitch.locale)))."))
            }
        case (.dog, .juvenile):
            let end = StageText.bandStart(.dog, .youngAdult) ?? ""
            lines.append(String(localized: "Dogs are counted as puppies until fast growth ends, at about \(end). Miago uses \(StageText.age(months: LifeStages.dogPuppyEndsMonthsHigh))."))
        case (.dog, .adult):
            let start = StageText.bandStart(.dog, .youngAdult) ?? ""
            let mature = StageText.bandStart(.dog, .matureAdult) ?? ""
            lines.append(String(localized: "Dogs are counted as adults from about \(start): young adults first, then mature adults from about \(mature)."))
        case (.dog, .senior):
            lines.append(String(localized: "Dogs are counted as senior in \(StageText.lifespanShare(StageText.dogSeniorShare)), which depends on breed and size."))
            if let result, !seniorThresholdUnknown, case .shareOfExpectedLifespan(let expectedYears, _) = result.seniorBasis, let starts = result.seniorStartsAtYears {
                let breed = breedName ?? String(localized: "this breed")
                lines.append(String(localized: "For \(breed), with a typical lifespan of about \(StageText.approximateYears(expectedYears)), that is from about \(StageText.approximateYears(starts))."))
            } else {
                lines.append(String(localized: "Miago is not sure of \(petName)’s breed, so it will not guess an age. Confirm the breed in the profile, or ask your vet when to start senior care."))
            }
        case (_, .preparing), (_, .welcomeHome), (_, .comfortCare), (_, .remembrance):
            break
        }
        if let result, result.isInTransitionWindow, step.lifeStages.contains(result.stage) {
            lines.append(String(localized: "\(petName) is at an age where one stage is turning into the next. The exact point differs from dog to dog."))
        }
        return lines
    }

    static func ordinal(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func vaccineDetail(plan: VaccinePlan, species: Species) -> String? {
        let series = plan.steps.filter { $0.kind == .coreSeriesDose }
        guard !series.isEmpty else { return nil }
        guard let next = series.first(where: { $0.state != .done }) else {
            return String(localized: "Every dose in the first series is logged.")
        }
        return stateText(next)
    }

    static func finalVaccineDetail(plan: VaccinePlan) -> String? {
        guard let last = plan.steps.last(where: { $0.kind == .coreSeriesDose }) else { return nil }
        return stateText(last)
    }

    static func stateText(_ step: VaccineStep) -> String {
        switch step.state {
        case .done:
            if let given = step.givenDate { return String(localized: "Given \(Fmt.day(given)).") }
            return String(localized: "Given.")
        case .dueNow:
            return String(localized: "Next dose is due now.")
        case .upcoming:
            if let window = step.dueWindow { return String(localized: "Next dose from \(Fmt.day(window.earliest)).") }
            return String(localized: "Next dose is coming up.")
        case .overdue:
            return String(localized: "The next dose is past its window. Ask your vet how to continue.")
        case .askVet:
            return String(localized: "Ask your vet about timing.")
        }
    }
}
