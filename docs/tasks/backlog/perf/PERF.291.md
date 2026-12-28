---
id: "PERF.291"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Measure people floor loading separately and remove file checks from prepared rooms."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "bake_folder_smoke for reload and missing files"
deep_check: "Compare startup, first room, peak memory and floor answers before and after preparation."
implementers: ["Performance neighbours"]
landed: "27223a49f651 2026-12-27"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "0c9567975b2a", "verdict": "land", "check": ["bake_folder_smoke"], "remaining": "The timings the acceptance asks for", "source": "<storage>/topics/performance-split-1227/review-small-four.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "27223a49f651 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: The timings the acceptance asks for; the measured number \u00b7 planned: measurement \u00b7 Measure people floor loading separately and remove file checks from prepared rooms."
---

# PERF.291 — Prepare people floors during map loading before the first room

## Goal and scope

On 27 December the player asked “Go on with all 5, parallel workers. Align with the bake and laptop performance sessions so we don't duplicate the work. Still no tests or bakes on arch for now.”

Read people floors once during map loading and retain the table on that catalogue. Keep standalone fallback and record people_floors_ms within layout time.

The existing owner is people.floor in PeopleFloor.takes.

## Acceptance and validation

Check replacement, missing files and changed folders. Compare total loading, first room and peak memory because every map load now pays the read.

## Progress

Local branch perf/first-room-1227 at 0c9567975b. Static inspection only. Execution, measurements and landing await the end of the Arch hold.

## Independent review 2026-12-27 · 0c9567975b2a · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: 0c9567975b2a
- verdict: land
- check: bake_folder_smoke
- remaining: The timings the acceptance asks for
- source: <storage>/topics/performance-split-1227/review-small-four.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Rented machine comparison, 28 December

Reading the real 18,468-room floor table and querying 1,000 entries took 54.545 ms via the file-aware cache and 39.315 ms with read-ahead. Answers matched. The initial read still cost 37.843 ms and some paired trials regressed. This run cannot explain a multi-second stall. Alternating headless trials on c91f3b692b, warmed medians. These are isolated costs. Full startup and gameplay remain unverified. Method and logs in storage/topics/crowd-native-1227/prod/paired-results-1228.md.
