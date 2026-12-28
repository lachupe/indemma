---
id: "PERF.103"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/alpha-103-1228"
worktree: "mume3d-alpha-103-1228"
stage_note: "Only duplicate blocker work and stable ordering, identical placements required by user. No new threads. Base 759a56293c agreed with Bake."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-alpha-103-1228", "branch": "perf/alpha-103-1228", "started": "2026-12-28T01:42:08Z"}
---

# PERF.103 — Prop placement computed off the main thread: slots and wall art as data on the plan workers, the main thread only makes nodes
## Goal and scope

Where props stand (slots, wall art, strewn spots, arranged sets) is pure data from the room, its words and its edits, yet it runs on the main thread. Compute placement records on the room plan workers (RoomPlans) and let the main thread only make the nodes from the records. Only thread-safe state on the workers (the PERF.99 Neon rule: no MaterialLibrary, no shared kit or model caches). Becomes moot if PERF.89 (inside PERF.36) bakes the records first: check before starting.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- Main-thread props time per room down by most of its 28 ms on the Halls.
- Records identical to the main-thread ones; the old main-thread placement deleted.

## Validation

Halls loop, a thread-safety read of every call the worker makes, quick_gate.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)

## Refresh 2026-12-22

The bake split no longer blocks this. FEAT.664 (the world prepared at start) has landed, and its switch `prepare_props`, on by default, makes each prop's meshes in Loading. The numbers here are from before that. Next: measure what is left on the main thread, then keep or close.

## Single room build, 28 December

At f06e58b422 MapProps.build calls PropSlots.occupied twice successively. Take cave and scatter blockers first, compute solid geometry once and append that ordered array to the mixed result. Preserve independent mutable taken and firm arrays. Classify spacing once, retaining exact pinned, spaced, ordinary and mural order. Check RNG state, mixed blockers, visibility and placements. See storage/topics/crowd-native-1227/prod/alpha-walking.md. Static only.

## Alpha parity on rented host

PERF.103 at 1f35f035ea, independent review LAND. Two uncached props_placed_smoke runs on the same host at ef819911a0 and b1c3687f0b had byte-identical ordered digest lines for 276 builds, 275 distinct rooms, 1148 placement records and holder transforms, fates, moves and 1427 recorded RNG states. Both logged the WorkerThreadPool group exit warning. No timings claimed. Diagnostic branches excluded. See storage/topics/crowd-native-1227/prod/alpha-runtime-1228.md.

## Alpha handoff, 28 December

Sent perf/alpha-post-nb4-1228 @ d28f36fa37 for landing after nb4, board 889a625c45df. Independent static review LAND. Rented 12 Python modules passed, 15/18 Godot passed including props_smoke (70506), startup_monitor_smoke (2800) and wave5_ux_smoke (60). Three extra failures in hut_frontage, murals and feature_dressing have byte-identical diagnostics on unmodified 4f55149a15. See storage/topics/crowd-native-1227/prod/alpha-runtime-1228.md. Timings remain open.
