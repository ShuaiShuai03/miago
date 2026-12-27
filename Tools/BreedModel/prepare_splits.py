import argparse
import collections
import csv
import json
import pathlib
import random
import re

SEED = 20261227
DUPLICATE_HAMMING_DISTANCE = 4
MAXIMUM_IMAGES_PER_CLASS = 300
EDGE_TOLERANCE_FRACTION = 0.01
EXCLUDED_LICENCE_CODES = {"cc-by-sa-1.0"}
SPLIT_NAMES = ["train", "validation", "test"]
SPLIT_FRACTIONS = [0.8, 0.1, 0.1]
NON_ALPHANUMERIC = re.compile(r"[^a-z]+")


def read_jsonl(path):
    if not path.exists():
        return []
    return [json.loads(line) for line in path.read_text().splitlines() if line.strip()]


def series_key(record, metadata):
    if record["source"] != "commons" or metadata is None:
        return record["cropFile"]
    title = metadata["title"].split(":", 1)[-1].rsplit(".", 1)[0].lower()
    stem = NON_ALPHANUMERIC.sub(" ", title).strip()
    author = NON_ALPHANUMERIC.sub(" ", metadata.get("artist", "").lower()).strip()
    return f"{author}|{stem}"


def edges_touched(record):
    left, top, width, height = record["box"]
    tolerance_x = EDGE_TOLERANCE_FRACTION * record["imageWidth"]
    tolerance_y = EDGE_TOLERANCE_FRACTION * record["imageHeight"]
    return sum([
        left <= tolerance_x,
        top <= tolerance_y,
        left + width >= record["imageWidth"] - tolerance_x,
        top + height >= record["imageHeight"] - tolerance_y,
    ])


def find_duplicates(records):
    kept = []
    dropped = {}
    ambiguous = set()
    for record in records:
        value = record["hash"]
        match = None
        for other in kept:
            if (value ^ other["hash"]).bit_count() <= DUPLICATE_HAMMING_DISTANCE:
                match = other
                break
        if match is None:
            kept.append(record)
            continue
        dropped[record["cropFile"]] = match["cropFile"]
        both_training = record["role"] == "train" and match["role"] == "train"
        if both_training and record["classId"] != match["classId"]:
            ambiguous.add(match["cropFile"])
    return dropped, ambiguous


