---
id: "PERF.9"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.337"]
closed: "2026-12-06"
---

# PERF.9 — replace code-drawn items by models where they are numerous
Depends on: PERF.1 (the load test tour)
## Goal and scope

Many things are built as meshes in code at run time (an inventory of 2026-11-21: ways over the ground, floors and soil edges, room sides, borders and faces, cliffs, the stone walls room_borders.gd / low_wall_run.gd / wall_pieces.gd, hobbit holes smial.gd, rock_mass.gd, stand_ins.gd, shape_library.gd, roofs and ceilings, town and village icons, doors and ways, bridges, water and falls). Code-made meshes cost CPU to build, are often one mesh each (no batching) and get no automatic LODs. Count which are numerous in view, and replace those by a few model variants.

## Acceptance

- A count of code-made pieces per tour view, by builder.
- The top ones replaced by models (or shared meshes); the tour shows the gain.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Verdict 2026-12-06: no performance gain. Measured: code-drawn builders are under 3 % of draws (arch); models never faster than code (arch and laptop). Closed. The user, 2026-12-06 (verbatim): "The ones deemed or measured not to bring any performance boost maked as such and closed or marked as cancelled or so"


Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


Split by the user's review of the inventory (2026-11-21), in this order: PERF.26, PERF.27, PERF.28, PERF.29, PERF.30, PERF.31, PERF.32; the ground cover as textures PERF.33. Not code-made in the sense meant: the land is the bake's, the sides are the bake's (SideDraw); the ways' pieces (ground_way_builder.gd: path stones, treads, ladders), each room's shaped floor (floor_job.gd, on workers) and its soil skirt, and the cliff faces (room_cliffs.gd) are made in code per room.

The user remembers the procedural hobbit houses and caves as where the POC first lagged. Which to replace first: a Fable adviser with the counts.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

The user, 2026-11-21: code-made pieces are generally replaced by pre-generated ones (PERF.17's lower-detail versions folded in here: pre-generated models get their LODs at import).

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

### Fable's decisions (2026-12-06, the user: "Let fable be the lead, judge and designer"; <storage>/coordinator/FABLE-DECISIONS-1206.md item 7)

One path per piece, no run-time switch; a missing model is an error; the losing path is deleted with a forbid test at 0 when a slice finishes (Q2). Slice 0 (the measure: are models faster than code-drawn pieces, <storage>/advice-2026-12-06/perf-models-measure.md) comes first; nothing else of the set starts before the user sees its numbers (Q5). The winner per builder, slice 1 and any paid model wait for those numbers and the user (Q1, Q4). Integration branch perf/models-1206; nothing lands without the user's word.

### Fable's decision after slice 0 (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, from perf-models-measure.md)

Models measure the same as code-drawn pieces; the set is look work plus one speed track (the forest). This ticket: close: the count is done (code draws 6-17 of 660-700 draws in view, under 1 % of the primitives); there are no top ones to replace. No paid models now (Q4): each slice's reuse pass first, priced, the user's yes. Status changes once the user has seen the measurement.
