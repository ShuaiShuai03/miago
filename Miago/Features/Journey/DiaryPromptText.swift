import Foundation
import MiagoKit

struct DiaryInvitation: Equatable {
    var question: String
    var openings: [String]
}

enum DiaryPromptText {
    static func invitation(_ prompt: DiaryPrompt, pet: Pet) -> DiaryInvitation {
        let name = pet.displayName
        let start = name.sentenceCased
        func make(_ question: String, _ openings: String...) -> DiaryInvitation {
            DiaryInvitation(question: question, openings: openings)
        }
        switch prompt {
        case .birthday(let years):
            return make(
                String(localized: "\(start) turns \(years) today. How are you celebrating?"),
                String(localized: "Today we celebrated by "), String(localized: "One thing I love about \(name) is ")
            )
        case .homeAnniversary(let years):
            return make(
                String(localized: "\(years) years ago today, \(name) came home. What do you remember of that day?"),
                String(localized: "The first thing \(name) did was "), String(localized: "Since then, ")
            )
        case .firstDaysHome(let day):
            return make(
                String(localized: "Day \(day) at home with \(name). What was new today?"),
                String(localized: "For the first time, \(name) "), String(localized: "I was surprised that ")
            )
        case .afterVet:
            return make(
                String(localized: "\(start) has just been to the vet. How did it go?"),
                String(localized: "At the vet, \(name) "), String(localized: "Back home, ")
            )
        case .feelingBetter:
            return make(
                String(localized: "How is \(name) feeling today compared with the last few days?"),
                String(localized: "Today \(name) seems "), String(localized: "A good sign was ")
            )
        case .afterActivity(let kind):
            return activity(kind, name: name, start: start)
        case .afterSnack:
            return make(
                String(localized: "\(start) had a treat today. What was the reaction?"),
                String(localized: "As soon as the packet opened, "), String(localized: "\(start)’s face said ")
            )
        case .afterWeighing:
            return make(
                String(localized: "You weighed \(name) today. Was it easy, or a small comedy?"),
                String(localized: "On the scale, \(name) "), String(localized: "It took ")
            )
        case .firstEntry:
            return make(
                String(localized: "This is the first page of \(name)’s diary. What are you like together?"),
                String(localized: "\(start) is the kind of pet who "), String(localized: "We met ")
            )
        case .welcomeBack(let days):
            return make(
                String(localized: "It has been \(days) days since the last page. What has \(name) been up to?"),
                String(localized: "Lately, \(name) "), String(localized: "The biggest change is ")
            )
        case .madeYouSmile:
            return make(
                String(localized: "What did \(name) do today that made you smile?"),
                String(localized: "I had to laugh when "), String(localized: "Today \(name) ")
            )
        case .favouriteSpot:
            return make(
                String(localized: "Where did \(name) spend most of today?"),
                String(localized: "\(start)’s spot today was "), String(localized: "I found \(name) ")
            )
        case .soundOfTheDay:
            return make(
                String(localized: "What sound did \(name) make today, and what did it mean?"),
                String(localized: "It sounded like "), String(localized: "I think it meant ")
            )
        case .greetingYou:
            return make(
                String(localized: "How did \(name) greet you today?"),
                String(localized: "When I opened the door, "), String(localized: "First thing this morning, ")
            )
        case .somethingNew:
            return make(
                String(localized: "Did \(name) do anything for the first time today?"),
                String(localized: "I had never seen \(name) "), String(localized: "Something new: ")
            )
        case .softestMoment:
            return make(
                String(localized: "What was the softest moment with \(name) today?"),
                String(localized: "For a while, we just "), String(localized: "\(start) came over and ")
            )
        case .mischief:
            return make(
                String(localized: "Any mischief from \(name) today?"),
                String(localized: "The evidence was "), String(localized: "\(start) looked innocent, but ")
            )
        case .windowOrWalk:
            return pet.species == .cat
                ? make(
                    String(localized: "What did \(name) watch from the window today?"),
                    String(localized: "Outside the window there was "), String(localized: "\(start) couldn’t stop looking at ")
                )
                : make(
                    String(localized: "What caught \(name)’s nose outside today?"),
                    String(localized: "On the way, \(name) stopped at "), String(localized: "We met ")
                )
        case .funnyPose:
            return make(
                String(localized: "What was \(name)’s best pose today?"),
                String(localized: "Picture this: "), String(localized: "\(start) was lying ")
            )
        case .smallHabit:
            return make(
                String(localized: "Which small habit of \(name)’s would you miss most?"),
                String(localized: "Every day, \(name) "), String(localized: "Nobody else knows that ")
            )
        case .sleepingPlace:
            return make(
                String(localized: "Where and how did \(name) fall asleep today?"),
                String(localized: "\(start) fell asleep "), String(localized: "In a dream, \(name) ")
            )
        case .thankYou:
            return make(
                String(localized: "What would you like to thank \(name) for today?"),
                String(localized: "Thank you for "), String(localized: "Today was better because ")
            )
        case .comfortMoment:
            return make(
                String(localized: "Was there a quiet good moment with \(name) today?"),
                String(localized: "For a little while, "), String(localized: "\(start) seemed comfortable when ")
            )
        case .comfortTouch:
            return make(
                String(localized: "Where does \(name) like to be touched these days?"),
                String(localized: "\(start) likes it when "), String(localized: "Today we sat ")
            )
        case .comfortFavourite:
            return make(
                String(localized: "What did \(name) still enjoy today?"),
                String(localized: "\(start) still enjoys "), String(localized: "A small thing that helped: ")
            )
        case .rememberSound:
            return make(
                String(localized: "Which sound still makes you think of \(name)?"),
                String(localized: "Whenever I hear "), String(localized: "I still listen for ")
            )
        case .rememberPlace:
            return make(
                String(localized: "Which place still belongs to \(name)?"),
                String(localized: "That corner by "), String(localized: "When I walk past ")
            )
        case .rememberThanks:
            return make(
                String(localized: "What would you like to tell \(name) today?"),
                String(localized: "I want you to know "), String(localized: "Thank you for ")
            )
        }
    }

