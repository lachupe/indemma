---
id: "PERF.188"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Claude fixer PERF.188"
verification: {"measurement": "Main thread time a step falls and the standing frame is no slower, with pictures that look the same"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "A smoke that walks prepared rooms and counts nodes and meshes made"
deep_check: "One drawn walk before and after, one matched picture batch"
worker_size: "large"
implementers: ["3c6fa3f6-4bf7-4e2c-a039-66aaa50c878f", "Claude fixer PERF.188", "worker-fixer-PERF.188-64f2ed84"]
stage: "in-progress"
branch: "perf/188-rooms-without-nodes"
worktree: "mume3d-roomring"
assignment: {"session": "worker-fixer-PERF.188-64f2ed84", "name": "Claude fixer PERF.188", "machine": "archalpha", "worktree": "mume3d-roomring", "branch": "perf/188-rooms-without-nodes", "started": "2026-12-22T02:31:18Z"}
---

# PERF.188 — Static room parts are drawn from ready data without scene nodes, so a step builds no room (FEAT.664 slice 5)

## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok"; "What can we do and how can we improve it a lot."; "Go on with your plan." Earlier, 2026-12-17: "I'd say we build all rooms and keep them, fully" and, on rooms as chunks, "Well, yes? Can we do it?".
Design in force: [ADR 0428](../../../adr/0428-rooms-become-baked-chunks-every-room-s-static-parts-made-once-kept-in.md). This is slice 5 of FEAT.664, whose slices 1 to 4 and 6 landed: the parts are made at Loading and kept; a room still becomes nodes on the main thread when the window steps.
Outcome: the static parts of rooms (floors, walls and faces, dressing, prepared props) are handed to the renderer per tile from the ready data, in a ring round and ahead of the player, as `SideDraw` and `TileRing` do for the sides. The room view keeps only the live layer (doors, way fills, lamps, labels, figures, particles, fade twins, item state).
Known: a room built again costs 3.5 to 4.0 ms on the test machine, headless (`<storage>/perf/world-store-1221/perf167/`), the ground piece the largest part; the first time 9 to 19 ms. A step takes in up to 17 rooms. The prototype of 2026-12-17 (`<storage>/world-chunks-1217/notes.md`, branch poc/world-chunks-1217) drew equal pictures; standing still it gained nothing (5.35 against 6.83 ms a frame in the halls), and a warm upload cost 0.46 ms a chunk. So the gain is in walking and arriving, and a slower standing frame is a failure, not a trade.
Constraints: ADR 0428 (each family that moves deletes its node builder in the same change; unique meshes are never merged; repeated ones are instanced; knowledge never rebuilds on the main thread), ADR 0364 and 0387 (commands and text first), instant zone entry (the user, 2026-12-20: no arrival hold). No new bake step. The six performance switches keep their defaults.

Fact and owner: `room_chunks.ready` (`RoomFill`) and the ring's row: `tools/facts.py who room_fill.gd`, `who tile_ring.gd`.

## Acceptance

- A walk over prepared rooms creates no node and no mesh for the families that moved (a count, not a time).
- Main thread time a step before and after on the same walk, and the standing frame before and after, written here. The standing frame is no slower.
- Hiding, fading, cutaway, discovery, picking and seasons or weather behave as before for each family that moved.
- The same rooms look the same.

## Validation

- Fast: a smoke that walks prepared rooms and counts what was made; the smokes `tools/context_pack.py` names.
- Deep: one drawn walk before and after; one matched picture batch.

## Decisions and evidence

- The track plan of 2026-12-19 waited for a laptop tour before choosing between this and baked ring-0 terrain. The laptop is stopped since 2026-12-22 02:44. Performance chose this one: the logged walks name room building, and ADR 0428 is the user's decision.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing
Validation: none
Next action: the design, then the first family
Blockers / unverified: PERF.167 and PERF.168 change the same room files and land first
