---
id: "FIX.2116"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Old sync files go, a refused one is written once more"}
topic_plan: "self"
fast_check: "position_sync_smoke"
deep_check: "landing gate"
---

# FIX.2116 — Sync map files pile up in user://sync, and a damaged one of the right length is never rewritten
## Goal and scope

Request: none from the user. Filed by the session Improvement from the independent review of PERF.282 (findings 3 to 6), 2026-12-27.
Outcome: superseded sync files are deleted, and a file the core refuses is written once more. No change to the file's format or to position decisions.
Depends on: PERF.282 landed in both repositories.
Constraints: ADR 0473 (MUME's id places the body) and ADR 0255 (room keys).

Fact and owner: the sync map file, src/runtime/session/sync_map.gd.

## Acceptance

- After the core reports "loaded", old map-v1 JSON files are deleted, and packed files older than some days other than the current one.
- A second game instance with another map never loses its file between writing and loading it.
- A file of the right length that the core refuses is deleted and written once more, never in a loop.
- An unstamped map is recognised by its file name, not by the whole path.

## Validation

position_sync_smoke with a damaged file of the right length, old files and a recent file of another map.

## Decisions and evidence

A packed file takes 12.8 MB per map and bake; the v1 files took 18.5 MB each. Neither was ever deleted. Review: <storage>/topics/room-data-1227/review-282.md.

## Handoff / resume

Updated: 2026-12-27 CET
Next action: start after PERF.282 has landed.
Blockers / unverified: PERF.282.
