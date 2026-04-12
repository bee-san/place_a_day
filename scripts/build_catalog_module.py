#!/usr/bin/env python3
from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
JSON_PATH = ROOT / "contents" / "data" / "places.json"
MODULE_PATH = ROOT / "contents" / "ui" / "lib" / "PlacesData.js"


def main() -> int:
    catalog = json.loads(JSON_PATH.read_text(encoding="utf-8"))
    module_text = ".pragma library\n\nvar entries = " + json.dumps(catalog, ensure_ascii=False, indent=4) + ";\n"
    MODULE_PATH.write_text(module_text, encoding="utf-8")
    print(f"Wrote {len(catalog)} catalog entries to {MODULE_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
