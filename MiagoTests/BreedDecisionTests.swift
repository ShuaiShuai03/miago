import CoreGraphics
import Foundation
import MiagoKit
import Testing
import UIKit
@testable import Miago

@Suite struct BreedDecisionTests {
    private let info = BreedModelInfo(
        version: "test",
        modelFile: "BreedClassifier",
        modelFiles: nil,
        crop: .init(marginFraction: 0.1, square: true, clampToImage: true),
        classes: [
            .init(label: "corgi", breedID: "Q1", species: .dog),
            .init(label: "husky", breedID: "Q2", species: .dog),
            .init(label: "collie", breedID: "Q3", species: .dog),
            .init(label: "beagle", breedID: "Q4", species: .dog),
            .init(label: "siamese", breedID: "Q9", species: .cat)
        ],
        thresholds: .init(strong: 0.8, possible: 0.2, listFloor: 0.03, mixedBelow: 0.5, minBoxAreaFraction: 0.08, minMeanLuminance: 0.15, minSharpness: 40)
    )

    @Test func aClearWinnerIsAStrongMatchAndOtherSpeciesAreIgnored() {
        let outcome = BreedDecision.outcome(species: .dog, probabilities: ["corgi": 0.45, "husky": 0.03, "collie": 0.01, "beagle": 0.01, "siamese": 0.5], info: info)
        guard case .match(let species, let candidates) = outcome else {
            Issue.record("expected a match")
            return
        }
        #expect(species == .dog)
        #expect(candidates.first?.breedID == "Q1")
        #expect(candidates.first?.confidence == .strong)
        #expect(candidates.count == 2)
        #expect(candidates.last?.confidence == .unlikely)
        #expect(!candidates.contains { $0.breedID == "Q9" })
    }

    @Test func aModerateWinnerIsOnlyPossible() {
        let outcome = BreedDecision.outcome(species: .dog, probabilities: ["corgi": 0.6, "husky": 0.3, "collie": 0.1], info: info)
        guard case .match(_, let candidates) = outcome else {
            Issue.record("expected a match")
            return
        }
        #expect(candidates.map(\.confidence) == [.possible, .possible, .unlikely])
    }

    @Test func noStandOutBreedIsReportedAsMixed() {
        let outcome = BreedDecision.outcome(species: .dog, probabilities: ["corgi": 0.3, "husky": 0.28, "collie": 0.22, "beagle": 0.2], info: info)
        guard case .mixed(_, let candidates) = outcome else {
            Issue.record("expected mixed")
            return
        }
        #expect(candidates.count == 3)
        #expect(candidates.allSatisfy { $0.confidence != .strong })
    }

    @Test func noSignalForTheSpeciesIsUnclearRatherThanAGuess() {
        let outcome = BreedDecision.outcome(species: .cat, probabilities: ["corgi": 1], info: info)
        guard case .unclear(let species, let reasons) = outcome else {
            Issue.record("expected unclear")
            return
        }
        #expect(species == .cat)
        #expect(reasons == [.lowSignal])
    }

    @Test func photoProblemsAreNamedHonestly() {
        let size = CGSize(width: 1000, height: 1000)
        let big = BreedDecision.Detection(species: .dog, box: CGRect(x: 200, y: 200, width: 600, height: 600))
        let tiny = BreedDecision.Detection(species: .dog, box: CGRect(x: 10, y: 10, width: 100, height: 100))
        let second = BreedDecision.Detection(species: .cat, box: CGRect(x: 0, y: 0, width: 500, height: 500))
        #expect(BreedDecision.photoProblems(detections: [], imageSize: size, meanLuminance: 0.5, sharpness: 100, thresholds: info.thresholds) == [.noAnimal])
        #expect(BreedDecision.photoProblems(detections: [big], imageSize: size, meanLuminance: 0.5, sharpness: 100, thresholds: info.thresholds).isEmpty)
        #expect(BreedDecision.photoProblems(detections: [tiny], imageSize: size, meanLuminance: 0.5, sharpness: 100, thresholds: info.thresholds) == [.tooSmall])
        #expect(BreedDecision.photoProblems(detections: [big], imageSize: size, meanLuminance: 0.05, sharpness: 10, thresholds: info.thresholds) == [.tooDark, .blurry])
        #expect(BreedDecision.photoProblems(detections: [big, second], imageSize: size, meanLuminance: 0.5, sharpness: 100, thresholds: info.thresholds) == [.multipleAnimals])
        #expect(BreedDecision.photoProblems(detections: [big, tiny], imageSize: size, meanLuminance: 0.5, sharpness: 100, thresholds: info.thresholds).isEmpty)
    }

