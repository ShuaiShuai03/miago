import Combine
import CreateML
import Foundation

@main
struct TrainBreedModel {
    static func augmentation(from text: String) -> MLImageClassifier.ImageAugmentationOptions {
        var options: MLImageClassifier.ImageAugmentationOptions = []
        for name in text.split(separator: ",") {
            switch name {
            case "flip": options.insert(.flip)
            case "crop": options.insert(.crop)
            case "rotation": options.insert(.rotation)
            case "exposure": options.insert(.exposure)
            case "blur": options.insert(.blur)
            case "noise": options.insert(.noise)
            default: break
            }
        }
        return options
    }

    static func classifierType(from text: String) -> MLImageClassifier.ModelParameters.ClassifierType {
        guard text.hasPrefix("mlp:") else { return .logisticRegressor }
        let sizes = text.dropFirst(4).split(separator: ",").compactMap { Int($0) }
        return .multilayerPerceptron(layerSizes: sizes)
    }

    static func main() throws {
        let arguments = CommandLine.arguments
        guard arguments.count == 10 || arguments.count == 11 else {
            print("usage: TrainBreedModel <classes.json> <split.json> <crops directory> <all|cat|dog> <scenePrint revision> <augmentation list|none> <max iterations> <version> <output.mlmodel> [logistic|mlp:<layer sizes>]")
            exit(2)
        }
        let head = arguments.count == 11 ? arguments[10] : "logistic"
        let speciesByClass = try SplitSupport.speciesByClass(arguments[1])
        let split = try SplitSupport.load(arguments[2])
        let cropDirectory = URL(fileURLWithPath: arguments[3])
        let species = arguments[4]
        let revision = Int(arguments[5]) ?? 2
        let options = augmentation(from: arguments[6])
        let iterations = Int(arguments[7]) ?? 25
        let version = arguments[8]
        let output = URL(fileURLWithPath: arguments[9])
        let training = SplitSupport.files(
            split.splits["train"] ?? [:], cropDirectory: cropDirectory, species: species, speciesByClass: speciesByClass
        )
        let validation = SplitSupport.files(
            split.splits["validation"] ?? [:], cropDirectory: cropDirectory, species: species, speciesByClass: speciesByClass
        )
        let parameters = MLImageClassifier.ModelParameters(
            validation: .dataSource(.filesByLabel(validation)),
            maxIterations: iterations,
            augmentation: options,
            algorithm: .transferLearning(
                featureExtractor: .scenePrint(revision: revision),
                classifier: classifierType(from: head)
            )
        )
        let sessionDirectory = output.deletingPathExtension().appendingPathExtension("session")
        let session = MLTrainingSessionParameters(
            sessionDirectory: sessionDirectory, reportInterval: 200, checkpointInterval: 200, iterations: iterations
        )
        let started = Date()
        let job = try MLImageClassifier.train(
            trainingData: .filesByLabel(training), parameters: parameters, sessionParameters: session
        )
        var trained: MLImageClassifier?
        var failure: Error?
        var finished = false
        let subscription = job.result.sink(
            receiveCompletion: { completion in
                if case .failure(let error) = completion {
                    failure = error
                }
                finished = true
            },
            receiveValue: { trained = $0 }
        )
        while !finished {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.2))
        }
        subscription.cancel()
        guard let classifier = trained else {
            print("training stopped before finishing: \(failure.map { String(describing: $0) } ?? "unknown error")")
            print("run the same command again to resume from the session in \(sessionDirectory.lastPathComponent)")
            exit(3)
        }
        let seconds = Date().timeIntervalSince(started)
        let metadata = MLModelMetadata(
            author: "Miago",
            shortDescription: "Cat and dog breed suggestion from a square crop of one animal. Trained on Oxford-IIIT Pet and Wikimedia Commons images.",
            license: "CC BY-SA 4.0",
            version: version,
            additional: ["scenePrintRevision": String(revision), "species": species]
        )
        try classifier.write(to: output, metadata: metadata)
        try? FileManager.default.removeItem(at: sessionDirectory)
        let report: [String: Any] = [
            "species": species,
            "scenePrintRevision": revision,
            "augmentation": arguments[6],
            "classifier": head,
            "maxIterations": iterations,
            "classCount": training.count,
            "trainingImages": training.values.reduce(0) { $0 + $1.count },
            "validationImages": validation.values.reduce(0) { $0 + $1.count },
            "trainingAccuracy": 1 - classifier.trainingMetrics.classificationError,
            "validationAccuracy": 1 - classifier.validationMetrics.classificationError,
            "trainingSeconds": seconds,
            "model": output.lastPathComponent,
        ]
        let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: output.deletingPathExtension().appendingPathExtension("training.json"))
        print(String(decoding: data, as: UTF8.self))
    }
}
