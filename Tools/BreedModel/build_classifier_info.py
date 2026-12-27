import argparse
import json
import pathlib


def measured_row(rows, threshold):
    for row in rows:
        if abs(row["threshold"] - threshold) < 1e-9:
            return {"images": row["images"], "coverage": row["coverage"], "precision": row["precision"]}
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--classes", required=True)
    parser.add_argument("--model", required=True)
    parser.add_argument("--metrics", required=True)
    parser.add_argument("--thresholds", required=True)
    parser.add_argument("--breeds", required=True)
    parser.add_argument("--summary", required=True)
    parser.add_argument("--output", required=True)
    arguments = parser.parse_args()
    config = json.loads(pathlib.Path(arguments.classes).read_text())
    model = json.loads(pathlib.Path(arguments.model).read_text())
    metrics = json.loads(pathlib.Path(arguments.metrics).read_text())
    chosen = json.loads(pathlib.Path(arguments.thresholds).read_text())
    breeds = {entry["id"]: entry for entry in json.loads(pathlib.Path(arguments.breeds).read_text())["breeds"]}
    summary = json.loads(pathlib.Path(arguments.summary).read_text())
    by_id = {entry["id"]: entry for entry in config["classes"]}

    classes = []
    missing = []
    for label in model["labels"]:
        entry = by_id[label]
        if entry["wikidata"] not in breeds:
            missing.append(label)
            continue
        classes.append({"label": label, "breedID": entry["wikidata"], "species": entry["species"]})
    if missing:
        raise SystemExit(f"classes without a catalogue entry: {missing}")

    thresholds = chosen["thresholds"]
    test = metrics["test"]
    image_input = model["inputs"][0]
    measured = {
        "probabilities": "Model outputs restricted to the classes of the detected species and renormalised to sum to 1.",
        "model": {
            "fileBytes": model["fileBytes"],
            "inputPixels": [image_input.get("pixelsWide"), image_input.get("pixelsHigh")],
            "inputName": image_input["name"],
            "probabilitiesOutputName": model["predictedProbabilitiesName"],
            "classifier": chosen["classifier"],
            "licence": "CC BY-SA 4.0",
            "trainingImages": summary["totals"]["train"],
            "validationImages": summary["totals"]["validation"],
        },
        "cropDetail": chosen["cropDetail"],
        "test": {
            "images": test["overall"]["images"],
            "top1": test["overall"]["top1"],
            "top3": test["overall"]["top3"],
            "bySpecies": test["bySpecies"],
            "bySource": metrics.get("quality", {}).get("testAccuracyBySource"),
            "perClass": test["perClass"],
            "confusedPairs": test["confusedPairs"][:10],
            "calibration": test["calibration"],
            "precisionAtOrAboveThreshold": test["thresholds"],
            "alternativeCandidates": test["alternatives"],
        },
        "validation": {
            "images": metrics["validation"]["overall"]["images"],
            "top1": metrics["validation"]["overall"]["top1"],
            "top3": metrics["validation"]["overall"]["top3"],
            "precisionAtOrAboveThreshold": metrics["validation"]["thresholds"],
        },
        "strong": {
            "test": measured_row(test["thresholds"], thresholds["strong"]),
            "validation": measured_row(metrics["validation"]["thresholds"], thresholds["strong"]),
        },
        "mixedBreedDogs": metrics.get("mixedBreedDogs"),
        "outcomes": metrics.get("outcomes"),
        "extraSuggestions": chosen["extra"],
        "photoChecks": {
            "datasetBoxAreaFraction": metrics.get("quality", {}).get("datasetBoxAreaFraction"),
            "datasetMeanLuminance": metrics.get("quality", {}).get("datasetMeanLuminance"),
            "datasetSharpness": metrics.get("quality", {}).get("datasetSharpness"),
            "testAccuracyByBoxAreaFraction": metrics.get("quality", {}).get("testAccuracyByBoxAreaFraction"),
            "testAccuracyByEdgesTouched": metrics.get("quality", {}).get("testAccuracyByEdgesTouched"),
            "darkenedOrBlurredTest": metrics.get("degraded"),
        },
        "specialBreedIDs": {
            "mixedBreedDog": by_id["mixed-breed-dog"]["wikidata"],
            "nonPedigreeCat": by_id["domestic-cat"]["wikidata"],
        },
        "report": "docs/breed-model.md",
    }
    info = {
        "version": chosen["date"],
        "modelFile": "BreedClassifier",
        "crop": {"marginFraction": 0.10, "square": True, "clampToImage": True},
        "classes": classes,
        "thresholds": {
            key: thresholds[key] for key in [
                "strong", "possible", "listFloor", "mixedBelow", "minBoxAreaFraction", "minMeanLuminance",
                "minSharpness",
            ]
        },
        "measured": measured,
        "notes": chosen["notes"],
    }
    pathlib.Path(arguments.output).write_text(json.dumps(info, ensure_ascii=False, indent=1) + "\n")
    print(f"wrote {arguments.output} with {len(classes)} classes")


if __name__ == "__main__":
    main()
