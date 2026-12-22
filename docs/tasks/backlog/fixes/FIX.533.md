---
id: "FIX.533"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.365"
closed: "2026-12-12"
---

# FIX.533 — The ledges' notch is lost to the planes stage's later passes: 38 of 55 shipped courses not on their land
## Goal and scope

Found by MAPEDIT.796 (15242 Foothills of Caradhras, the user: "the ladder placed in this room is broken, totally"). The release plans
the ledge courses on stage 1's land (`bake/steps/ledge_input.gd`), stage 2 cuts their notch in the surface (`surface_bake.notch_ledges()`),
and then the planes stage (`tools/planes_faces_stage.py`: the tiles' solve, `massifs.apply()`'s up/down steps, word cliffs, the join)
writes the land again over every room's tile. The notch does not survive: seated on the shipped land (each tread on the land + 0.12,
as `GroundWays.between()` does), 38 of 55 shipped courses are no whole zigzag (`GroundLedges.ledge_whole()`), and the whole ones stand
up to 9.8 off their planned heights. At 15237|15242 the massif step is a sheer 3.4 face on the cell line and the lanes sit on its cut,
on the cliff's top past a 3-unit jump.

MAPEDIT.796 made the client draw a ladder for any shipped course whose seated lanes are not whole (`chosen_by` "notch lost"), so no broken
ledge is drawn; ledges drawn went 54 -> 17. This ticket is the bake side: give the ledge's course one owner on the bake's final land
(FIX.246 section 3's "one owner of the course").

Tried in MAPEDIT.796 and not enough: `notch_ledges()` once more on the final land (a scratch copy of data/world, the plates held):
46 of 55 seated broken, worse, since the lanes lie on a cut line (the face's vertical cut), where the land read jumps.

## Acceptance

- Every course in ledges.json, seated on the shipped land, is whole (a --verify check in `bake/verify.py`), or is not shipped.
- The courses are planned on the land they are drawn on (after the last pass that writes it).

## Validation

A release (or preview) bake; `tools/ways_census.gd` CENSUS ledges count against shipped; the verify check.

## Decisions and evidence

- Census and probe outputs: the sibling `storage/m796/` (not committed) (probe2.txt: per course whole planned/seated and the largest offset).

## Handoff / resume

Updated: 2026-11-15
Next action: design the owner (plan after the join, or notch with the cut bits cleared under the lanes).
Blockers / unverified: none

## Under FIX.365 (2026-12-03)

Acceptance item of FIX.365 (P0, room.floor, one owner): this is a kind of bake/verify.py guarantee_faults()'s read-back list, closed when its kind reads 0 broken on a release.

## Superseded 2026-12-11 by FIX.365

An acceptance kind of FIX.365's read-back list (ledge notch lost to later planes passes); it closes when that kind reads 0. Closed 2026-12-11 in the Track C triage: duplicate of FIX.365.