def split_groups(groups, generator):
    total = sum(len(members) for members in groups)
    targets = [fraction * total for fraction in SPLIT_FRACTIONS]
    assigned = [[] for _ in SPLIT_NAMES]
    order = list(groups)
    generator.shuffle(order)
    order.sort(key=len, reverse=True)
    for members in order:
        deficits = [targets[index] - len(assigned[index]) for index in range(len(SPLIT_NAMES))]
        if len(members) > 1:
            choice = 0 if deficits[0] >= len(members) else max(range(len(SPLIT_NAMES)), key=lambda index: deficits[index])
        else:
            choice = max(range(len(SPLIT_NAMES)), key=lambda index: deficits[index] / targets[index] if targets[index] else 0)
        assigned[choice].extend(members)
    return assigned


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", required=True)
    parser.add_argument("--data", required=True)
    parser.add_argument("--attribution", required=True)
    arguments = parser.parse_args()
    config = json.loads(pathlib.Path(arguments.config).read_text())
    data_root = pathlib.Path(arguments.data).resolve()
    minimum = config["minimumImagesPerClass"]
    generator = random.Random(SEED)

    records = []
    metadata_by_source = {}
    summary = collections.OrderedDict()
    for entry in config["classes"]:
        class_id = entry["id"]
        role = entry.get("role", "train")
        for metadata in read_jsonl(data_root / "commons" / "meta" / f"{class_id}.jsonl"):
            metadata_by_source[f"commons/images/{class_id}/{metadata['file']}"] = metadata
        manifest = read_jsonl(data_root / "crops-manifest" / f"{class_id}.jsonl")
        statuses = collections.Counter(record["status"] for record in manifest)
        sources = collections.Counter(record["source"] for record in manifest)
        summary[class_id] = {
            "label": entry["label"], "species": entry["species"], "role": role,
            "sourceImages": dict(sources), "detection": dict(statuses),
        }
        info = summary[class_id]
        info["licenceExcluded"] = 0
        for record in manifest:
            if record["status"] != "kept":
                continue
            metadata = metadata_by_source.get(record["sourceFile"])
            if metadata is not None and metadata.get("licenceCode") in EXCLUDED_LICENCE_CODES:
                info["licenceExcluded"] += 1
                continue
            record["role"] = role
            record["hash"] = int(record["differenceHash"], 16)
            records.append(record)

    records.sort(key=lambda record: (record["role"] != "train", record["classId"], record["cropFile"]))
    dropped, ambiguous = find_duplicates(records)
    for class_id in summary:
        summary[class_id]["nearDuplicatesRemoved"] = 0
    survivors = []
    for record in records:
        if record["cropFile"] in dropped or record["cropFile"] in ambiguous:
            summary[record["classId"]]["nearDuplicatesRemoved"] += 1
            continue
        survivors.append(record)

    by_class = collections.defaultdict(list)
    for record in survivors:
        by_class[record["classId"]].append(record)

    split = {name: {} for name in SPLIT_NAMES}
    held_out = {}
    dropped_classes = []
    used = []
    for entry in config["classes"]:
        class_id = entry["id"]
        role = entry.get("role", "train")
        members = by_class.get(class_id, [])
        info = summary[class_id]
        info["afterDeduplication"] = len(members)
        if role != "train":
            held_out[class_id] = sorted(record["cropFile"] for record in members)
            info["used"] = len(members)
            used.extend((record, "evaluation-only") for record in members)
            continue
        if len(members) > MAXIMUM_IMAGES_PER_CLASS:
            members = generator.sample(members, MAXIMUM_IMAGES_PER_CLASS)
        info["used"] = len(members)
        if len(members) < minimum:
            info["dropped"] = f"only {len(members)} usable images, minimum is {minimum}"
            dropped_classes.append(class_id)
            continue
        grouped = collections.defaultdict(list)
        for record in sorted(members, key=lambda record: record["cropFile"]):
            grouped[series_key(record, metadata_by_source.get(record["sourceFile"]))].append(record)
        parts = split_groups(list(grouped.values()), generator)
        for name, part in zip(SPLIT_NAMES, parts):
            split[name][class_id] = sorted(record["cropFile"] for record in part)
            info[name] = len(part)
            used.extend((record, name) for record in part)

    output = data_root / "split"
    output.mkdir(parents=True, exist_ok=True)
    (output / "split.json").write_text(json.dumps({"splits": split, "heldOut": held_out}, indent=1) + "\n")
    quality = {}
    for record, use in used:
        quality[record["cropFile"]] = {
            "classId": record["classId"], "use": use, "source": record["source"],
            "boxAreaFraction": record["boxAreaFraction"], "meanLuminance": record["meanLuminance"],
            "fullImageMeanLuminance": record["fullImageMeanLuminance"], "sharpness": record["sharpness"],
            "detectionConfidence": record["detectionConfidence"],
            "edgesTouched": edges_touched(record),
        }
    (output / "quality.json").write_text(json.dumps(quality, indent=1) + "\n")
    totals = {name: sum(len(files) for files in split[name].values()) for name in SPLIT_NAMES}
    report = {
        "seed": SEED, "duplicateHammingDistance": DUPLICATE_HAMMING_DISTANCE,
        "maximumImagesPerClass": MAXIMUM_IMAGES_PER_CLASS, "minimumImagesPerClass": minimum,
        "classCount": len(split["train"]), "droppedClasses": dropped_classes,
        "totals": totals, "heldOut": {key: len(value) for key, value in held_out.items()},
        "classes": summary,
    }
    (output / "summary.json").write_text(json.dumps(report, indent=1) + "\n")

    labels = {entry["id"]: entry["label"] for entry in config["classes"]}
    rows = []
    for record, use in used:
        metadata = metadata_by_source.get(record["sourceFile"])
        if record["source"] != "commons" or metadata is None:
            continue
        rows.append([
            labels[record["classId"]], metadata["title"], metadata.get("artist", "") or metadata.get("credit", ""),
            metadata.get("licenceShortName", ""), metadata.get("licenceUrl", ""), metadata.get("pageUrl", ""), use,
        ])
    rows.sort()
    with open(arguments.attribution, "w", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["breed", "file_title", "author", "licence", "licence_url", "file_page_url", "use"])
        writer.writerows(rows)

    print(f"classes kept: {len(split['train'])}, dropped: {dropped_classes}")
    print(f"images: {totals}, held out: {report['heldOut']}, attribution rows: {len(rows)}")


if __name__ == "__main__":
    main()
