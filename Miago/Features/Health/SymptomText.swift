import Foundation
import MiagoKit

enum SymptomText {
    static func name(_ id: SymptomID, species: Species) -> String {
        switch id {
        case .strainingToUrinate:
            species == .cat ? String(localized: "Straining or crying in the litter box") : String(localized: "Straining to pee")
        case .littleOrNoUrine: String(localized: "Passing little or no pee")
        case .bloodInUrine: String(localized: "Blood in the pee")
        case .urinatingMoreOften: String(localized: "Peeing much more than usual")
        case .toiletingOutsideLitterBox: String(localized: "Going outside the litter box")
        case .diarrhoea: String(localized: "Diarrhoea")
        case .constipation: String(localized: "Constipation")
        case .bloodInStool: String(localized: "Blood in the poo")
        case .notEating: String(localized: "Not eating")
        case .eatingLess: String(localized: "Eating less than usual")
        case .drinkingMore: String(localized: "Drinking much more")
        case .drinkingLess: String(localized: "Drinking much less")
        case .vomiting: String(localized: "Vomiting")
        case .unproductiveRetching: String(localized: "Trying to be sick but nothing comes up")
        case .swollenBelly: String(localized: "Swollen or tight belly")
        case .drooling: String(localized: "Drooling more than usual")
        case .lethargy: String(localized: "Very tired or weak")
        case .restless: String(localized: "Restless, can’t settle")
        case .hiding: String(localized: "Hiding or very quiet")
        case .limping: String(localized: "Limping or stiff")
        case .signsOfPain: String(localized: "Signs of pain")
        case .itchingOrScratching: String(localized: "Itching or scratching a lot")
        case .difficultyBreathing: String(localized: "Struggling to breathe")
        case .openMouthBreathing: String(localized: "Breathing with the mouth open")
        case .coughing: String(localized: "Coughing")
        case .collapse: String(localized: "Collapsed or can’t stand")
        case .paleGums: String(localized: "Pale or white gums")
        case .seizureOverFiveMinutes: String(localized: "A seizure lasting more than \(SymptomCatalog.seizureEmergencyMinutes) minutes")
        case .repeatedSeizures: String(localized: "\(SymptomCatalog.clusterSeizureCount) or more seizures in \(SymptomCatalog.clusterSeizureHours) hours")
        case .seizureBrief: String(localized: "A single short seizure")
        case .overheating: String(localized: "Overheated, panting heavily")
        case .ateSomethingToxic: String(localized: "Ate or licked something toxic")
        case .lilyContact: String(localized: "Contact with lilies")
        case .bleedingFromNoseOrMouth: String(localized: "Bleeding from the nose or mouth")
        case .coughingBlood: String(localized: "Coughing up blood")
        case .wound: String(localized: "A wound or bite")
        }
    }

    static func name(rawID: String, species: Species) -> String {
        guard let id = SymptomID(rawValue: rawID) else { return String(localized: "Another sign") }
        return name(id, species: species)
    }

    static func names(rawIDs: [String], species: Species) -> [String] {
        rawIDs.map { name(rawID: $0, species: species) }
    }

    static func phrase(rawIDs: [String], species: Species) -> String {
        let names = names(rawIDs: rawIDs, species: species)
        guard let first = names.first else { return String(localized: "No signs ticked") }
        return Fmt.list([first] + names.dropFirst().map(\.lowercasedFirst))
    }

    static func group(_ group: SymptomGroup) -> String {
        switch group {
        case .toilet: String(localized: "Toilet")
        case .eatingAndDrinking: String(localized: "Eating and drinking")
        case .energyAndBehaviour: String(localized: "Energy and behaviour")
        case .breathingAndCollapse: String(localized: "Breathing and collapse")
        case .injuryAndToxins: String(localized: "Injury and toxins")
        }
    }

    static func callNowBanner(petName: String, species: Species) -> String {
        switch species {
        case .cat: String(localized: "Call a vet now if \(petName) is struggling to breathe, has collapsed, or can’t pee.")
        case .dog: String(localized: "Call a vet now if \(petName) is struggling to breathe, has collapsed, or is retching with a swollen belly.")
        }
    }

