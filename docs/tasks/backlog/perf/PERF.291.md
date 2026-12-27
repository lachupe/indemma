---
id: "PERF.291"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Measure people floor loading separately and remove file checks from prepared rooms."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "bake_folder_smoke for reload and missing files"
deep_check: "Compare startup, first room, peak memory and floor answers before and after preparation."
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
