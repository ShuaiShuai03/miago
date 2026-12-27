import argparse
import json
import pathlib
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

USER_AGENT = "pet-breed-dataset-builder/1.0"
SPARQL_URL = "https://query.wikidata.org/sparql"
WIKIDATA_API = "https://www.wikidata.org/w/api.php"
WIKIPEDIA_API = "https://en.wikipedia.org/w/api.php"
BREED_CLASSES = {"dog": "Q39367", "cat": "Q43577"}
CHINESE_LABEL_ORDER = ["zh-hans", "zh-cn", "zh"]
EXTENDED_CHINESE_LABEL_ORDER = ["zh-hans", "zh-cn", "zh", "zh-sg", "zh-my", "zh-hant", "zh-tw", "zh-hk", "zh-mo"]
NOT_A_LIVING_BREED = re.compile(r"extinct|mytholog|mythical", re.IGNORECASE)
LATIN_OR_DIGIT = re.compile(r"[A-Za-z0-9]")


def fetch_json(url, parameters, post=False):
    encoded = urllib.parse.urlencode(parameters)
    for attempt in range(1, 7):
        if post:
            request = urllib.request.Request(url, data=encoded.encode(), headers={
                "User-Agent": USER_AGENT, "Accept": "application/sparql-results+json",
            })
        else:
            request = urllib.request.Request(url + "?" + encoded, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                return json.loads(response.read())
        except urllib.error.HTTPError as error:
            retry_after = error.headers.get("Retry-After", "")
            wait = int(retry_after) if retry_after.isdigit() else 15 * attempt
            print(f"http {error.code}, waiting {wait}s", file=sys.stderr)
            time.sleep(min(wait, 120))
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            print(f"network error {error}", file=sys.stderr)
            time.sleep(10 * attempt)
    raise SystemExit(f"request failed: {url}")


def breed_items(class_id):
    query = f"SELECT DISTINCT ?item WHERE {{ ?item wdt:P31/wdt:P279* wd:{class_id} . }}"
    result = fetch_json(SPARQL_URL, {"query": query}, post=True)
    return sorted(binding["item"]["value"].rsplit("/", 1)[1] for binding in result["results"]["bindings"])


def entities(item_ids):
    found = {}
    for start in range(0, len(item_ids), 50):
        batch = item_ids[start:start + 50]
        result = fetch_json(WIKIDATA_API, {
            "action": "wbgetentities", "ids": "|".join(batch), "format": "json",
            "props": "labels|descriptions|claims|sitelinks",
        })
        found.update(result.get("entities", {}))
        time.sleep(1.0)
    return found


def extinct_items(categories):
    items = set()
    for category in categories:
        continuation = {}
        while True:
            result = fetch_json(WIKIPEDIA_API, dict({
                "action": "query", "generator": "categorymembers", "gcmtitle": category, "gcmlimit": "500",
                "gcmnamespace": "0", "prop": "pageprops", "ppprop": "wikibase_item", "format": "json",
                "formatversion": "2",
            }, **continuation))
            for page in result.get("query", {}).get("pages", []):
                item = page.get("pageprops", {}).get("wikibase_item")
                if item:
                    items.add(item)
            if "continue" not in result:
                break
            continuation = result["continue"]
            time.sleep(1.0)
    return items


def claim_ids(entity, property_id):
    values = []
    for claim in entity.get("claims", {}).get(property_id, []):
        value = claim.get("mainsnak", {}).get("datavalue", {}).get("value", {})
        if isinstance(value, dict) and "id" in value:
            values.append(value["id"])
    return values


def label(entity, language):
    return entity.get("labels", {}).get(language, {}).get("value", "").strip()


def chinese_candidates(entity, order):
    names = []
    for language in order:
        name = label(entity, language)
        if name and not LATIN_OR_DIGIT.search(name) and name not in names:
            names.append(name)
    return names


def simplify(names, tool):
    if not names:
        return []
    completed = subprocess.run([tool], input="\n".join(names) + "\n", capture_output=True, text=True, check=True)
    return completed.stdout.splitlines()


def english_name(text):
    return text[:1].upper() + text[1:]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--classes", required=True)
    parser.add_argument("--rules", required=True)
    parser.add_argument("--simplify-tool", required=True)
    parser.add_argument("--lifespans")
    parser.add_argument("--cache", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--report", required=True)
    arguments = parser.parse_args()
    rules = json.loads(pathlib.Path(arguments.rules).read_text())
    class_config = json.loads(pathlib.Path(arguments.classes).read_text())
    cache_path = pathlib.Path(arguments.cache)

    if cache_path.exists():
        cache = json.loads(cache_path.read_text())
    else:
        species_by_item = {}
        for species, class_id in BREED_CLASSES.items():
            for item in breed_items(class_id):
                species_by_item.setdefault(item, species)
            time.sleep(2.0)
        for item, species in rules["extraItems"].items():
            species_by_item.setdefault(item, species)
        cache = {
            "retrieved": time.strftime("%Y-%m-%d"),
            "species": species_by_item,
            "entities": entities(sorted(species_by_item)),
            "extinct": sorted(extinct_items(rules["extinctCategories"])),
        }
        cache_path.write_text(json.dumps(cache, ensure_ascii=False) + "\n")

    required = {entry["wikidata"]: entry["id"] for entry in class_config["classes"] if entry.get("wikidata")}
    manual_exclusions = rules["exclude"]
    manual_names = rules["manualChineseNames"]
    excluded_types = rules["excludedTypes"]
    extinct = set(cache["extinct"])
    minimum_sitelinks = rules["minimumSitelinks"]
    dropped = {}
    candidates = []
    for item, species in sorted(cache["species"].items()):
        entity = cache["entities"].get(item)
        if not entity or "missing" in entity:
            dropped[item] = "missing entity"
            continue
        name_en = label(entity, "en")
        description = entity.get("descriptions", {}).get("en", {}).get("value", "")
        sitelinks = len(entity.get("sitelinks", {}))
        types = claim_ids(entity, "P31")
        is_required = item in required
        order = EXTENDED_CHINESE_LABEL_ORDER if is_required else CHINESE_LABEL_ORDER
        names = chinese_candidates(entity, order)
        source = "wikidata"
        if not names and item in manual_names:
            names = [manual_names[item]]
            source = "manual"
        reason = None
        if not name_en:
            reason = "no English label"
        elif not names:
            reason = "no Chinese label"
        elif item in manual_exclusions:
            reason = manual_exclusions[item]
        elif not is_required:
            if item in extinct or NOT_A_LIVING_BREED.search(description):
                reason = "extinct or not a living breed"
            elif any(kind in excluded_types for kind in types):
                reason = "type, group or non-breed item: " + ", ".join(
                    excluded_types[kind] for kind in types if kind in excluded_types)
            elif sitelinks < minimum_sitelinks:
                reason = f"fewer than {minimum_sitelinks} sitelinks"
        if reason:
            dropped[item] = f"{name_en or item}: {reason}"
            continue
        candidates.append({
            "id": item, "species": species, "nameEn": english_name(name_en), "names": names,
            "sitelinks": sitelinks, "required": is_required, "nameSource": source,
        })

    flat = [name for candidate in candidates for name in candidate["names"]]
    simplified = iter(simplify(flat, arguments.simplify_tool))
    for candidate in candidates:
        candidate["names"] = [next(simplified) for _ in candidate["names"]]

    taken = {}
    collisions = []
    entries = []
    candidates.sort(key=lambda candidate: (not candidate["required"], -candidate["sitelinks"], candidate["id"]))
    for candidate in candidates:
        chosen = None
        for name in candidate["names"]:
            if (candidate["species"], name) not in taken:
                chosen = name
                break
        if chosen is None:
            holder = taken[(candidate["species"], candidate["names"][0])]
            collisions.append(f"{candidate['nameEn']} ({candidate['id']}) shares {candidate['names'][0]} with {holder}")
            dropped[candidate["id"]] = f"{candidate['nameEn']}: Chinese label duplicates {holder}"
            continue
        if chosen != candidate["names"][0]:
            holder = taken[(candidate["species"], candidate["names"][0])]
            collisions.append(
                f"{candidate['nameEn']} ({candidate['id']}) uses {chosen} because {candidate['names'][0]} belongs to {holder}")
        taken[(candidate["species"], chosen)] = f"{candidate['nameEn']} ({candidate['id']})"
        entries.append({
            "id": candidate["id"], "species": candidate["species"],
            "nameEn": candidate["nameEn"], "nameZhHans": chosen,
        })

    lifespans = {}
    lifespan_source = None
    if arguments.lifespans:
        lifespan_file = json.loads(pathlib.Path(arguments.lifespans).read_text())
        lifespans = lifespan_file["byWikidataId"]
        lifespan_source = {
            "citation": lifespan_file["source"], "doi": lifespan_file["doi"],
            "licence": "CC BY 4.0", "licenceUrl": "https://creativecommons.org/licenses/by/4.0/",
            "field": "medianLifespanYears",
            "note": "Median age at death (Kaplan-Meier median survival) for dogs in the United Kingdom.",
        }
    matched = 0
    for entry in entries:
        values = lifespans.get(entry["id"])
        if values and entry["species"] == "dog":
            entry["medianLifespanYears"] = values["medianLifespanYears"]
            if "sizeClass" in values:
                entry["sizeClass"] = values["sizeClass"]
            matched += 1

    entries.sort(key=lambda entry: (entry["species"], entry["nameEn"].lower()))
    present = {entry["id"] for entry in entries}
    missing_required = sorted(class_id for item, class_id in required.items() if item not in present)
    counts = {species: sum(1 for entry in entries if entry["species"] == species) for species in BREED_CLASSES}
    catalogue = {
        "source": "Wikidata (CC0)",
        "sourceUrl": "https://www.wikidata.org/",
        "retrieved": cache["retrieved"],
    }
    if lifespan_source and matched:
        catalogue["lifespanSource"] = lifespan_source
    catalogue["breeds"] = entries
    pathlib.Path(arguments.output).write_text(json.dumps(catalogue, ensure_ascii=False, indent=1) + "\n")
    report = {
        "retrieved": cache["retrieved"], "counts": counts, "itemsConsidered": len(cache["species"]),
        "lifespanMatches": matched, "missingRequired": missing_required,
        "manualNames": sorted(candidate["id"] for candidate in candidates if candidate["nameSource"] == "manual"),
        "collisions": collisions, "dropped": dropped,
    }
    pathlib.Path(arguments.report).write_text(json.dumps(report, ensure_ascii=False, indent=1) + "\n")
    print(json.dumps({key: report[key] for key in ["counts", "lifespanMatches", "missingRequired", "manualNames"]}))
    print(f"collisions: {len(collisions)}, dropped: {len(dropped)}")


if __name__ == "__main__":
    main()