    static func explanation(_ reason: TriageReason, petName: String) -> String {
        switch reason {
        case .possibleUrinaryBlockage(let maleCatAtGreaterRisk):
            let base = String(localized: "A cat that strains to pee and passes little or nothing may have a blocked bladder. This can become life-threatening within a day or two.")
            return maleCatAtGreaterRisk ? Fmt.sentences(base, String(localized: "Male cats are at greater risk.")) : base
        case .possibleBloat:
            return String(localized: "A dog that retches without bringing anything up, or has a swollen, tight belly, may have a twisted stomach. This needs a vet immediately.")
        case .breathingDistress:
            return String(localized: "Struggling to breathe is an emergency in any pet. Keep \(petName) calm and go to a vet now.")
        case .catOpenMouthBreathing:
            return String(localized: "Cats rarely breathe with their mouth open. When they do, it can mean serious breathing trouble.")
        case .possibleInternalBleeding:
            return String(localized: "Bleeding, blood in the pee or poo, or pale gums can point to blood loss you can’t see. This needs a vet now.")
        case .collapse:
            return String(localized: "A pet that collapses or can’t stand needs a vet straight away.")
        case .toxinExposure:
            return String(localized: "If \(petName) may have eaten something toxic, don’t wait for signs to appear. Call a vet or a poison line now and follow their advice.")
        case .lilyExposure:
            return String(localized: "Lilies are highly toxic to cats; even pollen or vase water can harm the kidneys. See a vet now, before signs appear.")
        case .prolongedSeizure(let overMinutes):
            return String(localized: "A seizure that lasts more than \(overMinutes) minutes is an emergency.")
        case .clusterSeizures(let atLeast, let withinHours):
            return String(localized: "\(atLeast) or more seizures within \(withinHours) hours is an emergency, even if each one is short.")
        case .heatstroke:
            return String(localized: "Overheating can become life-threatening quickly. Move \(petName) somewhere cool and go to a vet now.")
        case .catNotEating(let overHours):
            return String(localized: "A cat that hasn’t eaten for more than \(overHours) hours needs a vet. Going without food can make cats seriously ill.")
        case .seizureInSeniorPet:
            return String(localized: "In a senior pet, any seizure should be seen by a vet straight away.")
        case .conservativeFloor:
            return String(localized: "This sign is worth a vet visit today, even on its own.")
        case .persistsBeyondToday(let duration):
            return String(localized: "A sign that has gone on \(duration.sincePhrase) should be checked by a vet today rather than watched at home.")
        case .severalSignsTogether(let count):
            return String(localized: "\(count) signs together are worth a vet visit today, even if each one seems mild.")
        case .singleSignNoticedToday:
            return String(localized: "One mild sign noticed today is often short-lived. No urgent signs were ticked.")
        }
    }

    static func driverNote(_ driver: TriageDriver) -> String {
        switch driver.urgency {
        case .emergency:
            if case .catNotEating(let overHours) = driver.reason {
                return String(localized: "Urgent sign on its own after \(overHours) hours")
            }
            return String(localized: "Urgent sign on its own")
        case .sameDay:
            switch driver.reason {
            case .persistsBeyondToday(let duration):
                return String(localized: "Has gone on \(duration.sincePhrase)")
            case .severalSignsTogether:
                return String(localized: "Together they need a vet today")
            case .conservativeFloor, .possibleUrinaryBlockage, .possibleBloat, .breathingDistress, .catOpenMouthBreathing,
                 .possibleInternalBleeding, .collapse, .toxinExposure, .lilyExposure, .prolongedSeizure, .clusterSeizures,
                 .heatstroke, .catNotEating, .seizureInSeniorPet, .singleSignNoticedToday:
                return String(localized: "Needs a vet today on its own")
            }
        case .monitor:
            return String(localized: "Mild on its own, noticed today")
        }
    }

    static func escalation(_ condition: EscalationCondition, petName: String) -> String {
        switch condition {
        case .anyEscalationSignAppears:
            String(localized: "Any urgent sign appears")
        case .anotherSignAppears:
            String(localized: "Another sign appears")
        case .signStillPresentAtFollowUp(let hours):
            String(localized: "It’s still there after \(hours) hours")
        case .catStopsEatingForMoreThan(let hours):
            String(localized: "\(petName) doesn’t eat for more than \(hours) hours")
        }
    }

    static func sourceLine(_ reference: ReferenceID) -> String {
        let source = ReferenceLibrary.reference(reference)
        return "\(source.publisher), \(source.title)"
    }

    static func vetBrief(pet: Pet, record: SymptomCheckRecord, settings: AppSettings, now: Date = .now, calendar: Calendar = .current) -> String {
        var identity: [String] = [pet.name, sexAndSpecies(sex: pet.sex, species: pet.species)]
        if let age = pet.ageText(now: now) { identity.append(age) }
        if let weight = pet.latestWeight { identity.append(Fmt.weight(weight.kilograms, unit: settings.weightUnit)) }
        var sentences = [Fmt.sentence(Fmt.phrases(identity))]

        let signs = phrase(rawIDs: record.symptomIDs, species: pet.species)
        let noticed = calendar.isDate(record.date, inSameDayAs: now)
            ? String(localized: "checked today at \(Fmt.time(record.date))")
            : String(localized: "checked on \(Fmt.day(record.date))")
        sentences.append(String(localized: "\(signs), \(record.duration.sincePhrase) (\(noticed))."))

        let current = pet.activeTreatments.filter(\.isDosed).sorted { $0.createdAt < $1.createdAt }
        if current.isEmpty {
            sentences.append(String(localized: "No current medicines recorded."))
        } else {
            let items = current.map { treatment -> String in
                if let last = treatment.lastGivenDate {
                    return String(localized: "\(treatment.name) (\(treatment.frequency.label.lowercasedFirst), last given \(Fmt.day(last)))")
                }
                return String(localized: "\(treatment.name) (\(treatment.frequency.label.lowercasedFirst))")
            }
            sentences.append(String(localized: "Current treatments: \(Fmt.list(items))."))
        }

        if let food = (pet.snackLogs ?? []).filter({ $0.date <= now }).max(by: { $0.date < $1.date }) {
            sentences.append(String(localized: "Last recorded food: \(food.name), \(Fmt.dayAndTime(food.date, now: now).lowercasedFirst)."))
        }
        return Fmt.sentences(sentences)
    }

    static func sexAndSpecies(sex: Sex, species: Species) -> String {
        switch (sex, species) {
        case (.female, .cat): String(localized: "female cat")
        case (.female, .dog): String(localized: "female dog")
        case (.male, .cat): String(localized: "male cat")
        case (.male, .dog): String(localized: "male dog")
        case (.unknown, _): species.word
        }
    }
}
