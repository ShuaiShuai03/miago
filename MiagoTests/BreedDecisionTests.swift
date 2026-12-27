import CoreGraphics
import Foundation
import MiagoKit
import Testing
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