    @Test func cropAddsAMarginSquaresAndStaysInsideTheImage() {
        let size = CGSize(width: 1000, height: 800)
        let rect = BreedDecision.cropRect(box: CGRect(x: 400, y: 300, width: 200, height: 100), imageSize: size, crop: info.crop)
        #expect(rect == CGRect(x: 380, y: 230, width: 240, height: 240))
        let edge = BreedDecision.cropRect(box: CGRect(x: 0, y: 0, width: 300, height: 300), imageSize: size, crop: info.crop)
        #expect(edge.minX == 0)
        #expect(edge.minY == 0)
        #expect(edge.maxX <= size.width)
        #expect(edge.maxY <= size.height)
    }
}

@MainActor
@Suite struct BundledBreedModelTests {
    @Test func theBundledModelInfoMatchesTheCatalogue() throws {
        let info = try #require(BreedModelInfo.load())
        #expect(info.classes.count >= 40)
        #expect(Set(info.classes.map(\.label)).count == info.classes.count)
        for item in info.classes {
            let breed = try #require(BreedCatalog.shared.breed(item.breedID), "no catalogue entry for \(item.label)")
            #expect(breed.species == item.species)
        }
        #expect(info.thresholds.strong > info.thresholds.mixedBelow)
        #expect(info.thresholds.mixedBelow > info.thresholds.possible)
        #expect(info.thresholds.possible > info.thresholds.listFloor)
    }

    @Test func samplePhotosGetHonestSuggestions() async throws {
        let identifier = try #require(VisionBreedIdentifier())
        let corgi = try #require(UIImage(named: "SampleCorgi"))
        let golden = try #require(UIImage(named: "SampleSunny"))
        let cat = try #require(UIImage(named: "SampleMochi"))
        var lines: [String] = []
        for (name, image, species) in [("corgi", corgi, Species.dog), ("golden", golden, Species.dog), ("cat", cat, Species.cat)] {
            let outcome = await identifier.identify(image)
            switch outcome {
            case .match(let found, let candidates), .mixed(let found, let candidates):
                #expect(found == species, "\(name) detected as \(found)")
                #expect(!candidates.isEmpty)
                #expect(candidates.allSatisfy { BreedCatalog.shared.breed($0.breedID)?.species == species })
                lines.append("\(name): \(candidates.map { "\(BreedCatalog.shared.name($0.breedID)) \($0.confidence.rawValue) \(Int(($0.probability * 100).rounded()))%" }.joined(separator: ", "))")
            case .unclear(_, let reasons):
                lines.append("\(name): unclear \(reasons.map(\.rawValue))")
            case .failed:
                Issue.record("\(name): identification failed: \(VisionBreedIdentifier.lastError ?? "no detail")")
            }
        }
        let blank = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 600)).image { context in
            UIColor.darkGray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 600, height: 600))
        }
        guard case .unclear(_, let reasons) = await identifier.identify(blank) else {
            Issue.record("a blank image must be unclear")
            return
        }
        #expect(reasons.contains(.noAnimal))
        print("BREED-RESULTS " + lines.joined(separator: " | "))
    }
}
