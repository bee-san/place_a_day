# Place a Day

[![Discord](https://img.shields.io/discord/754001738184392704?logo=discord&label=Discord)](https://characterdictionary.tokyo/discord)

Plasma 6 desktop widget that shows a deterministic place of the day from a curated catalog of Japanese places.

This project uses public Wikimedia APIs only. It does not require API keys, OAuth secrets, or other local credentials to run.

Blog post: https://skerritt.blog/my-moe-desktop-rice-2026/

## Local commands

Run the QML tests:

```bash
qmltestrunner -input tests
```

Validate the catalog against Wikimedia APIs:

```bash
python3 scripts/validate_places.py
```

Regenerate the runtime JS mirror after editing `contents/data/places.json`:

```bash
python3 scripts/build_catalog_module.py
```

Install the plasmoid locally:

```bash
kpackagetool6 -t Plasma/Applet -i .
```

Open it in a window after install:

```bash
plasmawindowed dev.bee.placeaday
```
