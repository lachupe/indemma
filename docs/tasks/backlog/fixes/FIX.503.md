---
id: "FIX.503"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.834"
closed: "2026-12-12"
---

# FIX.503 — Two rooms drawn on one rectangle: one room's way walks through the other's closed side (5400 west under 5426's way to 5427)
## Goal and scope

Found by FIX.496 (MAPEDIT.696, the user 2026-11-13: "why is there an opening to the west" at 5400). Room 5400 and room 5426 are drawn on the
same rectangle (edges.json.gz `world`: both [295.833, -82.9, 0.556, 0.6]); 5426's exit west to 5427 crosses 5400's west line, so the cave kit
wall of 5400 west (no exit) leaves a 2.2-unit gap for that way (bake/side_kits.py lay(): another room's way across the line gets a gap). The
same kind of gap stands at 2217 west (108548's way, 5.6 units), 7298 south (7285/99911's way) and 118094 north. The look is right for the
way; the layout is not: one room's passage walks through another room's closed side. Owned: the layout of rooms drawn smaller than their
cell (FEAT.210 small rooms, MapLayout / the hand layouts of the place), not the side pieces.

## Acceptance

- No room's closed side (no exit) is crossed by another room's way: the rooms sharing a rectangle get their own places, or the way runs
  where no closed side stands. A count over the map (kit sides with a gap left for another room's way, side_kits.lay()'s `left`) -> 0.

## Validation

quick_gate; the count on a preview world (the FIX.496 census, bake/side_census.py, already exempts these gaps as another room's way).

## Decisions and evidence

FIX.496's census on the release land of 2026-11-14 (storage/tmp/fix496 on arch): the four kit sides above were the only walkable exitless
sides left after FIX.496 before their gaps were counted as another room's way.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: none (filed by the FIX.496 session)
Implemented: nothing
Validation: none
Next action: decide where 5400 and 5426 stand (the place's readings / layout), then the class over the map
Blockers / unverified: whether the user wants the two rooms apart or the way moved

## Superseded 2026-12-11 by FIX.834

The same class: a way across another room's closed side; FIX.834 lists the pairs, this one's four kit sides (5400, 2217, 7298, 118094) are among its cases. Closed 2026-12-11 in the Track C triage: duplicate of FIX.834.
