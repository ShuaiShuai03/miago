import argparse
import collections
import json
import math
import pathlib
import statistics

PROBABILITY_EDGES = [0.0, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95, 1.000001]
ALTERNATIVE_EDGES = [0.0, 0.02, 0.05, 0.10, 0.15, 0.20, 0.30, 0.50, 1.000001]
THRESHOLD_GRID = [0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80, 0.85, 0.90, 0.95]
AREA_EDGES = [0.0, 0.05, 0.10, 0.20, 0.40, 0.60, 1.000001]
PERCENTILES = [1, 2, 5, 10, 25, 50, 75, 90]


def read_predictions(path, species_by_class, gate):
    records = []
    for line in pathlib.Path(path).read_text().splitlines():
        if not line.strip():
            continue
        raw = json.loads(line)
        species = species_by_class[raw["label"]]
        probabilities = raw["probabilities"]
        if gate:
            probabilities = {key: value for key, value in probabilities.items() if species_by_class[key] == species}
            total = sum(probabilities.values())
            probabilities = {key: value / total for key, value in probabilities.items()} if total > 0 else probabilities
        ranked = sorted(probabilities.items(), key=lambda pair: (-pair[1], pair[0]))
        records.append({
            "file": raw["file"], "label": raw["label"], "species": species, "ranked": ranked,
            "meanLuminance": raw["meanLuminance"], "sharpness": raw["sharpness"],
        })
    return records


def rate(hits, count):
    return round(hits / count, 4) if count else None


def accuracy(records):
    count = len(records)
    top1 = sum(1 for record in records if record["ranked"][0][0] == record["label"])
    top3 = sum(1 for record in records if record["label"] in [name for name, _ in record["ranked"][:3]])
    return {"images": count, "top1": rate(top1, count), "top3": rate(top3, count)}


def per_class(records):
    grouped = collections.defaultdict(list)
    for record in records:
        grouped[record["label"]].append(record)
    return {label: accuracy(members) for label, members in sorted(grouped.items())}


def confusions(records, limit):
    directed = collections.Counter()
    totals = collections.Counter(record["label"] for record in records)
    for record in records:
        predicted = record["ranked"][0][0]
        if predicted != record["label"]:
            directed[(record["label"], predicted)] += 1
    pairs = collections.Counter()
    for (actual, predicted), count in directed.items():
        pairs[tuple(sorted([actual, predicted]))] += count
    rows = []
    for (first, second), count in pairs.most_common(limit):
        rows.append({
            "pair": [first, second], "errors": count,
            "firstAsSecond": directed[(first, second)], "secondAsFirst": directed[(second, first)],
            "imagesInPair": totals[first] + totals[second],
        })
    return rows


def calibration(records):
    rows = []
    for low, high in zip(PROBABILITY_EDGES, PROBABILITY_EDGES[1:]):
        members = [record for record in records if low <= record["ranked"][0][1] < high]
        hits = sum(1 for record in members if record["ranked"][0][0] == record["label"])
        rows.append({
            "from": low, "to": min(high, 1.0), "images": len(members),
            "share": rate(len(members), len(records)), "top1Correct": rate(hits, len(members)),
        })
    return rows


def threshold_table(records):
    rows = []
    for threshold in THRESHOLD_GRID:
        members = [record for record in records if record["ranked"][0][1] >= threshold]
        hits = sum(1 for record in members if record["ranked"][0][0] == record["label"])
        rows.append({
            "threshold": threshold, "images": len(members), "coverage": rate(len(members), len(records)),
            "precision": rate(hits, len(members)),
        })
    return rows


def alternative_calibration(records):
    rows = []
    for low, high in zip(ALTERNATIVE_EDGES, ALTERNATIVE_EDGES[1:]):
        count = 0
        hits = 0
        for record in records:
            for name, probability in record["ranked"][1:3]:
                if low <= probability < high:
                    count += 1
                    hits += name == record["label"]
        rows.append({"from": low, "to": min(high, 1.0), "candidates": count, "isTrueBreed": rate(hits, count)})
    return rows


def percentile(values, share):
    if not values:
        return None
    ordered = sorted(values)
    position = (len(ordered) - 1) * share / 100
    lower = math.floor(position)
    upper = math.ceil(position)
    return round(ordered[lower] + (ordered[upper] - ordered[lower]) * (position - lower), 4)


def distribution(values):
    return {
        "count": len(values),
        "mean": round(statistics.fmean(values), 4) if values else None,
        "percentiles": {str(share): percentile(values, share) for share in PERCENTILES},
    }


