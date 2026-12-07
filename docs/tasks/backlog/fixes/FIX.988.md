---
id: "FIX.988"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.988 — World files not byte-stable: ways.json.gz, side_ways.json.gz and room_land.json.gz carry the gzip header's time (write them with mtime=0)
## Goal and scope

Two bakes of the same inputs ship different bytes for three world files, only because the gzip header holds the write time:
ways.json.gz (bake/way_records.py write(); bake/steps/bake_ways.gd writes the first copy through Godot's GZIP compress), side_ways.json.gz
(bake/side_frames.py WAYS_FILE) and room_land.json.gz (tools/land_compile.py dump()). A byte compare of two world packs then
names files whose contents are equal. Owned paths: those writers.

Fact and owner: the world pack's files (bake/manifest.py OUTPUTS).

## Acceptance

- A world file written as gzip holds no time: Python writers use gzip.GzipFile(..., mtime=0) (one helper, not three copies).
- Two bakes of the same inputs give byte-equal ways.json.gz, side_ways.json.gz and room_land.json.gz.

## Validation

A unit test per writer (or the one helper): two writes of one doc are byte-equal; then the next no-change package's world pack compare.

## Decisions and evidence

- nb1207h vs nb1207f proof (arch worker, 2026-12-07): 42 of 46 world files byte-equal. ways.json.gz, side_ways.json.gz and
  room_land.json.gz differ only in the gzip header's time: their contents are byte-equal (zcat | cmp). The fourth file is FIX.989.

## Handoff / resume

Updated: 2026-12-07 CET (arch worker)
Commit: none (ticket only)
Implemented: nothing.
Validation: none yet.
Next action: as Acceptance.
Blockers / unverified: none.
