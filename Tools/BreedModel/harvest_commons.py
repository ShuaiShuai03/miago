import argparse
import collections
import concurrent.futures
import html
import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

USER_AGENT = "pet-breed-dataset-builder/1.0"
API_URL = "https://commons.wikimedia.org/w/api.php"
THUMBNAIL_WIDTH = 640
FALLBACK_THUMBNAIL_WIDTHS = [500, 330]
MINIMUM_SIDE_PIXELS = 300
API_PAUSE_SECONDS = 0.5
DOWNLOAD_PAUSE_SECONDS = 0.25
DOWNLOAD_WORKERS = 4
MAX_ATTEMPTS = 8
ACCEPTED_MIME = {"image/jpeg": "jpg", "image/png": "png"}
ACCEPTED_LICENCE_CODE = re.compile(r"cc-by(-sa)?-\d\.\d(-[a-z]{2,})?")
PUBLIC_DOMAIN_CODES = {"cc0", "cc-zero", "pd"}
PUBLIC_DOMAIN_NAMES = {"public domain", "cc0", "cc0 1.0"}
TAG_PATTERN = re.compile(r"<[^>]+>")
SPACE_PATTERN = re.compile(r"\s+")


def fetch(url, binary):
    for attempt in range(1, MAX_ATTEMPTS + 1):
        request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(request, timeout=90) as response:
                payload = response.read()
                return payload if binary else json.loads(payload)
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None
            retry_after = error.headers.get("Retry-After", "")
            wait = int(retry_after) if retry_after.isdigit() else 15 * attempt
            wait = min(max(wait, 5), 300)
            print(f"http {error.code}, waiting {wait}s", file=sys.stderr, flush=True)
            time.sleep(wait)
        except (urllib.error.URLError, TimeoutError, ConnectionError, json.JSONDecodeError) as error:
            print(f"network error {error}, attempt {attempt}", file=sys.stderr, flush=True)
            time.sleep(10 * attempt)
    return None


def download_thumbnail(url):
    payload = fetch(url, binary=True)
    time.sleep(DOWNLOAD_PAUSE_SECONDS)
    return payload


def api(parameters):
    query = dict(parameters, format="json", formatversion="2")
    result = fetch(API_URL + "?" + urllib.parse.urlencode(query), binary=False)
    time.sleep(API_PAUSE_SECONDS)
    return result


def subcategories(category):
    names = []
    continuation = {}
    while True:
        result = api(dict({"action": "query", "list": "categorymembers", "cmtitle": "Category:" + category,
                           "cmtype": "subcat", "cmlimit": "500"}, **continuation))
        if not result:
            return names
        for member in result.get("query", {}).get("categorymembers", []):
            names.append(member["title"].split(":", 1)[1])
        if "continue" not in result:
            return names
        continuation = result["continue"]


def is_thumbnail(url):
    return "/thumb/" in url


def fallback_thumbnails(page_ids, width):
    urls = {}
    if not page_ids:
        return urls
    result = api({"action": "query", "pageids": "|".join(str(page_id) for page_id in page_ids),
                  "prop": "imageinfo", "iiprop": "url", "iiurlwidth": str(width)})
    if not result:
        return urls
    for page in result.get("query", {}).get("pages", []):
        info = (page.get("imageinfo") or [{}])[0]
        url = info.get("thumburl", "")
        if is_thumbnail(url):
            urls[page.get("pageid")] = url
    return urls


def category_files(category):
    continuation = {}
    while True:
        result = api(dict({
            "action": "query", "generator": "categorymembers", "gcmtitle": "Category:" + category,
            "gcmtype": "file", "gcmlimit": "50", "prop": "imageinfo",
            "iiprop": "url|extmetadata|mime|size", "iiurlwidth": str(THUMBNAIL_WIDTH),
            "iiextmetadatafilter": "LicenseShortName|License|LicenseUrl|Artist|Credit|UsageTerms",
        }, **continuation))
        if not result:
            return
        pages = result.get("query", {}).get("pages", [])
        replacements = {}
        upper = None
        for width in FALLBACK_THUMBNAIL_WIDTHS:
            unscaled = []
            for page in pages:
                info = (page.get("imageinfo") or [{}])[0]
                wide_enough = info.get("width", 0) > width and (upper is None or info.get("width", 0) <= upper)
                if not is_thumbnail(info.get("thumburl", "")) and wide_enough:
                    unscaled.append(page.get("pageid"))
            replacements.update(fallback_thumbnails(unscaled, width))
            upper = width
        for page in pages:
            info = (page.get("imageinfo") or [{}])[0]
            if page.get("pageid") in replacements:
                info["thumburl"] = replacements[page.get("pageid")]
            yield page
        if "continue" not in result:
            return
        continuation = result["continue"]


def plain_text(value):
    text = html.unescape(TAG_PATTERN.sub(" ", value or ""))
    return SPACE_PATTERN.sub(" ", text).strip()


def metadata_value(extmetadata, key):
    return (extmetadata.get(key) or {}).get("value", "") or ""


def licence_allowed(code, short_name):
    code = code.strip().lower()
    short_name = short_name.strip().lower()
    if ACCEPTED_LICENCE_CODE.fullmatch(code):
        return True
    if code in PUBLIC_DOMAIN_CODES:
        return True
    return not code and short_name in PUBLIC_DOMAIN_NAMES


