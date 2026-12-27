import CoreGraphics
import CoreML
import Foundation
import MiagoKit
import UIKit
import Vision

nonisolated struct BreedModelInfo: Codable, Sendable {
    struct Crop: Codable, Sendable {
        var marginFraction: Double
        var square: Bool
        var clampToImage: Bool?
    }

    struct ModelClass: Codable, Sendable {
        var label: String
        var breedID: String
        var species: Species
    }

    struct Thresholds: Codable, Sendable {
        var strong: Double
        var possible: Double
        var listFloor: Double
        var mixedBelow: Double
        var minBoxAreaFraction: Double
        var minMeanLuminance: Double
        var minSharpness: Double?
    }

    var version: String
    var modelFile: String?
    var modelFiles: [String: String]?
    var crop: Crop
    var classes: [ModelClass]
    var thresholds: Thresholds

    static func load(from bundle: Bundle = .main) -> BreedModelInfo? {
        guard let url = bundle.url(forResource: "BreedClassifierInfo", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(BreedModelInfo.self, from: data)
    }

    func modelName(for species: Species) -> String {
        modelFiles?[species.rawValue] ?? modelFile ?? "BreedClassifier"
    }
}

nonisolated enum BreedDecision {
    struct Detection: Sendable {
        var species: Species
        var box: CGRect
    }

    static let minimumCropSide: CGFloat = 100

    static func cropRect(box: CGRect, imageSize: CGSize, crop: BreedModelInfo.Crop) -> CGRect {
        let scale = 1 + 2 * crop.marginFraction
        guard crop.square else {
            let margin = max(box.width, box.height) * crop.marginFraction
            return box.insetBy(dx: -margin, dy: -margin).intersection(CGRect(origin: .zero, size: imageSize)).integral
        }
        let side = (min(max(box.width, box.height) * scale, min(imageSize.width, imageSize.height))).rounded(.down)
        let left = min(max((box.midX - side / 2).rounded(.toNearestOrAwayFromZero), 0), imageSize.width - side)
        let top = min(max((box.midY - side / 2).rounded(.toNearestOrAwayFromZero), 0), imageSize.height - side)
        return CGRect(x: left, y: top, width: side, height: side)
    }

    static func photoProblems(
        detections: [Detection],
        imageSize: CGSize,
        meanLuminance: Double?,
        sharpness: Double?,
        thresholds: BreedModelInfo.Thresholds
    ) -> [UnclearReason] {
        guard let first = detections.max(by: { $0.box.width * $0.box.height < $1.box.width * $1.box.height }) else {
            return [.noAnimal]
        }
        var reasons: [UnclearReason] = []
        let imageArea = max(1, imageSize.width * imageSize.height)
        let largestArea = first.box.width * first.box.height
        let others = detections.filter { $0.box != first.box && ($0.box.width * $0.box.height) > largestArea * 0.35 }
        if !others.isEmpty {
            reasons.append(.multipleAnimals)
        }
        if largestArea / imageArea < thresholds.minBoxAreaFraction {
            reasons.append(.tooSmall)
        }
        if let meanLuminance, meanLuminance < thresholds.minMeanLuminance {
            reasons.append(.tooDark)
        }
        if let sharpness, let minimum = thresholds.minSharpness, sharpness < minimum {
            reasons.append(.blurry)
        }
        return reasons
    }

    static func outcome(
        species: Species,
        probabilities: [String: Double],
        info: BreedModelInfo,
        maximumListed: Int = 3
    ) -> BreedOutcome {
        let classes = info.classes.filter { $0.species == species }
        var byBreed: [String: Double] = [:]
        for item in classes {
            byBreed[item.breedID, default: 0] += probabilities[item.label] ?? 0
        }
        let total = byBreed.values.reduce(0, +)
        guard total > 0 else { return .unclear(species: species, reasons: [.lowSignal]) }
        var ranked: [(breedID: String, probability: Double)] = []
        for (breedID, value) in byBreed {
            ranked.append((breedID: breedID, probability: value / total))
        }
        ranked.sort { first, second in
            if first.probability == second.probability {
                return first.breedID < second.breedID
            }
            return first.probability > second.probability
        }
        let thresholds = info.thresholds
        var listed: [BreedCandidate] = []
        for (index, item) in ranked.prefix(maximumListed).enumerated() {
            if index > 0, item.probability < thresholds.listFloor { continue }
            let confidence: BreedConfidence
            if item.probability >= thresholds.strong {
                confidence = .strong
            } else if item.probability >= thresholds.possible {
                confidence = .possible
            } else {
                confidence = .unlikely
            }
            listed.append(BreedCandidate(breedID: item.breedID, confidence: confidence, probability: item.probability))
        }
        guard let top = listed.first else { return .unclear(species: species, reasons: [.lowSignal]) }
        if top.probability < thresholds.mixedBelow {
            return .mixed(species: species, candidates: listed)
        }
        return .match(species: species, candidates: listed)
    }
}

nonisolated struct VisionBreedIdentifier: BreedIdentifying {
    let info: BreedModelInfo
    let bundle: Bundle

    init?(bundle: Bundle = .main) {
        guard let info = BreedModelInfo.load(from: bundle) else { return nil }
        let names = Set(Species.allCases.map { info.modelName(for: $0) })
        guard names.allSatisfy({ bundle.url(forResource: $0, withExtension: "mlmodelc") != nil }) else { return nil }
        self.info = info
        self.bundle = bundle
    }

    func identify(_ image: UIImage) async -> BreedOutcome {
        let info = info
        let bundle = bundle
        guard let prepared = Self.uprightImage(image) else { return .failed }
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(returning: Self.run(cgImage: prepared, info: info, bundle: bundle))
            }
        }
    }

    private static func modelConfiguration() -> MLModelConfiguration {
        let configuration = MLModelConfiguration()
        #if targetEnvironment(simulator)
        configuration.computeUnits = .cpuOnly
        #endif
        return configuration
    }

    private static func uprightImage(_ image: UIImage) -> CGImage? {
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, 1600 / longest)
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }.cgImage
    }

    nonisolated(unsafe) static var lastError: String?

    private static func run(cgImage: CGImage, info: BreedModelInfo, bundle: Bundle) -> BreedOutcome {
        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
        let animals = VNRecognizeAnimalsRequest()
        animals.revision = VNRecognizeAnimalsRequestRevision2
        #if targetEnvironment(simulator)
        animals.usesCPUOnly = true
        #endif
        do {
            try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([animals])
        } catch {
            lastError = "animals: \(error.localizedDescription)"
            return .failed
        }
        let detections: [BreedDecision.Detection] = (animals.results ?? []).compactMap { observation in
            guard let label = observation.labels.max(by: { $0.confidence < $1.confidence }) else { return nil }
            let species: Species
            switch label.identifier {
            case VNAnimalIdentifier.cat.rawValue: species = .cat
            case VNAnimalIdentifier.dog.rawValue: species = .dog
            default: return nil
            }
            let box = VNImageRectForNormalizedRect(observation.boundingBox, cgImage.width, cgImage.height)
            let flipped = CGRect(x: box.minX, y: imageSize.height - box.maxY, width: box.width, height: box.height)
            return BreedDecision.Detection(species: species, box: flipped)
        }
        guard let main = detections.max(by: { $0.box.width * $0.box.height < $1.box.width * $1.box.height }) else {
            return .unclear(species: nil, reasons: [.noAnimal])
        }
        let cropRect = BreedDecision.cropRect(box: main.box, imageSize: imageSize, crop: info.crop)
        guard cropRect.width >= BreedDecision.minimumCropSide, cropRect.height >= BreedDecision.minimumCropSide, let crop = cgImage.cropping(to: cropRect) else {
            return .unclear(species: main.species, reasons: [.tooSmall])
        }
        let measures = ImageMeasures.measure(crop)
        let problems = BreedDecision.photoProblems(
            detections: detections,
            imageSize: imageSize,
            meanLuminance: measures?.meanLuminance,
            sharpness: measures?.sharpness,
            thresholds: info.thresholds
        )
        if !problems.isEmpty {
            return .unclear(species: main.species, reasons: problems)
        }
        guard let url = bundle.url(forResource: info.modelName(for: main.species), withExtension: "mlmodelc"),
              let model = try? MLModel(contentsOf: url, configuration: modelConfiguration()),
              let visionModel = try? VNCoreMLModel(for: model) else {
            lastError = "model could not be loaded"
            return .failed
        }
        let classify = VNCoreMLRequest(model: visionModel)
        #if targetEnvironment(simulator)
        classify.usesCPUOnly = true
        #endif
        classify.imageCropAndScaleOption = .scaleFill
        do {
            try VNImageRequestHandler(cgImage: crop, options: [:]).perform([classify])
        } catch {
            lastError = "classify: \(error.localizedDescription)"
            return .failed
        }
        let observations = (classify.results as? [VNClassificationObservation]) ?? []
        guard !observations.isEmpty else { return .failed }
        var probabilities: [String: Double] = [:]
        for observation in observations {
            probabilities[observation.identifier] = Double(observation.confidence)
        }
        return BreedDecision.outcome(species: main.species, probabilities: probabilities, info: info)
    }
}

