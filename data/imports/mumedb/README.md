# MumeDB source archive

This directory is a source archive for a later Indemma import. It keeps MumeDB's published item and mob findings intact before any game-specific normalization.

- `items.jsonl.gz` and `mobs.jsonl.gz` contain one parsed detail record per line. Each record preserves the page title, URL, prompt, ordered labeled sections (for example Examine, Consider, Identify, Gear, and Divination), update timestamp, source record ID when exposed, and visible comment text.
- `catalogs.json` records the item and mob catalog pages and their page/count metadata.
- `images.json` maps each item illustration to its source page, alt text, and SHA-256 checksum. The 24 illustration files themselves (`images/`, 47 MB, copyrighted by mumedb.org) are no longer kept in git (2026-10-21, docs/tasks/optimize/PLAN.md D2b); tools/import_mumedb.py downloads them again. The game's 256x384 cut-downs are in `assets/items/pictures/`, and tools/merge_mumedb.py only reads this list, skipping the cut of a picture whose file is absent.
- `memberships.json` maps each source detail URL to the catalog filters in which it appeared (weapon types, equipment slots, missing items, or mob alignment).
- `raw_catalog_pages.jsonl.gz`, `raw_items_detail_pages.jsonl.gz`, and `raw_mobs_detail_pages.jsonl.gz` retain each fetched page's original HTML in JSONL form for fields the parser does not yet model.
- `manifest.json` records the source, retrieval timestamp, and archive counts.

The importer is `indemma/tools/import_mumedb.py`. It uses only Python's standard library. Running it again refreshes the archive from the live site. The archive is descriptive source material; it does not infer in-game coordinates, spawn behavior, 3D models, or Indemma entity IDs. The site currently references illustrations for some items; no mob illustrations were found on the archived mob detail pages.

Source: [MumeDB](https://mumedb.org/). Retrieved pages are copyrighted/maintained by that site; this archive is intended for local project research and conversion.
