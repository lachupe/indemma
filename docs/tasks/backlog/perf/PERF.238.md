---
id: "PERF.238"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce demand collection time without missing prefabs. Report collection, construction, total loading, pack size, memory and post-Play reads."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "props_smoke and props_secret_exits_smoke with house, bridge, removal and replacement cases."
deep_check: "full requirement parity by room with overlay and kit changes, then cold and warm starts and first visits."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "78297fa66e0d 2026-12-28"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "cd96a57336ea", "verdict": "land", "check": ["prop_prefabs_smoke", "test_room_tiles.py"], "remaining": "The timings the acceptance asks for", "source": "<storage>/topics/performance-split-1227/review-bake-five.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "78297fa66e0d 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.238 — Resolve prop preload requirements by room before loading
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

PropsAhead scans the whole map. The local 29,985 prop entries have 659 names, but a unique name list misses replacements, removals, house and bridge rules. Separate demand collection from prefab construction in the 20.9–21.7 s phase. Evaluate resolved requirement IDs with per-room changes using the same rules. Coordinate with PERF.205 on prop tops and PERF.217 on bridge loading.

## Acceptance

- Preserve complete preload before Play under ADR 0469. Active kits, GPU resources and edits stay live. The resolved demand matches current output even for substitutions and removed props.
- Reduce demand collection time without missing prefabs. Report collection, construction, total loading, pack size, memory and post-Play reads.

## Validation

- Fast check with props_smoke and props_secret_exits_smoke with house, bridge, removal and replacement cases.
- Deeper check with full requirement parity by room with overlay and kit changes, then cold and warm starts and first visits.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Integrated trial on Arch, 27 December

perf/prep-1227 at f360099b33 integrates ordered demand in slot 4 with PERF.280 dressing. The game checks the rooms.var digest before skipping per-room overlay checks. Missing slots use live resolution. The compact ID walk remains. 101 Python tests passed. Godot parity and before/after timing still pending.

## Paired file validation, Arch

perf/prep-1227 at 4f51d3284b passed all five focused Godot checks. The fixture hashes the same compressed room file on both sides, compares ordered demand with live resolution and replaces the table under the same paths. Installed-world fallback passed 70,465 assertions with a worker group shutdown error. No speedup claimed.

## Global prop manifest, 27 December

Local perf/prep-1227 at 17a1a535be. 8t captures complete room order and contextual props. 8tp updates per-room summaries with the tile. 8te combines ordinary names in first-use order with counts and keeps bridges, portals and absent rows in sequence. An optional checksummed trailer in room_tiles.bin avoids another packaged file. The client checks order, room data, overlay and portal coverage. The per-room path remains available. Static review fixed an export log error and a dependency violation. Added incremental edit, undo, removal, damaged trailer, mismatched order and parity coverage. No execution under the Arch hold. Measure manifest_used, manifest_events, demand_usec, readiness, peak memory and bytes versus the individual room path.

## Independent review 2026-12-27 · cd96a57336ea · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: cd96a57336ea
- verdict: land
- check: prop_prefabs_smoke, test_room_tiles.py
- remaining: The timings the acceptance asks for
- source: <storage>/topics/performance-split-1227/review-bake-five.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Rented machine comparison, 28 December

Collecting two lamp requests per synthetic room across 30,000 rooms took 124.903 ms from individual slots and 8.578 ms from the manifest, including catalogue order validation. Queues matched. No procedural pieces for this name. Real demand mix and trailer I/O await a matching bake. Alternating headless trials on c91f3b692b, warmed medians. These are isolated costs. Full startup and gameplay remain unverified. Method and logs in storage/topics/crowd-native-1227/prod/paired-results-1228.md.

## Note 2026-12-28

Laptop 2026-12-28, main 6bd69ee953, 3 warm Mobile starts, no errors: manifest_used 1, 2,338 preload events in each. Settled 205 and 212 s in the repeat starts, 221-234 s before, for the whole package. storage/topics/laptop-1228/RESULTS.md

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
