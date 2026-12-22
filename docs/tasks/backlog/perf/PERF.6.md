---
id: "PERF.6"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.334"]
closed: "2026-12-06"
---

# PERF.6 — the tree set made whole: missing trees alive and dead, one look, light versions
Depends on: PERF.1 (the load test tour)
## Goal and scope

The new trees (trees_1119) are ~11,000 triangles each, 2,130 in the forest view; the thicket 2,721 each, 2,941 in view. Lighter models or LOD steps for both.

## Acceptance

- Triangles per tree and per bush at each distance step written down; the tour's forest views gain.
- The look kept at play distance (pictures, the user's eye).

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Verdict 2026-12-06: done in substance by PERF.35 (11-21 model set); no performance gain to win. Folded into PERF.35. Closed. The user, 2026-12-06 (verbatim): "The ones deemed or measured not to bring any performance boost maked as such and closed or marked as cancelled or so"


Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


Census of 2026-11-20. Model requests go through docs/model-requests.md (model process).
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## The whole tree set (the user, 2026-11-21)
Moved up: the trees are reviewed all together and made complete, alive and dead. Inventory of 2026-11-21:
- trees_1119 (assets/props/meshy-trees-1119, ~11k faces each, no light set): ancient giant, broad oak, pine, fir,
  birch, beech, willow, mallorn, elm, holly; drawn under Balanced and Full. Other kinds map to them (spruce, cedar,
  larch, yew to fir; apple, hawthorn to holly; ash, maple, chestnut, poplar to beech; alder to willow).
- Missing in the new look: the dead trees (today grove_dead_branching, grove_gnarled_tall_bare, grove_old_leaning_heavy
  from the Evolution kit, and the code-made TerrainDressing.dead_tree_mesh() on the classic path; requests
  tree:dead-* in docs/model-requests.md), young trees and saplings, slender trees, small and round firs (Kenney
  tree_young, tree_slender, fir_small, fir_round still), the leaf crowns of hedges and bands (HEDGE_CROWNS, Kenney),
  the code-made deadwood of the growth barrier (growth_stems.gd: dead snag, fallen trunk with root plate). To check
  with the user: a few more species or region looks (Mirkwood dark, Fangorn old) instead of the mappings.
- Retired: the Evolution of a Tree kit (6k and its 2k copies) once the new dead trees are in; the trees-test round
  (dormant); later the Kenney classic set (once the light versions exist).
- Light versions per the PERF.34 note, similar trees sharing one.
Code (after the models): Graphics > Trees with two choices, light and full (PERF.34 "Two levels"); NatureKit's trial/2k paths and the classic Kenney set retire; light models imported at 512 px textures.
Overlaps FIX.578 (only new trees; stage shots): its tree_trial change and this ticket's set go together.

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

Models measure the same as code-drawn pieces; the set is look work plus one speed track (the forest). This ticket: close into PERF.35; its owed line (triangles per tree per distance step) moves to PERF.7. No paid models now (Q4): each slice's reuse pass first, priced, the user's yes. Status changes once the user has seen the measurement.
