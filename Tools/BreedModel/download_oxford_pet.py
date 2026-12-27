import argparse
import pathlib
import shutil
import sys
import tarfile
import time
import urllib.error
import urllib.request

USER_AGENT = "pet-breed-dataset-builder/1.0"
ARCHIVES = {
    "images.tar.gz": "https://thor.robots.ox.ac.uk/~vgg/data/pets/images.tar.gz",
    "annotations.tar.gz": "https://thor.robots.ox.ac.uk/~vgg/data/pets/annotations.tar.gz",
}
CHUNK_BYTES = 1 << 20
MAX_ATTEMPTS = 8


def remote_size(url):
    request = urllib.request.Request(url, method="HEAD", headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        return int(response.headers.get("Content-Length", "0"))


def download(url, destination):
    expected = remote_size(url)
    for attempt in range(1, MAX_ATTEMPTS + 1):
        have = destination.stat().st_size if destination.exists() else 0
        if expected and have == expected:
            return
        if expected and have > expected:
            destination.unlink()
            have = 0
        headers = {"User-Agent": USER_AGENT}
        if have:
            headers["Range"] = f"bytes={have}-"
        request = urllib.request.Request(url, headers=headers)
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                resumed = response.status == 206
                mode = "ab" if resumed else "wb"
                with open(destination, mode) as handle:
                    shutil.copyfileobj(response, handle, CHUNK_BYTES)
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            print(f"attempt {attempt} failed for {url}: {error}", file=sys.stderr)
            time.sleep(min(60, 5 * attempt))
    have = destination.stat().st_size if destination.exists() else 0
    if expected and have != expected:
        raise SystemExit(f"could not download {url}: have {have} of {expected} bytes")


def extract(archive, target):
    target.mkdir(parents=True, exist_ok=True)
    with tarfile.open(archive, "r:gz") as bundle:
        bundle.extractall(target, filter="data")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", required=True)
    arguments = parser.parse_args()
    root = pathlib.Path(arguments.data).resolve() / "oxford"
    downloads = root / "download"
    downloads.mkdir(parents=True, exist_ok=True)
    for name, url in ARCHIVES.items():
        archive = downloads / name
        download(url, archive)
        print(f"downloaded {name}: {archive.stat().st_size} bytes")
        marker = root / f".{name}.extracted"
        if not marker.exists():
            extract(archive, root)
            marker.write_text("done\n")
        print(f"extracted {name}")
    images = sorted((root / "images").glob("*.jpg"))
    print(f"oxford images: {len(images)}")


if __name__ == "__main__":
    main()
