import argparse
import json
import pathlib
import random


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", required=True)
    parser.add_argument("--data", required=True)
    parser.add_argument("--count", type=int, default=10)
    arguments = parser.parse_args()
    data_root = pathlib.Path(arguments.data).resolve()
    config = json.loads(pathlib.Path(arguments.config).read_text())
    species = {entry["id"]: entry["species"] for entry in config["classes"]}
    test = json.loads((data_root / "split" / "split.json").read_text())["splits"]["test"]
    source_by_crop = {}
    for class_id in test:
        for line in (data_root / "crops-manifest" / f"{class_id}.jsonl").read_text().splitlines():
            record = json.loads(line)
            if record.get("cropFile"):
                source_by_crop[record["cropFile"]] = record["sourceFile"]
    generator = random.Random(7)
    class_ids = sorted(test)
    generator.shuffle(class_ids)
    wanted = {"cat": arguments.count // 2, "dog": arguments.count - arguments.count // 2}
    for class_id in class_ids:
        if wanted[species[class_id]] == 0:
            continue
        crop = generator.choice(sorted(test[class_id]))
        wanted[species[class_id]] -= 1
        print(f"{data_root / source_by_crop[crop]}={class_id}")


if __name__ == "__main__":
    main()
