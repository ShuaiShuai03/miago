import CoreGraphics
import Foundation
import Vision

struct ClassEntry: Decodable {
    let id: String
    let species: String
    let oxford: String?
}

struct ClassConfig: Decodable {
    let classes: [ClassEntry]
}

struct SourceImage {
    let classId: String
    let species: String
    let source: String
    let url: URL
    let relativePath: String
}

struct CropRecord: Codable {
    var classId: String
    var species: String
    var source: String
    var sourceFile: String
    var status: String
    var animalCount = 0
    var detectedLabel: String?
    var detectionConfidence: Double?
    var imageWidth = 0
    var imageHeight = 0
    var box: [Double]?
    var boxAreaFraction: Double?
    var crop: [Int]?
    var cropFile: String?
    var meanLuminance: Double?
    var fullImageMeanLuminance: Double?
    var sharpness: Double?
    var differenceHash: String?
}

func detectAndCrop(_ item: SourceImage, cropDirectory: URL) async -> CropRecord {
    var record = CropRecord(
        classId: item.classId, species: item.species, source: item.source,
        sourceFile: item.relativePath, status: "unreadable"
    )
    guard let image = ImageSupport.loadUprightImage(
        at: item.url, maximumPixelSize: CropGeometry.detectionMaximumPixelSize
    ) else { return record }
    record.imageWidth = image.width
    record.imageHeight = image.height
    let request = RecognizeAnimalsRequest(.revision2)
    guard let observations = try? await request.perform(on: image) else {
        record.status = "detectionFailed"
        return record
    }
    record.animalCount = observations.count
    guard !observations.isEmpty else {
        record.status = "noAnimal"
        return record
    }
    guard observations.count == 1, let observation = observations.first else {
        record.status = "multipleAnimals"
        return record
    }
    let label = observation.labels.max { $0.confidence < $1.confidence }
    record.detectedLabel = label?.identifier.lowercased()
    record.detectionConfidence = Double(label?.confidence ?? observation.confidence)
    let size = CGSize(width: image.width, height: image.height)
    let box = observation.boundingBox.toImageCoordinates(size, origin: .upperLeft)
    record.box = [Double(box.minX), Double(box.minY), Double(box.width), Double(box.height)]
    record.boxAreaFraction = Double(box.width * box.height) / Double(image.width * image.height)
    guard record.detectedLabel == item.species else {
        record.status = "wrongSpecies"
        return record
    }
    let cropRect = CropGeometry.squareCrop(box: box, imageWidth: image.width, imageHeight: image.height)
    record.crop = [Int(cropRect.minX), Int(cropRect.minY), Int(cropRect.width)]
    guard Int(cropRect.width) >= CropGeometry.minimumCropSide else {
        record.status = "tooSmall"
        return record
    }
    guard let cropped = ImageSupport.crop(image, to: cropRect, side: CropGeometry.storedCropSide),
          let cropPixels = ImageSupport.qualityPixels(of: cropped),
          let fullPixels = ImageSupport.qualityPixels(of: image),
          let hash = ImageSupport.differenceHash(of: cropped) else {
        record.status = "cropFailed"
        return record
    }
    let stem = item.url.deletingPathExtension().lastPathComponent
    let cropName = "\(item.source)-\(stem).jpg"
    let classDirectory = cropDirectory.appendingPathComponent(item.classId)
    guard ImageSupport.writeJPEG(cropped, to: classDirectory.appendingPathComponent(cropName), quality: 0.9) else {
        record.status = "writeFailed"
        return record
    }
    record.cropFile = "\(item.classId)/\(cropName)"
    record.meanLuminance = QualityMeasure.meanLuminance(cropPixels)
    record.fullImageMeanLuminance = QualityMeasure.meanLuminance(fullPixels)
    record.sharpness = QualityMeasure.laplacianVariance(cropPixels, side: QualityMeasure.analysisSide)
    record.differenceHash = String(hash, radix: 16)
    record.status = "kept"
    return record
}

func sources(for entry: ClassEntry, dataRoot: URL) -> [SourceImage]? {
    let manager = FileManager.default
    var items: [SourceImage] = []
    if let oxfordName = entry.oxford {
        let directory = dataRoot.appendingPathComponent("oxford/images")
        guard let names = try? manager.contentsOfDirectory(atPath: directory.path) else { return nil }
        for name in names.sorted() where name.hasSuffix(".jpg") {
            let stem = String(name.dropLast(4))
            guard let separator = stem.lastIndex(of: "_"), stem[..<separator] == oxfordName,
                  Int(stem[stem.index(after: separator)...]) != nil else { continue }
            items.append(SourceImage(
                classId: entry.id, species: entry.species, source: "oxford",
                url: directory.appendingPathComponent(name), relativePath: "oxford/images/\(name)"
            ))
        }
    }
    let marker = dataRoot.appendingPathComponent("commons/meta/\(entry.id).done")
    if manager.fileExists(atPath: marker.path) {
        let directory = dataRoot.appendingPathComponent("commons/images/\(entry.id)")
        let names = (try? manager.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names.sorted() where name.hasSuffix(".jpg") || name.hasSuffix(".png") {
            items.append(SourceImage(
                classId: entry.id, species: entry.species, source: "commons",
                url: directory.appendingPathComponent(name),
                relativePath: "commons/images/\(entry.id)/\(name)"
            ))
        }
    } else if entry.oxford == nil {
        return nil
    }
    return items
}

func process(_ items: [SourceImage], cropDirectory: URL, width: Int) async -> [CropRecord] {
    var records: [CropRecord] = []
    await withTaskGroup(of: CropRecord.self) { group in
        var next = 0
        for _ in 0..<min(width, items.count) {
            let item = items[next]
            next += 1
            group.addTask { await detectAndCrop(item, cropDirectory: cropDirectory) }
        }
        for await record in group {
            records.append(record)
            if next < items.count {
                let item = items[next]
                next += 1
                group.addTask { await detectAndCrop(item, cropDirectory: cropDirectory) }
            }
        }
    }
    return records.sorted { $0.sourceFile < $1.sourceFile }
}

@main
struct CropAnimals {
    static func main() async throws {
        let arguments = CommandLine.arguments
        guard arguments.count >= 3 else {
            print("usage: CropAnimals <classes.json> <data directory> [--force]")
            exit(2)
        }
        let force = arguments.contains("--force")
        let config = try JSONDecoder().decode(ClassConfig.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))
        let dataRoot = URL(fileURLWithPath: arguments[2])
        let cropDirectory = dataRoot.appendingPathComponent("crops")
        let manifestDirectory = dataRoot.appendingPathComponent("crops-manifest")
        let manager = FileManager.default
        try manager.createDirectory(at: manifestDirectory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for entry in config.classes {
            let manifest = manifestDirectory.appendingPathComponent("\(entry.id).jsonl")
            if manager.fileExists(atPath: manifest.path) && !force { continue }
            guard let items = sources(for: entry, dataRoot: dataRoot) else {
                print("\(entry.id): sources not ready, skipped")
                continue
            }
            let classDirectory = cropDirectory.appendingPathComponent(entry.id)
            try? manager.removeItem(at: classDirectory)
            try manager.createDirectory(at: classDirectory, withIntermediateDirectories: true)
            let records = await process(items, cropDirectory: cropDirectory, width: 8)
            var lines = Data()
            var counts: [String: Int] = [:]
            for record in records {
                lines.append(try encoder.encode(record))
                lines.append(0x0A)
                counts[record.status, default: 0] += 1
            }
            try lines.write(to: manifest)
            let summary = counts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
            print("\(entry.id): \(records.count) images, \(summary)")
        }
    }
}