def top_probability_distribution(records):
    values = [record["ranked"][0][1] for record in records]
    result = distribution(values)
    result["shareAtOrAbove"] = {
        str(threshold): rate(sum(1 for value in values if value >= threshold), len(values))
        for threshold in THRESHOLD_GRID
    }
    result["histogram"] = [
        {"from": low, "to": min(high, 1.0), "share": rate(sum(1 for value in values if low <= value < high), len(values))}
        for low, high in zip(PROBABILITY_EDGES, PROBABILITY_EDGES[1:])
    ]
    return result


def separation(known, unknown):
    wins = 0.0
    ordered = sorted(unknown)
    total = len(known) * len(unknown)
    if not total:
        return None
    for value in known:
        low, high = 0, len(ordered)
        while low < high:
            middle = (low + high) // 2
            if ordered[middle] < value:
                low = middle + 1
            else:
                high = middle
        below = low
        high = len(ordered)
        while low < high:
            middle = (low + high) // 2
            if ordered[middle] <= value:
                low = middle + 1
            else:
                high = middle
        wins += below + (low - below) / 2
    return round(wins / total, 4)


def bucket_accuracy(records, key, edges):
    rows = []
    for low, high in zip(edges, edges[1:]):
        members = [record for record in records if record.get(key) is not None and low <= record[key] < high]
        row = accuracy(members)
        row.update({"from": low, "to": high, "medianTopProbability": percentile([m["ranked"][0][1] for m in members], 50)})
        rows.append(row)
    return rows