nonisolated enum ImageMeasures {
    struct Result: Sendable {
        var meanLuminance: Double
        var sharpness: Double
    }

    static func measure(_ image: CGImage, longestSide: Int = 256) -> Result? {
        let longest = max(image.width, image.height)
        guard longest > 0 else { return nil }
        let scale = Double(longestSide) / Double(longest)
        let width = max(3, Int((Double(image.width) * scale).rounded()))
        let height = max(3, Int((Double(image.height) * scale).rounded()))
        var pixels = [UInt8](repeating: 0, count: width * height)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        var sum = 0.0
        for value in pixels { sum += Double(value) }
        let mean = sum / Double(pixels.count) / 255
        var laplacianSum = 0.0
        var laplacianSquares = 0.0
        var count = 0.0
        for y in 1..<(height - 1) {
            for x in 1..<(width - 1) {
                let centre = Double(pixels[y * width + x])
                let value = Double(pixels[(y - 1) * width + x]) + Double(pixels[(y + 1) * width + x])
                    + Double(pixels[y * width + x - 1]) + Double(pixels[y * width + x + 1]) - 4 * centre
                laplacianSum += value
                laplacianSquares += value * value
                count += 1
            }
        }
        let laplacianMean = laplacianSum / max(1, count)
        let variance = laplacianSquares / max(1, count) - laplacianMean * laplacianMean
        return Result(meanLuminance: mean, sharpness: variance)
    }
}
