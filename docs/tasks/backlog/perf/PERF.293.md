---
id: "PERF.293"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"test": "Identical ordered resources and progress through duplicate requests, failures, retries and reuse."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "kit_load_smoke, prop_prefabs_smoke and focused piece coverage"
deep_check: "Compare startup and post-Play late reads on matched packs across texture profiles after alpha readiness."
stage: "in-progress"
branch: "perf/resource-manifest-1228"
worktree: "mume3d-resource-manifest-1228"
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-resource-manifest-1228", "branch": "perf/resource-manifest-1228", "started": "2026-12-28T01:05:53Z"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
review: {"reviewer": "manifestcheck independent reviewer", "model": "gpt-6.3-astra", "day": "2026-12-28", "sha": "833df1a4fce8", "verdict": "land", "check": ["kit_load_smoke", "barrier_preload_smoke", "prop_prefabs_smoke", "room_tiles_smoke"], "remaining": "Matched startup timing, retained memory and late reads after the alpha candidate is ready.", "source": "<storage>/topics/crowd-native-1227/prod/review-resource-1228.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
---

# PERF.293 — Share model preload requests and track their completion through the global resource manifest

## Goal and scope

The player requested on 28 December “Go on, investigate what else we can move into the global resource manifest. Parallel workers, align with the bake and laptop performance sessions. Still no tests or bakes on arch for now.”

“And implement and land the changes. Dont hesitate, we can measure later. I want to release the alpha tomorrow”

Build one ordered list of preload paths per session. Track completion for each resolved model in KitLoad.keep, the owner of model.kept. Reuse held resources in BarrierPreload, and share preparation for repeated prop appearances in PropsAhead under PERF.238. Preserve the active texture profile, first request order and late callback handling. No world format or release packaging change.

## Acceptance

- Discovery retains all priority sources, removes duplicates and honours profiles. Deferred and failed files must still follow their original delivery rules.
- Progress equals the number of unique kept paths held or failed. Reopening clears unresolved failures. Closing resets progress.
- Repeated prop appearances preserve instance counts and contextual choices. Keep all preparation required before Play by ADR 0469.

## Validation

Review and gate the integrated branch on the rented machine. Cover model discovery, progress and reader restart with kit_load_smoke, barrier reuse with barrier_preload_smoke and prop ordering with prop_prefabs_smoke. Include the separate PERF.280 mid-fill regression in room_tiles_smoke. Compare time and memory after the release candidate is available.

## Independent review 2026-12-28 · 833df1a4fce8 · manifestcheck independent reviewer

- reviewer: manifestcheck independent reviewer
- model: gpt-6.3-astra
- day: 2026-12-28
- sha: 833df1a4fce8
- verdict: land
- check: kit_load_smoke, barrier_preload_smoke, prop_prefabs_smoke, room_tiles_smoke
- remaining: Matched startup timing, retained memory and late reads after the alpha candidate is ready.
- source: <storage>/topics/crowd-native-1227/prod/review-resource-1228.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Alpha handover, 28 December

Requested landing after nb4 on main. perf/resource-manifest-1228 @ f06e58b422. The empty Refs trailer was requested by the coordinator. Rented landing gate on 833df1a4fc, identical tree, passed 8 Godot checks and 12 Python modules in 156 s. The bake notice covers pending nb4 inputs. kit_load_smoke passed 613 checks with unbaked fixture and failure-path diagnostics. No Arch tests. See storage/topics/crowd-native-1227/prod/alpha-manifest-1228.md. Verify timing, memory and late reads after the alpha candidate is ready.
