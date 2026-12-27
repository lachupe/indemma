---
id: "PERF.286"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Improvement"
track: "Improvement"
verification: {"scenario": "Same knowledge after load, visit, save, profile switch and rekey, with no parsing on the main thread and no copy for an unchanged exit"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "the profile knowledge smokes the picker names"
deep_check: "load and save of a large real profile, main-thread time before and after"
implementers: ["Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "in-progress"
branch: "perf/286-profile-knowledge"
worktree: "mume3d-perf286"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "Improvement", "machine": "archalpha", "worktree": "mume3d-perf286", "branch": "perf/286-profile-knowledge", "started": "2026-12-27T22:27:12Z"}
---

# PERF.286 — Keep profile knowledge parsing off the main thread and avoid unchanged exit copies
## Goal and scope

On 27 December the user asked “Write all 4 points (or how many?) into tickets and hand them over to the Improvements session.” The user clarified “Improvement, contact via board”. Assigned to Improvement on Arch. Coordinate with laptop performance before reusing or extending walk traces.

ProfileKnowledge loads mutable character knowledge synchronously and normalizes a second JSON object tree. Reconfirmed exits and known secrets can copy dictionaries before determining nothing changed.

## Acceptance

- Move parsing and validation off the frame or adopt a compatible binary cache.
- Keep profile isolation, schema checks, numeric semantics, rekeying, safe writes and cancellation.
- Avoid copies for unchanged observations and preserve copy-on-write for the async saver.
- Never bake player knowledge.

## Validation

Run profiles_smoke, profile_knowledge_invalid_smoke and discovery_smoke. Compare first load, repeated visits, coalesced edits, switch during save, invalid files and changed maps. Measure main-thread time and allocations.

## Decisions and evidence

Arch audit at e741f3eda2. See storage/topics/crowd-native-1227/prod/indirect.md. Separate this work from immutable map reads in PERF.283.

## Handoff / resume

Requested for Improvement on Arch, 27 December 2026 CET. First capture the baseline on the same input. No implementation or measured gain yet.

## Improvement topic

Arch handover requested by the user on 27 December. Start with PERF.282 sync JSON and fuzzy lookup counts. The related work covers PERF.283 packed map startup, PERF.284 keyed room features, PERF.285 secret approaches, PERF.286 profile knowledge and PERF.287 row cache contention. Pick up each ticket through the board. Laptop Performance can read new trace counters. Performance neighbours retains PERF.238 prop demand and PERF.280 dressing.

## Note 2026-12-27

Measured 2026-12-27, no code changed: load on the main thread 1.8 ms on the one real file on arch (456 rooms, offline steps only), 32 ms at 3,000, 88 ms at 8,000 and 502 ms at 30,000 made-up rooms, once per profile opening. A repeated visit, secret or exit costs 3 to 10 us: not worth changing. A background load adds a half-loaded state that puts saved progress at risk. Next: measure a knowledge file from long live play before deciding. Evidence: <storage>/topics/room-data-1227/286.md, probe-286.gd
