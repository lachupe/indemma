---
id: "PERF.26"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "Blue Mountains"
---

# PERF.26 — stone walls as models: room_borders, low_wall_run, wall_pieces replaced by kit pieces
Depends on: PERF.1 (the load test tour)
## Goal and scope

The walls the room's words ask for (room_borders.gd: natural or built), the low walls (low_wall_run.gd) and the wall looks the kits lack (wall_pieces.gd: wooden walls and others) are built in code. Replace them by wall kit models (straight, end, corner, gap, a few variants per look), placed as multi-copy meshes; they may well look better too.

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

Verdict 2026-12-06: no performance gain (models measured the same or slower than code on arch and the laptop); kept only as look work, P3, waits for the user's look at the model gallery. The user, 2026-12-06 (verbatim): "The ones deemed or measured not to bring any performance boost maked as such and closed or marked as cancelled or so"


Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


The user, 2026-11-21: "We got to start with this!" First of the code-made replacements (PERF.9).

## Moved up with the model work (the user, 2026-11-21)
Pictures and models now, with the trees and the greenery. Also in scope: the rough-stone, timber and earth "look" walls
of wall_pieces.gd (a rough-stone batch exists: docs/image-batches/2026-11-14-rough-stone-walls.md), the boulder walls
of barrier_rocks.gd, the fences of stand_ins.gd and fence_doors.gd (post and rail, split rail, wattle, palisade;
module:palisade-run-village exists). Wall modules have full and light versions (PERF.34).

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

### Fable's decisions (2026-12-06, the user: "Let fable be the lead, judge and designer"; <storage>/coordinator/FABLE-DECISIONS-1206.md item 7)

One path per piece, no run-time switch; a missing model is an error; the losing path is deleted with a forbid test at 0 when a slice finishes (Q2). Slice 0 (the measure: are models faster than code-drawn pieces, <storage>/advice-2026-12-06/perf-models-measure.md) comes first; nothing else of the set starts before the user sees its numbers (Q5). The winner per builder, slice 1 and any paid model wait for those numbers and the user (Q1, Q4). Integration branch perf/models-1206; nothing lands without the user's word. For this ticket: waits for FIX.793 S3.

### Fable's decision after slice 0 (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, from perf-models-measure.md)

Models measure the same as code-drawn pieces; the set is look work plus one speed track (the forest). This ticket: rescope to a look ticket, P3: earth and cloth walls and the timber rail; still waits for FIX.793 S3. No paid models now (Q4): each slice's reuse pass first, priced, the user's yes. Status changes once the user has seen the measurement.
