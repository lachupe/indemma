---
id: "PERF.7"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.335"]
closed: "2026-12-06"
---

# PERF.7 — all the green stuff: thicket, bushes, ferns, flowers, side greenery reviewed and remade
Depends on: PERF.1 (the load test tour)
## Goal and scope

The thicket (Side_thicket) is heavy for a bush (2,721 triangles) and everywhere along room sides. New thicket models, cheaper and better looking.

## Acceptance

- A new thicket set in use; triangles per bush and the forest view's cost in the results table.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Verdict 2026-12-06: closed as a perf ticket. The laptop draws the forest fine (13.7 ms standing, 43-47 fps walking, 377 draws); the slow road leg is room dressing (PERF.14), not greenery. The user, 2026-12-06 (verbatim): "The ones deemed or measured not to bring any performance boost maked as such and closed or marked as cancelled or so"


Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


Census of 2026-11-20. Through the model process (docs/current/model-process.md).
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## All the green stuff (the user, 2026-11-21)
Moved up and widened from the thicket alone to every piece of greenery. Inventory of 2026-11-21:
- Side pieces (data/world/side_pieces.bin): thicket 162,162 records (Forest_Edge_Thicket_Dark, ~2.7k faces), tuft
  41,971 and crown 10,090 (code shapes), reed 40,258 (code; the lcplants reed_clump_a-d models exist, unused there).
- Bushes: 8 Rustic bushes (~4k, 6k; reduced copies 650-800 made in Blender before the never-cut rule), the hedge masses
  built from them (room_hedges.gd), Quaternius Bush_Common_Flowers.
- Ground cover with no model (cover_clutter WANTS_MODEL): wildflowers, clover, thistles, roses, weeds, bracken, thorns.
  Kenney still in use: fern, grass, flowers, mushrooms, wheat, corn, stump, logs. lcplants (bramble, gorse, nettle,
  heather, blooms, reeds, fallen trees, crops) are fine as they are.
- Stays code-made: the near grass layer (fine_grass etc., 6-40 faces a clump; no model is cheaper).
Light versions per the PERF.34 note; the mass side pieces light only.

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

Models measure the same as code-drawn pieces; the set is look work plus one speed track (the forest). This ticket: rescope to the forest cost track (Mirkwood 8778: greenery 209 draws, 514 k primitives in view, 14.5 M triangles built): first the split per mesh and whether import LODs are chosen (probe, arch and the laptop preset), then distance through draw_reach.gd's dial ranks, then LOD fixed for the whole set at import, density last and only as a question to the user with pictures. A laptop run is needed before any forest change is judged. No paid models now (Q4): each slice's reuse pass first, priced, the user's yes. Status changes once the user has seen the measurement.

### Fable's decision after the laptop run (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, <storage>/perf/models-1206/laptop/SUMMARY.md)

The laptop draws the forest easily (Mirkwood, laptop preset, Mobile: 13.7 ms standing, 42.8 fps walking, 377 draws, 114 k primitives, 0 late steps); the slow frames are explorer.areas, crowd and the HUD, not greenery. Close: distance, LOD or density buy nothing here, density would cost the look. The numbers this ticket and PERF.6 owed go in from what is measured; no new run. Supersedes the rescope above.
