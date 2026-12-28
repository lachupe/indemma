---
id: "FIX.2116"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Old sync files go, a refused one is written once more"}
topic_plan: "self"
fast_check: "position_sync_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "e96a8c5c7d93 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer abf73420af90f587b (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "e96a8c5c7d93", "verdict": "land", "check": ["position_sync_smoke"], "source": "storage/bugfixing-ten-1227/review-2116.md (judged as ef23cab8a7, the same change)", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "e96a8c5c7d93 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-nobake-1228
Implemented: src/runtime/session/sync_map.gd: files unused for 7 days are deleted (a .used mark beside a file keeps it), a refused file is written once more, unstamped files are per game
Validation: position_sync_smoke green with the native core, 163 checks, nothing skipped Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: a mark that cannot be written is not tested; its cost is one rewrite

## Independent review 2026-12-28 · e96a8c5c7d93 · Opus reviewer abf73420af90f587b (independent, read only)

- reviewer: Opus reviewer abf73420af90f587b (independent, read only)
- model: opus
- day: 2026-12-28
- sha: e96a8c5c7d93
- verdict: land
- check: position_sync_smoke
- source: storage/bugfixing-ten-1227/review-2116.md (judged as ef23cab8a7, the same change)
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
