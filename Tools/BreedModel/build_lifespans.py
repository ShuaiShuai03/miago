import argparse
import html
import json
import pathlib
import re
import zipfile

CELL_TEXT = re.compile(r"<w:t(?: [^>]*)?>(.*?)</w:t>", re.DOTALL)
NON_ALPHANUMERIC = re.compile(r"[^a-z0-9]+")


def cell_text(fragment):
    return html.unescape("".join(CELL_TEXT.findall(fragment))).strip()


def table_rows(document_path):
    with zipfile.ZipFile(document_path) as archive:
        document = archive.read("word/document.xml").decode("utf-8")
    table = re.search(r"<w:tbl>.*?</w:tbl>", document, re.DOTALL).group(0)
    rows = []
    for row in re.findall(r"<w:tr[ >].*?</w:tr>", table, re.DOTALL):
        rows.append([cell_text(cell) for cell in re.findall(r"<w:tc>.*?</w:tc>", row, re.DOTALL)])
    return rows


def normalise(name):
    return NON_ALPHANUMERIC.sub(" ", name.lower()).strip()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--table", required=True)
    parser.add_argument("--size-table")
    parser.add_argument("--cache", required=True)
    parser.add_argument("--rules", required=True)
    parser.add_argument("--output", required=True)
    arguments = parser.parse_args()
    cache = json.loads(pathlib.Path(arguments.cache).read_text())
    aliases = json.loads(pathlib.Path(arguments.rules).read_text())["lifespanNameAliases"]
    by_label = {}
    for item, species in cache["species"].items():
        if species != "dog":
            continue
        label = cache["entities"].get(item, {}).get("labels", {}).get("en", {}).get("value")
        if label:
            by_label.setdefault(normalise(label), []).append(item)
    rows = table_rows(arguments.table)
    header = rows[0]
    median_column = header.index("Median Survival")
    matched = {}
    unmatched = []
    crossbreed = None
    for row in rows[1:]:
        name = row[0]
        median = float(row[median_column])
        if name == "Crossbreed":
            crossbreed = median
            continue
        item = aliases.get(name)
        if item is None:
            candidates = by_label.get(normalise(name), [])
            item = candidates[0] if len(candidates) == 1 else None
        if item == "":
            item = None
        if item is None:
            unmatched.append(name)
            continue
        matched[item] = {"medianLifespanYears": median, "sourceName": name}
    output = {
        "source": "McMillan et al. 2024, Scientific Reports 14:531, Supplementary Table 3 (CC BY 4.0)",
        "doi": "10.1038/s41598-023-50458-w",
        "crossbreedMedianLifespanYears": crossbreed,
        "byWikidataId": matched,
        "unmatched": unmatched,
    }
    pathlib.Path(arguments.output).write_text(json.dumps(output, ensure_ascii=False, indent=1) + "\n")
    print(f"rows: {len(rows) - 1}, matched: {len(matched)}, crossbreed median: {crossbreed}")
    print("unmatched:", unmatched)


if __name__ == "__main__":
    main()
