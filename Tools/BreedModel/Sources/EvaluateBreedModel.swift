import CoreGraphics
import CoreImage
import CoreML
import Foundation
import Vision

struct PredictionRecord: Encodable {
    let file: String
    let label: String
    let meanLuminance: Double
    let sharpness: Double
    let probabilities: [String: Double]
}

enum Degradation {
    static let context = CIContext()

    static func apply(_ image: CGImage, brightness: Double, blurRadius: Double) -> CGImage {
        if brightness == 1 && blurRadius == 0 { return image }
        var working = CIImage(cgImage: image)
        let extent = working.extent
        if blurRadius > 0 {
            working = working.clampedToExtent().applyingGaussianBlur(sigma: blurRadius).cropped(to: extent)
        }
        if brightness != 1 {
            let scale = CGFloat(brightness)
            working = working.applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: scale, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: scale, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: scale, w: 0),
            ])
        }
        return context.createCGImage(working, from: extent) ?? image
    }
}

@main
struct EvaluateBreedModel {
    static func main() async throws {
        let arguments = CommandLine.arguments
        guard arguments.count >= 6 else {
            print("usage: EvaluateBreedModel <model.mlmodel> <split.json> <crops directory> <test|validation|train|heldOut:classId> <output.jsonl> [brightness] [blur radius]")
            exit(2)
        }
        let split = try SplitSupport.load(arguments[2])
        let cropDirectory = URL(fileURLWithPath: arguments[3])
        let subset = arguments[4]
        let brightness = arguments.count > 6 ? Double(arguments[6]) ?? 1 : 1
        let blurRadius = arguments.count > 7 ? Double(arguments[7]) ?? 0 : 0
        var items: [(file: String, label: String)] = []
        if subset.hasPrefix("heldOut:") {
            let classId = String(subset.dropFirst("heldOut:".count))
            items = (split.heldOut[classId] ?? []).map { ($0, classId) }
        } else {
            for (classId, names) in split.splits[subset] ?? [:] {
                items.append(contentsOf: names.map { ($0, classId) })
            }
        }
        items.sort { $0.file < $1.file }
        let compiled = try await MLModel.compileModel(at: URL(fileURLWithPath: arguments[1]))
        let model = try MLModel(contentsOf: compiled)
        let known = Set((model.modelDescription.classLabels as? [String]) ?? [])
        var request = CoreMLRequest(model: try CoreMLModelContainer(model: model))
        request.cropAndScaleAction = .scaleToFill
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var output = Data()
        var evaluated = 0
        for item in items {
            if !subset.hasPrefix("heldOut:") && !known.contains(item.label) { continue }
            guard let loaded = ImageSupport.loadUprightImage(
                at: cropDirectory.appendingPathComponent(item.file),
                maximumPixelSize: CropGeometry.storedCropSide
            ) else { continue }
            let image = Degradation.apply(loaded, brightness: brightness, blurRadius: blurRadius)
            let observations = try await request.perform(on: image)
            var probabilities: [String: Double] = [:]
            for case let observation as ClassificationObservation in observations {
                probabilities[observation.identifier] = Double(observation.confidence)
            }
            let pixels = ImageSupport.qualityPixels(of: image) ?? []
            let record = PredictionRecord(
                file: item.file, label: item.label,
                meanLuminance: QualityMeasure.meanLuminance(pixels),
                sharpness: QualityMeasure.laplacianVariance(pixels, side: QualityMeasure.analysisSide),
                probabilities: probabilities
            )
            output.append(try encoder.encode(record))
            output.append(0x0A)
            evaluated += 1
        }
        try output.write(to: URL(fileURLWithPath: arguments[5]))
        print("evaluated \(evaluated) images from \(subset)")
    }
}
