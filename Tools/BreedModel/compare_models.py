import argparse
import json
import math
import pathlib


def summarise(path, species_by_class):
    count = 0
    top1 = 0
    top3 = 0
    species_counts = {}
    species_hits = {}
    loss = 0.0
    confident = 0
    confident_hits = 0
    for line in pathlib.Path(path).read_text().splitlines():
        if not line.strip():
            continue
        record = json.loads(line)
        species = species_by_class[record["label"]]
        gated = {key: value for key, value in record["probabilities"].items() if species_by_class[key] == species}
        total = sum(gated.values())
        ranked = sorted(((value / total, key) for key, value in gated.items()), reverse=True)
        count += 1
        top1 += ranked[0][1] == record["label"]
        species_counts[species] = species_counts.get(species, 0) + 1
        species_hits[species] = species_hits.get(species, 0) + (ranked[0][1] == record["label"])
        top3 += record["label"] in [key for _, key in ranked[:3]]
        loss -= math.log(max(gated.get(record["label"], 0.0) / total, 1e-12))
        if ranked[0][0] >= 0.9:
            confident += 1
            confident_hits += ranked[0][1] == record["label"]
    return {
        "images": count, "top1": round(top1 / count, 4), "top3": round(top3 / count, 4),
        "top1BySpecies": {
            key: [species_counts[key], round(species_hits[key] / species_counts[key], 4)] for key in sorted(species_counts)
        },
        "logLoss": round(loss / count, 4),
        "shareAtOrAbove0.9": round(confident / count, 4),
        "precisionAtOrAbove0.9": round(confident_hits / confident, 4) if confident else None,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--classes", required=True)
    parser.add_argument("predictions", nargs="+")
    arguments = parser.parse_args()
    config = json.loads(pathlib.Path(arguments.classes).read_text())
    species_by_class = {entry["id"]: entry["species"] for entry in config["classes"]}
    for path in arguments.predictions:
        print(pathlib.Path(path).name, json.dumps(summarise(path, species_by_class)))


if __name__ == "__main__":
    main()
