import Foundation

public enum ReferenceTopic: String, Codable, CaseIterable, Sendable {
    case weightAndNutrition
    case lifeStages
    case vaccinesAndParasites
    case warningSigns
    case dailyCare
    case breedSuggestions
    case qualityOfLife
}

public enum ReferenceID: String, Codable, CaseIterable, Sendable {
    case aaha2021Nutrition
    case aaha2014WeightManagement
    case wsavaNutrition
    case wsavaBodyConditionDog
    case wsavaBodyConditionCat
    case wsavaTreatGuideDog
    case wsavaTreatGuideCat
    case petNutritionAlliance
    case aaha2019CanineLifeStage
    case aahaAafp2021FelineLifeStage
    case aaha2023SeniorCare
    case mcmillan2024
    case wsava2024Vaccination
    case chinaAnimalEpidemicPreventionLaw
    case esccapGL1
    case esccapGL3
    case capc
    case troccapCanine
    case troccapFeline
    case cornellFelineHealth
    case internationalCatCareUrinary
    case msdManual
    case cornellCanineBloat
    case aahaRespiratoryDistress
    case aahaSeniorPetHandout
    case avmaFirstAid
    case aspcaPoison
    case internationalCatCareLily
    case acvimSeizures2024
    case cornellSeizures
    case wsavaDental
    case aaha2019Dental
    case aafpIsfmHouseSoiling
    case voith2013
    case gunter2018
    case lapOfLoveQualityOfLifeScale
    case ohioStateHowDoIKnow
}

public struct Reference: Codable, Hashable, Sendable, Identifiable {
    public var id: ReferenceID
    public var title: String
    public var publisher: String
    public var year: Int?
    public var url: URL
    public var topics: [ReferenceTopic]

    public init(id: ReferenceID, title: String, publisher: String, year: Int?, url: URL, topics: [ReferenceTopic]) {
        self.id = id
        self.title = title
        self.publisher = publisher
        self.year = year
        self.url = url
        self.topics = topics
    }
}

public struct ReferenceGroup: Codable, Hashable, Sendable, Identifiable {
    public var topic: ReferenceTopic
    public var references: [Reference]

    public var id: ReferenceTopic { topic }

    public init(topic: ReferenceTopic, references: [Reference]) {
        self.topic = topic
        self.references = references
    }
}

public enum ReferenceLibrary {
    public static let all: [Reference] = ReferenceID.allCases.map(make)

    public static func reference(_ id: ReferenceID) -> Reference {
        make(id)
    }

    public static func references(_ ids: [ReferenceID]) -> [Reference] {
        ids.map(make)
    }

    public static func references(for topic: ReferenceTopic) -> [Reference] {
        all.filter { $0.topics.contains(topic) }
    }

    public static let grouped: [ReferenceGroup] = ReferenceTopic.allCases.map { topic in
        ReferenceGroup(topic: topic, references: all.filter { $0.topics.contains(topic) })
    }

    private static func entry(_ id: ReferenceID, _ title: String, _ publisher: String, _ year: Int?, _ address: String, _ topics: [ReferenceTopic]) -> Reference {
        Reference(id: id, title: title, publisher: publisher, year: year, url: URL(string: address) ?? URL(fileURLWithPath: "/"), topics: topics)
    }

    private static let aaha = "American Animal Hospital Association"
    private static let wsava = "World Small Animal Veterinary Association"
    private static let wsavaNutritionCommittee = "World Small Animal Veterinary Association Global Nutrition Committee"
    private static let esccap = "European Scientific Counsel Companion Animal Parasites"
    private static let troccap = "Tropical Council for Companion Animal Parasites"
    private static let icc = "International Cat Care"
    private static let rineyCenter = "Cornell Riney Canine Health Center"

