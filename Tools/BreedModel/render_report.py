import argparse
import json
import pathlib


def percent(value):
    return "n/a" if value is None else f"{value * 100:.1f}%"


def number(value, digits=2):
    return "n/a" if value is None else f"{value:.{digits}f}"


def table(header, rows):
    lines = ["| " + " | ".join(header) + " |", "| " + " | ".join("---" for _ in header) + " |"]
    for row in rows:
        lines.append("| " + " | ".join(str(cell) for cell in row) + " |")
    return "\n".join(lines)


def probability_range(row):
    return f"{row['from']:.2f}–{row['to']:.2f}"


def section(title, body):
    return f"### {title}\n\n{body}\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--classes", required=True)
    parser.add_argument("--summary", required=True)
    parser.add_argument("--metrics", required=True)
    parser.add_argument("--output", required=True)
    arguments = parser.parse_args()
    config = json.loads(pathlib.Path(arguments.classes).read_text())
    summary = json.loads(pathlib.Path(arguments.summary).read_text())
    metrics = json.loads(pathlib.Path(arguments.metrics).read_text())
    labels = {entry["id"]: entry["label"] for entry in config["classes"]}
    parts = []

    rows = []
    dropped = []
    totals = {"oxford": 0, "commons": 0, "kept": 0, "used": 0, "train": 0, "validation": 0, "test": 0}
    for class_id, info in summary["classes"].items():
        sources = info["sourceImages"]
        detection = info["detection"]
        if info["role"] != "train":
            continue
        if "dropped" in info:
            dropped.append([
                info["label"], info["species"], sources.get("commons", 0), detection.get("kept", 0),
                info.get("afterDeduplication", 0), info["dropped"],
            ])
            continue
        rows.append([
            info["label"], info["species"], sources.get("oxford", 0), sources.get("commons", 0),
            detection.get("kept", 0), info["nearDuplicatesRemoved"], info["used"],
            info["train"], info["validation"], info["test"],
        ])
        totals["oxford"] += sources.get("oxford", 0)
        totals["commons"] += sources.get("commons", 0)
        totals["kept"] += detection.get("kept", 0)
        for key in ["used", "train", "validation", "test"]:
            totals[key] += info[key]
    rows.append([
        "**Total**", "", totals["oxford"], totals["commons"], totals["kept"], "", totals["used"],
        totals["train"], totals["validation"], totals["test"],
    ])
    parts.append(section("Images per class", table(
        ["Class", "Species", "Oxford images", "Commons images", "Passed detection", "Near-duplicates removed",
         "Used", "Train", "Validation", "Test"], rows)))
    parts.append(section("Dropped classes", table(
        ["Class", "Species", "Commons images", "Passed detection", "After de-duplication", "Reason"], dropped)))

    detection_totals = {}
    for info in summary["classes"].values():
        for status, count in info["detection"].items():
            detection_totals[status] = detection_totals.get(status, 0) + count
    total_images = sum(detection_totals.values())
    parts.append(section("Detection filter outcomes, all downloaded images", table(
        ["Outcome", "Images", "Share"],
        [[status, count, percent(count / total_images)] for status, count in sorted(
            detection_totals.items(), key=lambda pair: -pair[1])])))
    held_out = [[info["label"], info["sourceImages"].get("commons", 0), info["detection"].get("kept", 0), info["used"]]
                for info in summary["classes"].values() if info["role"] != "train"]
    parts.append(section("Held-out sets", table(["Set", "Commons images", "Passed detection", "Used"], held_out)))

    test = metrics["test"]
    overall = [["All", test["overall"]["images"], percent(test["overall"]["top1"]), percent(test["overall"]["top3"])]]
    for species, row in test["bySpecies"].items():
        overall.append([species.capitalize() + "s", row["images"], percent(row["top1"]), percent(row["top3"])])
    if "quality" in metrics:
        for source, row in metrics["quality"]["testAccuracyBySource"].items():
            overall.append([f"Source: {source}", row["images"], percent(row["top1"]), percent(row["top3"])])
    parts.append(section("Test accuracy", table(["Subset", "Images", "Top-1", "Top-3"], overall)))

    parts.append(section("Test accuracy per class", table(
        ["Class", "Test images", "Top-1", "Top-3"],
        [[labels[class_id], row["images"], percent(row["top1"]), percent(row["top3"])]
         for class_id, row in sorted(test["perClass"].items(), key=lambda pair: labels[pair[0]])])))

    parts.append(section("Most confused pairs", table(
        ["Breed A", "Breed B", "Errors", "A called B", "B called A", "Test images of A and B"],
        [[labels[row["pair"][0]], labels[row["pair"][1]], row["errors"], row["firstAsSecond"], row["secondAsFirst"],
          row["imagesInPair"]] for row in test["confusedPairs"]])))

    parts.append(section("Calibration on the test split", table(
        ["Top-1 probability", "Images", "Share of images", "Top-1 correct"],
        [[probability_range(row), row["images"], percent(row["share"]), percent(row["top1Correct"])]
         for row in test["calibration"]])))

    validation = {row["threshold"]: row for row in metrics["validation"]["thresholds"]}
    parts.append(section("Precision above a top-1 probability threshold", table(
        ["Threshold", "Validation coverage", "Validation precision", "Test coverage", "Test precision", "Test images"],
        [[f"{row['threshold']:.2f}", percent(validation[row["threshold"]]["coverage"]),
          percent(validation[row["threshold"]]["precision"]), percent(row["coverage"]), percent(row["precision"]),
          row["images"]] for row in test["thresholds"]])))

    validation_alternatives = metrics["validation"]["alternatives"]
    parts.append(section("How often a second or third candidate is the true breed", table(
        ["Candidate probability", "Test candidates", "Test: is the true breed", "Validation candidates",
         "Validation: is the true breed"],
        [[probability_range(row), row["candidates"], percent(row["isTrueBreed"]), other["candidates"],
          percent(other["isTrueBreed"])] for row, other in zip(test["alternatives"], validation_alternatives)])))

    if "mixedBreedDogs" in metrics:
        mixed = metrics["mixedBreedDogs"]["topProbability"]
        dogs = test["topProbabilityBySpecies"]["dog"]
        parts.append(section("Top-1 probability: held-out mixed-breed dogs against test dogs", table(
            ["Top-1 probability", "Mixed-breed dogs", "Test dogs of known breeds"],
            [[probability_range(row), percent(row["share"]), percent(other["share"])]
             for row, other in zip(mixed["histogram"], dogs["histogram"])]) + "\n\n" + table(
            ["Statistic", "Mixed-breed dogs", "Test dogs of known breeds"],
            [["Images", mixed["count"], dogs["count"]], ["Mean", number(mixed["mean"]), number(dogs["mean"])]]
            + [[f"Percentile {share}", number(mixed["percentiles"][share]), number(dogs["percentiles"][share])]
               for share in mixed["percentiles"]]
            + [[f"Share at or above {threshold}", percent(mixed["shareAtOrAbove"][threshold]),
                percent(dogs["shareAtOrAbove"][threshold])] for threshold in mixed["shareAtOrAbove"]])))
        parts.append(section("How well top-1 probability separates the two groups", table(
            ["Measure", "Chance that a random test dog of a known breed scores higher than a random mixed-breed dog"],
            [["Top-1 probability", percent(metrics["mixedBreedDogs"]["chanceKnownBreedDogScoresHigher"])],
             ["Top-1 minus top-2 probability", percent(metrics["mixedBreedDogs"]["chanceKnownBreedDogHasWiderMargin"])]])))
        parts.append(section("Breeds most often suggested for mixed-breed dogs", table(
            ["Suggested breed", "Images"],
            [[labels[class_id], count] for class_id, count in metrics["mixedBreedDogs"]["mostPredicted"]])))

    if "quality" in metrics:
        quality = metrics["quality"]
        by_source = quality["testThresholdsBySource"]
        parts.append(section("Precision above a threshold, by image source (test split)", table(
            ["Threshold", "Oxford coverage", "Oxford precision", "Commons coverage", "Commons precision"],
            [[f"{row['threshold']:.2f}", percent(row["coverage"]), percent(row["precision"]), percent(other["coverage"]),
              percent(other["precision"])] for row, other in zip(by_source["oxford"], by_source["commons"])])))
        measures = [("Animal box area fraction", "datasetBoxAreaFraction", 3),
                    ("Mean luminance of the crop", "datasetMeanLuminance", 3),
                    ("Sharpness of the crop", "datasetSharpness", 0)]
        parts.append(section("Photo measures across the images used", table(
            ["Measure", "Images"] + [f"P{share}" for share in quality["datasetSharpness"]["percentiles"]],
            [[name, quality[key]["count"]] + [number(value, digits) for value in quality[key]["percentiles"].values()]
             for name, key, digits in measures])))
        parts.append(section("Darkest classes by crop luminance", table(
            ["Class", "5th percentile", "Median"],
            [[labels[class_id], number(low), number(median)]
             for class_id, low, median in quality["meanLuminanceByClassLowest"]])))
        for title, key, digits in [
            ("Test accuracy by animal box area fraction", "testAccuracyByBoxAreaFraction", 2),
            ("Test accuracy by number of frame edges the animal box touches", "testAccuracyByEdgesTouched", 0),
            ("Test accuracy by sharpness, five equal groups", "testAccuracyBySharpness", 0),
            ("Test accuracy by crop luminance, five equal groups", "testAccuracyByMeanLuminance", 2),
        ]:
            parts.append(section(title, table(
                ["From", "To", "Images", "Top-1", "Top-3", "Median top-1 probability"],
                [[number(row["from"], digits), number(row["to"], digits), row["images"], percent(row["top1"]),
                  percent(row["top3"]), number(row["medianTopProbability"])] for row in quality[key]])))

    if "degraded" in metrics:
        strong = str(metrics.get("outcomes", {}).get("thresholds", {}).get("strong", 0.9))
        rows = [["none", "", number(metrics["test"]["topProbability"]["percentiles"]["50"]), "", "",
                 percent(test["overall"]["top1"]), percent(test["overall"]["top3"]),
                 percent(metrics["test"]["topProbability"]["shareAtOrAbove"].get(strong))]]
        for row in metrics["degraded"]:
            rows.append([
                "darkened" if row["kind"] == "brightness" else "blurred", number(row["amount"]),
                number(row["medianTopProbability"]), number(row["medianMeanLuminance"], 3),
                number(row["medianSharpness"], 0), percent(row["top1"]), percent(row["top3"]),
                percent(row["topProbabilityShareAtOrAbove"].get(strong)),
            ])
        parts.append(section("Test split after darkening or blurring", table(
            ["Change", "Amount", "Median top-1 probability", "Median crop luminance", "Median sharpness", "Top-1",
             "Top-3", f"Share with top-1 probability at or above {strong}"], rows)))

    if "outcomes" in metrics:
        outcomes = metrics["outcomes"]
        names = [("strongMatch", "Strong match"), ("possible", "Possible"),
                 ("probablyMixed", "No single breed stands out"), ("notEnoughToGoOn", "Very flat probabilities")]
        groups = [("Test, all", outcomes["test"]), ("Test, cats", outcomes["testBySpecies"]["cat"]),
                  ("Test, dogs", outcomes["testBySpecies"]["dog"]), ("Validation, all", outcomes["validation"])]
        if "mixedBreedDogs" in outcomes:
            groups.append(("Held-out mixed-breed dogs", outcomes["mixedBreedDogs"]))
        rows = []
        for group, data in groups:
            for key, name in names:
                row = data[key]
                known = not group.startswith("Held-out")
                rows.append([group, name, row["images"], percent(row["share"]),
                             percent(row["top1"]) if known else "n/a", percent(row["top3"]) if known else "n/a"])
        parts.append(section("Outcomes with the proposed thresholds", table(
            ["Set", "Outcome", "Images", "Share", "Top-1 correct", "True breed in top 3"], rows)))

    pathlib.Path(arguments.output).write_text("\n".join(parts))
    print(f"wrote {arguments.output}")


if __name__ == "__main__":
    main()