def quantile_edges(values, parts):
    ordered = sorted(values)
    edges = [ordered[0]]
    for index in range(1, parts):
        edges.append(ordered[min(len(ordered) - 1, index * len(ordered) // parts)])
    edges.append(ordered[-1] + 1e-9)
    return edges


def outcome(record, thresholds):
    top = record["ranked"][0][1]
    if top >= thresholds["strong"]:
        return "strongMatch"
    if top < thresholds["flatBelow"]:
        return "notEnoughToGoOn"
    if top < thresholds["mixedBelow"]:
        return "probablyMixed"
    return "possible"


def outcome_table(records, thresholds):
    grouped = collections.defaultdict(list)
    for record in records:
        grouped[outcome(record, thresholds)].append(record)
    rows = {}
    for name in ["strongMatch", "possible", "probablyMixed", "notEnoughToGoOn"]:
        members = grouped.get(name, [])
        row = accuracy(members)
        row["share"] = rate(len(members), len(records))
        rows[name] = row
    return rows


def degraded_runs(directory, species_by_class, gate):
    runs = []
    for path in sorted(pathlib.Path(directory).glob("*.jsonl")):
        kind, _, amount = path.stem.partition("-")
        records = read_predictions(path, species_by_class, gate)
        row = accuracy(records)
        row.update({
            "kind": kind, "amount": float(amount),
            "medianMeanLuminance": percentile([record["meanLuminance"] for record in records], 50),
            "medianSharpness": percentile([record["sharpness"] for record in records], 50),
            "medianTopProbability": percentile([record["ranked"][0][1] for record in records], 50),
            "topProbabilityShareAtOrAbove": {
                str(threshold): rate(sum(1 for record in records if record["ranked"][0][1] >= threshold), len(records))
                for threshold in THRESHOLD_GRID
            },
        })
        runs.append(row)
    runs.sort(key=lambda row: (row["kind"], row["amount"]))
    return runs


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--classes", required=True)
    parser.add_argument("--validation", required=True)
    parser.add_argument("--test", required=True)
    parser.add_argument("--mixed")
    parser.add_argument("--quality")
    parser.add_argument("--degraded")
    parser.add_argument("--thresholds")
    parser.add_argument("--ungated", action="store_true")
    parser.add_argument("--output", required=True)
    arguments = parser.parse_args()
    config = json.loads(pathlib.Path(arguments.classes).read_text())
    species_by_class = {entry["id"]: entry["species"] for entry in config["classes"]}
    gate = not arguments.ungated
    validation = read_predictions(arguments.validation, species_by_class, gate)
    test = read_predictions(arguments.test, species_by_class, gate)
    report = {
        "speciesGated": gate,
        "test": {
            "overall": accuracy(test),
            "bySpecies": {
                species: accuracy([record for record in test if record["species"] == species])
                for species in ["cat", "dog"]
            },
            "perClass": per_class(test),
            "confusedPairs": confusions(test, 20),
            "calibration": calibration(test),
            "thresholds": threshold_table(test),
            "alternatives": alternative_calibration(test),
            "topProbability": top_probability_distribution(test),
            "topProbabilityBySpecies": {
                species: top_probability_distribution([record for record in test if record["species"] == species])
                for species in ["cat", "dog"]
            },
        },
        "validation": {
            "overall": accuracy(validation),
            "calibration": calibration(validation),
            "thresholds": threshold_table(validation),
            "alternatives": alternative_calibration(validation),
        },
    }
    mixed = []
    if arguments.mixed:
        mixed = read_predictions(arguments.mixed, species_by_class, gate)
        predicted = collections.Counter(record["ranked"][0][0] for record in mixed)
        test_dogs = [record for record in test if record["species"] == "dog"]
        report["mixedBreedDogs"] = {
            "topProbability": top_probability_distribution(mixed),
            "chanceKnownBreedDogScoresHigher": separation(
                [record["ranked"][0][1] for record in test_dogs], [record["ranked"][0][1] for record in mixed]),
            "chanceKnownBreedDogHasWiderMargin": separation(
                [record["ranked"][0][1] - record["ranked"][1][1] for record in test_dogs],
                [record["ranked"][0][1] - record["ranked"][1][1] for record in mixed]),
            "mostPredicted": predicted.most_common(10),
        }
    if arguments.quality:
        quality = json.loads(pathlib.Path(arguments.quality).read_text())
        for record in test:
            record["boxAreaFraction"] = quality.get(record["file"], {}).get("boxAreaFraction")
            record["edgesTouched"] = quality.get(record["file"], {}).get("edgesTouched")
            record["source"] = quality.get(record["file"], {}).get("source")
        used = [value for value in quality.values() if value["use"] in ("train", "validation", "test")]
        report["quality"] = {
            "datasetBoxAreaFraction": distribution([value["boxAreaFraction"] for value in used]),
            "datasetMeanLuminance": distribution([value["meanLuminance"] for value in used]),
            "datasetSharpness": distribution([value["sharpness"] for value in used]),
            "meanLuminanceByClassLowest": sorted(
                ((class_id, percentile(values, 5), percentile(values, 50)) for class_id, values in (
                    (class_id, [value["meanLuminance"] for value in used if value["classId"] == class_id])
                    for class_id in sorted({value["classId"] for value in used})
                )), key=lambda row: row[1])[:8],
            "testAccuracyByBoxAreaFraction": bucket_accuracy(test, "boxAreaFraction", AREA_EDGES),
            "testAccuracyByEdgesTouched": bucket_accuracy(test, "edgesTouched", [0, 1, 2, 3, 4, 5]),
            "testAccuracyBySource": {
                source: accuracy([record for record in test if record.get("source") == source])
                for source in ["oxford", "commons"]
            },
            "testThresholdsBySource": {
                source: threshold_table([record for record in test if record.get("source") == source])
                for source in ["oxford", "commons"]
            },
            "testAccuracyBySharpness": bucket_accuracy(
                test, "sharpness", quantile_edges([record["sharpness"] for record in test], 5)),
            "testAccuracyByMeanLuminance": bucket_accuracy(
                test, "meanLuminance", quantile_edges([record["meanLuminance"] for record in test], 5)),
        }
    if arguments.degraded:
        report["degraded"] = degraded_runs(arguments.degraded, species_by_class, gate)
    if arguments.thresholds:
        threshold_file = json.loads(pathlib.Path(arguments.thresholds).read_text())
        thresholds = {
            "strong": threshold_file["thresholds"]["strong"],
            "mixedBelow": threshold_file["thresholds"]["mixedBelow"],
            "flatBelow": threshold_file["extra"]["flatBelow"],
        }
        report["outcomes"] = {
            "thresholds": thresholds,
            "test": outcome_table(test, thresholds),
            "testBySpecies": {
                species: outcome_table([record for record in test if record["species"] == species], thresholds)
                for species in ["cat", "dog"]
            },
            "validation": outcome_table(validation, thresholds),
        }
        if mixed:
            report["outcomes"]["mixedBreedDogs"] = outcome_table(mixed, thresholds)
    pathlib.Path(arguments.output).write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps({"gated": gate, "test": report["test"]["overall"], "bySpecies": report["test"]["bySpecies"]}))


if __name__ == "__main__":
    main()
