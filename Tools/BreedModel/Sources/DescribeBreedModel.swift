import CoreML
import Foundation

@main
struct DescribeBreedModel {
    static func main() async throws {
        let arguments = CommandLine.arguments
        guard arguments.count == 2 else {
            print("usage: DescribeBreedModel <model.mlmodel>")
            exit(2)
        }
        let url = URL(fileURLWithPath: arguments[1])
        let compiled = try await MLModel.compileModel(at: url)
        let model = try MLModel(contentsOf: compiled)
        let description = model.modelDescription
        var inputs: [[String: Any]] = []
        for (name, feature) in description.inputDescriptionsByName {
            var entry: [String: Any] = ["name": name]
            if let constraint = feature.imageConstraint {
                entry["pixelsWide"] = constraint.pixelsWide
                entry["pixelsHigh"] = constraint.pixelsHigh
            }
            inputs.append(entry)
        }
        let size = (try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        let report: [String: Any] = [
            "labels": (description.classLabels as? [String]) ?? [],
            "inputs": inputs,
            "predictedFeatureName": description.predictedFeatureName ?? "",
            "predictedProbabilitiesName": description.predictedProbabilitiesName ?? "",
            "fileBytes": size,
            "metadata": [
                "author": (description.metadata[.author] as? String) ?? "",
                "license": (description.metadata[.license] as? String) ?? "",
                "version": (description.metadata[.versionString] as? String) ?? "",
                "description": (description.metadata[.description] as? String) ?? "",
            ],
        ]
        let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
        print(String(decoding: data, as: UTF8.self))
    }
}
