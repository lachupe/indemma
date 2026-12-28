---
id: "PERF.280"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Identical live appearance and measured startup cost by phase"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare cold, kept, overlay and kit changes with live appearance keys"
deep_check: "Measure startup, unique appearance construction, packed bytes, misses and downstream reads"
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "78297fa66e0d 2026-12-28"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "cd96a57336ea", "verdict": "land", "check": ["room_tiles_smoke", "test_room_tiles.py"], "remaining": "The timings the acceptance asks for", "source": "<storage>/topics/performance-split-1227/review-bake-five.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "78297fa66e0d 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.280 — Prepare static dressing appearance inputs in room tiles
## Goal and scope

User on 27 December 2026. “Go on with 1 and 2, parallel workers. Also investigate 4. Align with the bake and laptop performance sessions so we don't duplicate the work.”

Item 2 covers dressing appearance inputs. Move stable work to room production. Preserve live settings and resource selection, editor changes and compatibility with older packs. Follow bake rules 1–8 and ADR 0212. The separate review of room and sync lookups includes JSON and full scans.

## Acceptance

- Prove equal appearance and fallback on changed inputs.
- Separate collection, look construction, and resource work. Measure timing and bytes against the same world.
- No change to discovery, texture quality, or release inputs.

## Validation

Compare fresh, kept and edited rooms and matching starts before rollout. Independent review precedes Godot.

## Decisions and evidence

14.158 s in historical dressing callbacks on 26 December includes work that must stay live. See storage/topics/crowd-native-1227/prod/startup_rank.md.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: perf/looks-1227 from e741f3eda2
Implemented: in progress
Validation: pending
Next action: integrate and review with PERF.238 prop demand
Blockers / unverified: release has machine priority

## Integrated trial on Arch, 27 December

perf/prep-1227 at f360099b33 uses tile record 65535 for interned appearances. Validate rooms.var, region, stand and raised tree status before reuse. Python guards passed. Measure the two kits, retained memory and time to Play on matching inputs. See storage/topics/crowd-native-1227/prod/checkpair.md.

## Paired file validation, Arch

perf/prep-1227 at 4f51d3284b passed architecture, scripts, room tiles (765 assertions), plant colour and prop prefab tests. Same-path replacement, stand and raised-tree regressions covered. The separate installed-world prop run used the old tile pack and reported a worker group at exit. A matched full-world run is still needed for timing and memory.

## Shared dressing sequences, 27 December

Local perf/dress-share-1227 at 627e713d8e. Compare against 17005ee0a6, which already carries baked appearance descriptors. The worker keys ordered own and feature kinds, kit and exact baked appearance. The main thread shares only complete sequences during one fill and releases the lookup at the end. Live descriptors, trial wood and placeholder resources bypass sharing. Measure sequence_hits, sequences, sequence_bytes, retained memory and time to first room across both kits and multiple starts. New regression checks await the end of the Arch hold.

## Independent review 2026-12-27 · cd96a57336ea · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: cd96a57336ea
- verdict: land
- check: room_tiles_smoke, test_room_tiles.py
- remaining: The timings the acceptance asks for
- source: <storage>/topics/performance-split-1227/review-bake-five.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Rented machine comparison, 28 December

Preparing and binding 3,000 identical four-row look sequences took 40.581 ms without sharing and 22.828 ms with sharing. Key preparation alone grew by 5.428 ms. Verify real hit rates and memory. The added mid-fill full-to-light kit switch in local perf/kit-slices-1228 at 7ae398bbd7 passed in the temporary measured smoke. It remains separate from the gated bake package. Alternating headless trials on c91f3b692b, warmed medians. These are isolated costs. Full startup and gameplay remain unverified. Method and logs in storage/topics/crowd-native-1227/prod/paired-results-1228.md.

## Note 2026-12-28

Laptop 2026-12-28, main 6bd69ee953, 3 warm Mobile starts, no errors: 16,411 sequences, 5,551 hits, 181 skipped; key_usec 0.35-0.55 s over the fill. Open: fill.room_tiles in the first-view frame rose from 1.5-1.9 to 2.0-2.7 s with this package, cause unknown, given to Performance neighbours. storage/topics/laptop-1228/RESULTS.md

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
