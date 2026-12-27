import CoreGraphics
import CoreML
import Foundation
import Vision

struct InfoClass: Decodable {
    let label: String
    let breedID: String
    let species: String
}

struct InfoCrop: Decodable {
    let marginFraction: Double
    let square: Bool
    let clampToImage: Bool
}

struct InfoFile: Decodable {
    let classes: [InfoClass]
    let crop: InfoCrop
}

@main
struct CheckBreedModel {
    static func main() async throws {
        let arguments = CommandLine.arguments
        guard arguments.count >= 4 else {
            print("usage: CheckBreedModel <BreedClassifier.mlmodel> <BreedClassifierInfo.json> <image[=expected label]> ...")
            exit(2)
        }
        let info = try JSONDecoder().decode(InfoFile.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[2])))
        let classesByLabel = Dictionary(uniqueKeysWithValues: info.classes.map { ($0.label, $0) })
        let compiled = try await MLModel.compileModel(at: URL(fileURLWithPath: arguments[1]))
        let model = try MLModel(contentsOf: compiled)
        let modelLabels = (model.modelDescription.classLabels as? [String]) ?? []
        let sameOrder = modelLabels == info.classes.map(\.label)
        let sameCrop = info.crop.marginFraction == CropGeometry.marginFraction && info.crop.square && info.crop.clampToImage
        print("model loaded: \(modelLabels.count) classes, info file order matches model order: \(sameOrder), crop rule matches: \(sameCrop)")
        var classify = CoreMLRequest(model: try CoreMLModelContainer(model: model))
        classify.cropAndScaleAction = .scaleToFill
        let detect = RecognizeAnimalsRequest(.revision2)
        var failures = (sameOrder && sameCrop) ? 0 : 1
        var checked = 0
        var agreed = 0
        for argument in arguments.dropFirst(3) {
            let parts = argument.split(separator: "=", maxSplits: 1).map(String.init)
            let path = parts[0]
            let expected = parts.count > 1 ? parts[1] : nil
            guard let image = ImageSupport.loadUprightImage(
                at: URL(fileURLWithPath: path), maximumPixelSize: CropGeometry.detectionMaximumPixelSize
            ) else {
                print("\(path): unreadable")
                failures += 1
                continue
            }
            let animals = try await detect.perform(on: image)
            guard animals.count == 1, let animal = animals.first,
                  let species = animal.labels.max(by: { $0.confidence < $1.confidence })?.identifier.lowercased() else {
                print("\(path): \(animals.count) animals detected, no suggestion")
                continue
            }
            let size = CGSize(width: image.width, height: image.height)
            let box = animal.boundingBox.toImageCoordinates(size, origin: .upperLeft)
            let rect = CropGeometry.squareCrop(box: box, imageWidth: image.width, imageHeight: image.height)
            guard let crop = image.cropping(to: rect) else {
                print("\(path): crop failed")
                failures += 1
                continue
            }
            var probabilities: [(label: String, value: Double)] = []
            for case let observation as ClassificationObservation in try await classify.perform(on: crop)
            where classesByLabel[observation.identifier]?.species == species {
                probabilities.append((observation.identifier, Double(observation.confidence)))
            }
            let total = probabilities.reduce(0) { $0 + $1.value }
            guard total > 0, probabilities.count > 0 else {
                print("\(path): model returned no probabilities")
                failures += 1
                continue
            }
            let ranked = probabilities.map { ($0.label, $0.value / total) }.sorted { $0.1 > $1.1 }
            let top = ranked.prefix(3).map { entry in
                "\(entry.0) (\(classesByLabel[entry.0]?.breedID ?? "?")) \(String(format: "%.3f", entry.1))"
            }.joined(separator: ", ")
            let area = Double(box.width * box.height) / Double(image.width * image.height)
            var line = "\(URL(fileURLWithPath: path).lastPathComponent): \(species), box area \(String(format: "%.2f", area)), crop \(Int(rect.minX)),\(Int(rect.minY)) side \(Int(rect.width)) -> \(top)"
            if let expected {
                checked += 1
                let match = ranked.first?.0 == expected
                agreed += match ? 1 : 0
                line += match ? " [top-1 matches \(expected)]" : " [expected \(expected)]"
            }
            print(line)
        }
        print("images with an expected label: \(checked), top-1 matches: \(agreed), failures: \(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