    private static func activity(_ kind: RoutineKind, name: String, start: String) -> DiaryInvitation {
        switch kind {
        case .walk:
            DiaryInvitation(
                question: String(localized: "You went for a walk with \(name). What was the best part?"),
                openings: [String(localized: "Halfway round, "), String(localized: "\(start) insisted on ")]
            )
        case .play:
            DiaryInvitation(
                question: String(localized: "You played with \(name). Who won?"),
                openings: [String(localized: "The game was "), String(localized: "\(start) went wild when ")]
            )
        case .bathing:
            DiaryInvitation(
                question: String(localized: "Bath time for \(name). How brave was everyone?"),
                openings: [String(localized: "In the water, \(name) "), String(localized: "Afterwards, ")]
            )
        default:
            DiaryInvitation(
                question: String(localized: "You groomed \(name). Patient, or plotting an escape?"),
                openings: [String(localized: "\(start) put up with it until "), String(localized: "Afterwards, ")]
            )
        }
    }
}

extension Pet {
    func diaryContext() -> DiaryContext {
        DiaryContext(
            status: status,
            species: species,
            birthDate: birthDateIsEstimated ? nil : birthDate,
            homeDate: homeDate,
            activities: (activities ?? []).map { DiaryActivity(kind: $0.kind, date: $0.date) },
            lastSnackDate: (snackLogs ?? []).map(\.date).max(),
            lastWeightDate: latestWeight?.date,
            lastVetDate: (healthEvents ?? []).filter { $0.kind == .vetVisit }.map(\.date).max(),
            lastSymptomDate: (healthEvents ?? []).filter { $0.kind == .symptom }.map(\.date).max(),
            entryDates: diaryPages.map(\.date),
            seed: UInt64(id.uuid.0) << 8 | UInt64(id.uuid.1)
        )
    }

    var diaryPages: [Memory] {
        isGone ? [] : sortedMemories.filter { !$0.isLetter }
    }

    func diaryPrompt(on date: Date = .now, calendar: Calendar = .current) -> DiaryPrompt {
        DiaryPromptEngine.prompt(for: diaryContext(), on: date, calendar: calendar)
    }

    func lookbacks(on date: Date = .now, calendar: Calendar = .current) -> [(memory: Memory, kind: DiaryLookbackKind)] {
        let pages = diaryPages
        let byID = Dictionary(pages.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return DiaryLookbackEngine.find(pages.map { ($0.id, $0.date) }, on: date, calendar: calendar).compactMap { item in
            byID[item.id].map { ($0, item.kind) }
        }
    }
}

enum DiaryLookbackText {
    static func label(_ kind: DiaryLookbackKind) -> String {
        switch kind {
        case .years(let years): String(localized: "\(years) years ago", comment: "Diary look back, plural")
        case .months(let months): String(localized: "\(months) months ago", comment: "Diary look back, plural")
        }
    }
}