def describe(page, category):
    info = (page.get("imageinfo") or [{}])[0]
    extmetadata = info.get("extmetadata") or {}
    return {
        "pageId": page.get("pageid"),
        "title": page.get("title", ""),
        "category": category,
        "mime": info.get("mime", ""),
        "width": info.get("width", 0),
        "height": info.get("height", 0),
        "thumbUrl": info.get("thumburl", ""),
        "pageUrl": info.get("descriptionurl", ""),
        "artist": plain_text(metadata_value(extmetadata, "Artist")),
        "credit": plain_text(metadata_value(extmetadata, "Credit")),
        "licenceShortName": plain_text(metadata_value(extmetadata, "LicenseShortName")),
        "licenceCode": metadata_value(extmetadata, "License").strip().lower(),
        "licenceUrl": metadata_value(extmetadata, "LicenseUrl").strip(),
    }


def rejection_reason(record, title_exclude):
    if record["mime"] not in ACCEPTED_MIME:
        return "mime"
    if min(record["width"], record["height"]) < MINIMUM_SIDE_PIXELS:
        return "small"
    if not licence_allowed(record["licenceCode"], record["licenceShortName"]):
        return "licence"
    if title_exclude.search(record["title"]):
        return "title"
    if not is_thumbnail(record["thumbUrl"]):
        return "nothumbnail"
    return None


def walk(roots, category_exclude, class_excludes):
    seen = set()
    queue = collections.deque()
    for root in roots:
        queue.append((root["category"], root.get("depth", 0), root.get("limit")))
    while queue:
        category, depth, limit = queue.popleft()
        if category in seen:
            continue
        seen.add(category)
        yield category, limit
        if depth <= 0:
            continue
        for child in subcategories(category):
            if child in seen or child in class_excludes or category_exclude.search(child):
                continue
            queue.append((child, depth - 1, limit))


def load_records(path):
    if not path.exists():
        return []
    return [json.loads(line) for line in path.read_text().splitlines() if line.strip()]


def harvest_class(entry, config, data_root, claimed):
    class_id = entry["id"]
    image_directory = data_root / "commons" / "images" / class_id
    image_directory.mkdir(parents=True, exist_ok=True)
    metadata_path = data_root / "commons" / "meta" / f"{class_id}.jsonl"
    metadata_path.parent.mkdir(parents=True, exist_ok=True)
    done_marker = data_root / "commons" / "meta" / f"{class_id}.done"
    records = load_records(metadata_path)
    resumed = {record["pageId"] for record in records}
    claimed.update(resumed)
    if done_marker.exists():
        print(f"{class_id}: already harvested, {len(records)} images", flush=True)
        return
    class_limit = entry.get("classLimit", config["classLimit"])
    category_limit_default = entry.get("perCategoryLimit", config["perCategoryLimit"])
    category_exclude = re.compile(config["categoryExcludePattern"], re.IGNORECASE)
    title_exclude = re.compile(config["titleExcludePattern"], re.IGNORECASE)
    class_excludes = set(entry.get("exclude", []))
    rejected = collections.Counter()
    visited = []
    with open(metadata_path, "a") as metadata_file, concurrent.futures.ThreadPoolExecutor(DOWNLOAD_WORKERS) as pool:
        for category, limit in walk(entry["commons"], category_exclude, class_excludes):
            remaining = class_limit - len(records)
            if remaining <= 0:
                break
            visited.append(category)
            category_limit = min(limit or category_limit_default, remaining)
            candidates = []
            for page in category_files(category):
                if len(candidates) >= category_limit:
                    break
                record = describe(page, category)
                if record["pageId"] in resumed:
                    continue
                if record["pageId"] in claimed:
                    rejected["duplicate"] += 1
                    continue
                reason = rejection_reason(record, title_exclude)
                if reason:
                    rejected[reason] += 1
                    continue
                claimed.add(record["pageId"])
                candidates.append(record)
            payloads = pool.map(download_thumbnail, [record["thumbUrl"] for record in candidates])
            for record, payload in zip(candidates, payloads):
                if not payload:
                    rejected["download"] += 1
                    continue
                file_name = f"{record['pageId']}.{ACCEPTED_MIME[record['mime']]}"
                (image_directory / file_name).write_bytes(payload)
                record["file"] = file_name
                del record["thumbUrl"]
                metadata_file.write(json.dumps(record, ensure_ascii=False) + "\n")
                metadata_file.flush()
                records.append(record)
    summary = {"classId": class_id, "images": len(records), "rejected": dict(rejected), "categories": visited}
    done_marker.write_text(json.dumps(summary, ensure_ascii=False, indent=1) + "\n")
    print(f"{class_id}: {len(records)} images, rejected {dict(rejected)}, {len(visited)} categories", flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", required=True)
    parser.add_argument("--data", required=True)
    parser.add_argument("--only", nargs="*", default=[])
    arguments = parser.parse_args()
    config = json.loads(pathlib.Path(arguments.config).read_text())
    data_root = pathlib.Path(arguments.data).resolve()
    entries = [entry for entry in config["classes"] if entry.get("commons")]
    entries.sort(key=lambda entry: entry.get("role", "train") != "train")
    claimed = set()
    for entry in entries:
        for record in load_records(data_root / "commons" / "meta" / f"{entry['id']}.jsonl"):
            claimed.add(record["pageId"])
    for entry in entries:
        if arguments.only and entry["id"] not in arguments.only:
            continue
        harvest_class(entry, config, data_root, claimed)


if __name__ == "__main__":
    main()
