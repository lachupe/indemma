---
id: "FIX.265"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
legacy_id: "FIX.265"
owner: "unassigned"
closed: "2026-10-24"
---

# FIX.265 — Three hand placements of a front Portal are not applied: no `front` with them (bear's cave, two hobbit holes)
## Goal and scope

data/overlays/layout_hand.json gives three spaces a Portal at the way the rules enter them by, with an `at` and a `size`,
but no `front` of their own: space:a-bear-s-cave-in-the-ridge (`mume:1904810 west`, at [484, -62]), space:a-hobbit-hole
(`mume:6305497 north`, at [179, -69]) and space:a-hobbit-hole-2 (`mume:6305497 east`, at [180, -70]), each 1 by 1. A
Portal under a way key that is not the hand's `front` is another way's (SpaceSchema.said_ways()); at the main way the
layout draws the front Portal by its own fit, so these places have no effect, as before FEAT.83 step 5 (they were the
same then: the identity proof shows no difference).

Decide: apply them (state `front` for each, or move the fields under SpaceSchema.MAIN_WAY, `"front"`), which moves the
three models to where the hand put them, or drop the three lines.

## Acceptance

- The user's choice applied; space_dump --all differs only in those three spaces' front Portals (if applied).

## Decisions and evidence

- 2026-10-24, found in FEAT.83 step 5 (branch feat83/5-final) while reading the hand layer's Portals.
- 2026-10-24, FEAT.105 cleanup (branch feat105/no-old-way): applied, as the coordinator's brief says ("FIX.265's three
  hand Portals included"): each hand line states its `front` (layout_hand.json; mapedit90.json for the two of that spec).
  A Bear's Cave in the Ridge's mouth stands in the cell west of 9020 (484, -62), 1 by 1, where the hand put it (the fit
  had stood a 7-unit spot inside 9020); the two hobbit holes' Portals equal the fit's (footprint_by "hand" now, nothing
  moves). space_dump --all differs in those three only (the bear's cave's Portal, transforms and front fit; the holes'
  footprint_by); the bake answer gains the bear's cave's footprint cell and its front Portal there. The cell's land is
  the release bake's to lay level (until then a dark square in the ridge's face: storage/tmp/feat105/after/bear-cave-9020.png).

## Handoff / resume

Updated: 2026-10-24
Done on feat105/no-old-way (FEAT.105's branch). Next action: none; the land at (484, -62) settles with the next release bake.
