#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
CATALOG_PATH = ROOT / "contents" / "data" / "places.json"
USER_AGENT = "Place a Day Catalog Validator/0.1 (https://skerritt.blog/my-moe-desktop-rice-2026/)"
THUMB_WIDTH = 1600


def encode(params: dict[str, object]) -> str:
    return urllib.parse.urlencode({key: value for key, value in params.items() if value is not None})


def fetch_json(base_url: str, params: dict[str, object]) -> dict:
    request = urllib.request.Request(
        f"{base_url}?{encode(params)}",
        headers={
            "Accept": "application/json",
            "User-Agent": USER_AGENT,
            "Api-User-Agent": USER_AGENT,
        },
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def first_page(payload: dict) -> dict:
    pages = payload.get("query", {}).get("pages", [])
    if not pages:
        raise ValueError("response has no pages")
    return pages[0]


def load_catalog() -> list[dict]:
    data = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
    if len(data) != 366:
        raise ValueError(f"expected 366 entries, found {len(data)}")
    return data


def commons_title(title: str) -> str:
    return title if title.startswith("File:") else f"File:{title}"


def validate_entry(entry: dict) -> list[str]:
    errors: list[str] = []
    article = fetch_json(
        "https://en.wikipedia.org/w/api.php",
        {
            "action": "query",
            "format": "json",
            "formatversion": 2,
            "redirects": 1,
            "prop": "extracts|pageimages",
            "exintro": 1,
            "explaintext": 1,
            "exsentences": 3,
            "piprop": "name|thumbnail",
            "pithumbsize": THUMB_WIDTH,
            "titles": entry["wikipediaTitle"],
        },
    )
    page = first_page(article)
    extract = (page.get("extract") or "").strip()
    if not extract:
        errors.append("missing extract")

    image_title = commons_title(entry.get("preferredImageTitle") or page.get("pageimage") or "")
    if image_title == "File:":
        errors.append("missing lead image and no preferredImageTitle")
        return errors

    commons = fetch_json(
        "https://commons.wikimedia.org/w/api.php",
        {
            "action": "query",
            "format": "json",
            "formatversion": 2,
            "redirects": 1,
            "prop": "imageinfo",
            "iiprop": "url|extmetadata",
            "iiurlwidth": THUMB_WIDTH,
            "extmetadatafilter": "Artist|LicenseShortName|LicenseUrl",
            "titles": image_title,
        },
    )
    commons_page = first_page(commons)
    imageinfo = (commons_page.get("imageinfo") or [{}])[0]
    if not imageinfo.get("thumburl") and not imageinfo.get("url"):
        errors.append("commons imageinfo missing usable URL")

    metadata = imageinfo.get("extmetadata") or {}
    if not metadata.get("LicenseShortName"):
        errors.append("commons metadata missing LicenseShortName")

    return errors


def inspect_title(title: str) -> dict:
    article = fetch_json(
        "https://en.wikipedia.org/w/api.php",
        {
            "action": "query",
            "format": "json",
            "formatversion": 2,
            "redirects": 1,
            "prop": "extracts|pageimages",
            "exintro": 1,
            "explaintext": 1,
            "exsentences": 3,
            "piprop": "name|thumbnail",
            "pithumbsize": THUMB_WIDTH,
            "titles": title,
        },
    )
    page = first_page(article)
    return {
        "requestedTitle": title,
        "resolvedTitle": page.get("title"),
        "extractLength": len((page.get("extract") or "").strip()),
        "pageimage": page.get("pageimage"),
        "thumbnail": (page.get("thumbnail") or {}).get("source"),
    }


def search_titles(query: str) -> list[str]:
    payload = fetch_json(
        "https://en.wikipedia.org/w/api.php",
        {
            "action": "query",
            "format": "json",
            "formatversion": 2,
            "list": "search",
            "srsearch": query,
            "srlimit": 5,
        },
    )
    return [item["title"] for item in payload.get("query", {}).get("search", [])]


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate the Place a Day places.json catalog.")
    parser.add_argument("--limit", type=int, default=0, help="Validate only the first N entries")
    parser.add_argument("--pause", type=float, default=0.0, help="Sleep between entries to be polite")
    parser.add_argument("--inspect-title", help="Fetch summary details for a single Wikipedia title")
    parser.add_argument("--search", help="Search English Wikipedia and print up to five matching titles")
    args = parser.parse_args()

    if args.inspect_title:
        print(json.dumps(inspect_title(args.inspect_title), indent=2))
        return 0

    if args.search:
        print(json.dumps(search_titles(args.search), indent=2))
        return 0

    catalog = load_catalog()
    failures = 0
    seen_ids: set[str] = set()
    seen_titles: set[str] = set()

    for index, entry in enumerate(catalog):
        if args.limit and index >= args.limit:
            break

        entry_id = entry.get("id")
        if not entry_id or entry_id in seen_ids:
            print(f"[{index + 1}] invalid or duplicate id: {entry_id!r}")
            failures += 1
            continue
        seen_ids.add(entry_id)

        title = entry.get("wikipediaTitle")
        if not title or title in seen_titles:
            print(f"[{index + 1}] invalid or duplicate wikipediaTitle: {title!r}")
            failures += 1
            continue
        seen_titles.add(title)

        missing_field = False
        for field_name in ("displayName", "kind", "region"):
            if not entry.get(field_name):
                print(f"[{index + 1}] {entry_id}: missing required field {field_name}")
                failures += 1
                missing_field = True
        if missing_field:
            continue

        try:
            errors = validate_entry(entry)
        except Exception as exc:  # pragma: no cover - network/system dependent
            print(f"[{index + 1}] {entry_id}: request failed: {exc}")
            failures += 1
            continue

        if errors:
            print(f"[{index + 1}] {entry_id}: " + "; ".join(errors))
            failures += 1

        if args.pause > 0:
            time.sleep(args.pause)

    if failures:
        print(f"Validation failed with {failures} problem entries.", file=sys.stderr)
        return 1

    print("Validation passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