    private static func make(_ id: ReferenceID) -> Reference {
        switch id {
        case .aaha2021Nutrition:
            entry(id, "2021 AAHA Nutrition and Weight Management Guidelines for Dogs and Cats", aaha, 2021,
                  "https://www.aaha.org/resources/2021-aaha-nutrition-and-weight-management-guidelines/", [.weightAndNutrition])
        case .aaha2014WeightManagement:
            entry(id, "2014 AAHA Weight Management Guidelines for Dogs and Cats", aaha, 2014,
                  "https://www.aaha.org/link/a849eef45ffd480bbafaf43a8766cace.aspx", [.weightAndNutrition])
        case .wsavaNutrition:
            entry(id, "WSAVA Nutritional Assessment Guidelines", wsava, 2011,
                  "https://wsava.org/wp-content/uploads/2020/01/WSAVA-Nutrition-Assessment-Guidelines-2011-JSAP.pdf", [.weightAndNutrition])
        case .wsavaBodyConditionDog:
            entry(id, "Body Condition Score (Dog)", wsavaNutritionCommittee, 2013,
                  "https://wsava.org/wp-content/uploads/2020/01/Body-Condition-Score-Dog.pdf", [.weightAndNutrition])
        case .wsavaBodyConditionCat:
            entry(id, "Body Condition Score (Cat)", wsavaNutritionCommittee, 2020,
                  "https://wsava.org/wp-content/uploads/2020/08/Body-Condition-Score-cat-updated-August-2020.pdf", [.weightAndNutrition])
        case .wsavaTreatGuideDog:
            entry(id, "Feeding treats to your dog", wsavaNutritionCommittee, 2025,
                  "https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Dogs_251107.pdf", [.weightAndNutrition])
        case .wsavaTreatGuideCat:
            entry(id, "Feeding treats to your cat", wsavaNutritionCommittee, 2025,
                  "https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Cats_251107.pdf", [.weightAndNutrition])
        case .petNutritionAlliance:
            entry(id, "Calculating Calories Based on Pet Needs", "Pet Nutrition Alliance", 2023,
                  "https://petnutritionalliance.org/wp-content/uploads/2023/03/MER.RER_.PNA_.pdf", [.weightAndNutrition])
        case .aaha2019CanineLifeStage:
            entry(id, "2019 AAHA Canine Life Stage Guidelines", aaha, 2019,
                  "https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/canine-life-stage-2019/2019-aaha-canine-life-stage-guidelines-final.pdf", [.lifeStages])
        case .aahaAafp2021FelineLifeStage:
            entry(id, "2021 AAHA/AAFP Feline Life Stage Guidelines", "American Animal Hospital Association and American Association of Feline Practitioners", 2021,
                  "https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/feline-life-stage-2021/2021-aaha-aafp-feline-life-stage-guidelines.pdf", [.lifeStages])
        case .aaha2023SeniorCare:
            entry(id, "2023 AAHA Senior Care Guidelines for Dogs and Cats", aaha, 2023,
                  "https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2023-aaha-senior-care-guidelines-for-dogs-and-cats/resources/2023-aaha-senior-care-guidelines-for-dogs-and-cats.pdf", [.lifeStages, .qualityOfLife])
        case .mcmillan2024:
            entry(id, "Longevity of companion dog breeds: those at risk from early death", "Scientific Reports", 2024,
                  "https://www.nature.com/articles/s41598-023-50458-w", [.lifeStages])
        case .wsava2024Vaccination:
            entry(id, "2024 guidelines for the vaccination of dogs and cats", wsava, 2024,
                  "https://wsava.org/wp-content/uploads/2024/04/WSAVA-Vaccination-guidelines-2024.pdf", [.vaccinesAndParasites])
        case .chinaAnimalEpidemicPreventionLaw:
            entry(id, "中华人民共和国动物防疫法", "中华人民共和国农业农村部", 2021,
                  "https://fgs.moa.gov.cn/flfg/202104/t20210425_6366545.htm", [.vaccinesAndParasites])
        case .esccapGL1:
            entry(id, "Worm Control in Dogs and Cats (Guideline 01, 7th edition)", esccap, 2025,
                  "https://www.esccap.org/guidelines/gl1", [.vaccinesAndParasites])
        case .esccapGL3:
            entry(id, "Control of Ectoparasites in Dogs and Cats (Guideline 03, 7th edition)", esccap, 2022,
                  "https://www.esccap.org/guidelines/gl3", [.vaccinesAndParasites])
        case .capc:
            entry(id, "CAPC General Guidelines for Dogs and Cats", "Companion Animal Parasite Council", 2025,
                  "https://capcvet.org/guidelines/general-guidelines", [.vaccinesAndParasites])
        case .troccapCanine:
            entry(id, "Guidelines for the diagnosis, treatment and control of canine endoparasites in the tropics (2nd edition)", troccap, 2019,
                  "https://www.troccap.com/2017press/wp-content/uploads/2019/05/TroCCAP_Canine_Endo_Guidelines_English_Ver2.pdf", [.vaccinesAndParasites])
        case .troccapFeline:
            entry(id, "Guidelines for the diagnosis, treatment and control of feline endoparasites in the tropics (2nd edition)", troccap, 2019,
                  "https://www.troccap.com/2017press/wp-content/uploads/2019/06/TroCCAP_Feline_Endo_Guidelines_English_Ver2.pdf", [.vaccinesAndParasites])
        case .cornellFelineHealth:
            entry(id, "Feline Lower Urinary Tract Disease", "Cornell Feline Health Center", nil,
                  "https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feline-lower-urinary-tract-disease", [.warningSigns])
        case .internationalCatCareUrinary:
            entry(id, "Feline lower urinary tract disease", icc, nil,
                  "https://icatcare.org/articles/feline-lower-urinary-tract-disease", [.warningSigns])
        case .msdManual:
            entry(id, "Gastric Dilation and Volvulus in Small Animals", "MSD Veterinary Manual", 2025,
                  "https://www.merckvetmanual.com/digestive-system/surgical-problems-of-the-gastrointestinal-tract-in-small-animals/gastric-dilation-and-volvulus-in-small-animals", [.warningSigns])
        case .cornellCanineBloat:
            entry(id, "Gastric dilatation volvulus (GDV) or bloat", rineyCenter, nil,
                  "https://www.vet.cornell.edu/departments-centers-and-institutes/riney-canine-health-center/canine-health-topics/gastric-dilatation-volvulus-gdv-or-bloat", [.warningSigns])
        case .aahaRespiratoryDistress:
            entry(id, "Recognizing Respiratory Distress in Pets", aaha, 2024,
                  "https://www.aaha.org/wp-content/uploads/2024/05/Respiratory-distress-in-pets.pdf", [.warningSigns])
        case .aahaSeniorPetHandout:
            entry(id, "Your Senior Pet From Head to Toe: Home Monitoring Tips", aaha, 2023,
                  "https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2023-aaha-senior-care-guidelines-for-dogs-and-cats/resources/aaha-senior-care-guidelines-your-senior-pet.pdf", [.warningSigns, .qualityOfLife])
        case .avmaFirstAid:
            entry(id, "First aid tips for pet owners", "American Veterinary Medical Association", nil,
                  "https://www.avma.org/resources-tools/pet-owners/emergencycare/first-aid-tips-pet-owners", [.warningSigns])
        case .aspcaPoison:
            entry(id, "ASPCA Poison Control", "American Society for the Prevention of Cruelty to Animals", nil,
                  "https://www.aspca.org/pet-care/animal-poison-control", [.warningSigns])
        case .internationalCatCareLily:
            entry(id, "Lily poisoning in cats", icc, nil,
                  "https://icatcare.org/articles/lily-poisoning-in-cats", [.warningSigns])
        case .acvimSeizures2024:
            entry(id, "ACVIM Consensus Statement on the management of status epilepticus and cluster seizures in dogs and cats", "Journal of Veterinary Internal Medicine", 2024,
                  "https://doi.org/10.1111/jvim.16928", [.warningSigns])
        case .cornellSeizures:
            entry(id, "Managing seizures", rineyCenter, nil,
                  "https://www.vet.cornell.edu/departments-centers-and-institutes/riney-canine-health-center/canine-health-information/managing-seizures", [.warningSigns])
        case .wsavaDental:
            entry(id, "WSAVA Global Dental Guidelines", wsava, 2026,
                  "https://onlinelibrary.wiley.com/doi/10.1111/jsap.70057", [.dailyCare])
        case .aaha2019Dental:
            entry(id, "2019 AAHA Dental Care Guidelines for Dogs and Cats", aaha, 2019,
                  "https://www.aaha.org/public_documents/guidelines/aaha_dental_guidelines.pdf", [.dailyCare])
        case .aafpIsfmHouseSoiling:
            entry(id, "AAFP/ISFM Guidelines for Diagnosing and Solving House-Soiling Behavior in Cats", "American Association of Feline Practitioners and International Society of Feline Medicine", 2014,
                  "https://catvets.com/resource/aafp-isfm-house-soiling-guidelines", [.dailyCare])
        case .voith2013:
            entry(id, "Comparison of Visual and DNA Breed Identification of Dogs and Inter-Observer Reliability", "American Journal of Sociological Research", 2013,
                  "http://article.sapub.org/10.5923.j.sociology.20130302.02.html", [.breedSuggestions])
        case .gunter2018:
            entry(id, "A canine identity crisis: Genetic breed heritage testing of shelter dogs", "PLOS ONE", 2018,
                  "https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0202633", [.breedSuggestions])
        case .lapOfLoveQualityOfLifeScale:
            entry(id, "Lap of Love Quality of Life Scale", "Lap of Love Veterinary Hospice", 2024,
                  "https://www.lapoflove.com/how-will-i-know-it-is-time/Lap-of-Love-Quality-of-Life-Scale.pdf", [.qualityOfLife])
        case .ohioStateHowDoIKnow:
            entry(id, "How Do I Know When It's Time?", "The Ohio State University Veterinary Medical Center", 2024,
                  "https://vmc.vet.osu.edu/sites/default/files/documents/how-will-i-know_rev_mar2024ms_0.pdf", [.qualityOfLife])
        }
    }
}
