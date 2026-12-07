---
id: "FIX.507"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
landed: "1cc773b8e0fd 2026-12-04"
stage: "user"
stage_note: "verified by shots 2026-12-07: yes: the floor of 117114 Edge of the Brush is solid earth with no translucent water sheet over it, and the pool's water stops at the north bank below the room ("
---

# FIX.507 — A land room moved onto a water reach is covered by the reach's translucent sheet (117114 Edge of the Brush after MAPEDIT.621): the floor reads transparent
## Goal and scope

MAPEDIT.621's acceptance, the user 2026-11-14: "Moving the room resulted in transparent floor in this room." 117114 Edge of the Brush (BRUSH, a world room of storey 0) was moved half a cell west by batch 2 (middle 222.5,-39, spanning 222.0 to 223.0: the east half of cell 222 and the west half of its authored cell 223), next to the river pool under its bank and the Wolves' Den's mouth.

Off-screen captures on main (2026-11-14, ~/mume/storage/instance-ground-2026-11-14/before/o-117114.png, o-117114-low.png, e-117114-n.png): from the side the room's ground is a see-through sheet at the character's feet, the bushes' stems showing through it, with the pool's flat dark water reaching up to the room's west edge.

Not the instance-floor class (FIX.504: frame land over instance floors); this is the world's land and water. Diagnosis not finished; candidates to check first:
- GroundHeight.land_holds() asks the room's authored cell (MapLayout.cell_of(), 223,-39), not its drawn rectangle: the room lays no plate (MapTerrain: `surfaced` returns before the plate) while half its rectangle lies over cell 222, whose land is the river's bank or bed;
- the water reach of the pool (WaterReaches, the bake's mask) still covers cell 222 under the moved room, its translucent sheet at or over the room's floor.

## Acceptance

- 117114 shows an opaque floor of its own (or the land's) at its level, no water sheet over it.
- Rule with a census over every world room whose drawn rectangle leaves its authored cell (hand-moved by part of a cell): its ground is drawn (plate or held land at its floor) and no water sheet stands over it.

## Validation

A map-tier census test of the rule, tools/quick_gate.sh; one off-screen capture of 117114 after the fix.

## Decisions and evidence

Found while diagnosing FIX.504 (branch fix/instance-ground); MAPEDIT.621 holds the user's words.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: none
Implemented: nothing yet (diagnosis only)
Validation: captures above
Next action: confirm which candidate (land_holds by authored cell vs the reach's sheet) with a probe of 117114's Ground node and WaterReaches, then fix at the source
Blockers / unverified: the cause is a hypothesis

## Rerun 2026-12-04 (UI Fixes, wide2)

The laptop's development view of main 570a0b780 (storage/dev-1204/fix507/fix507-117114.png, orbit:0:0.9:30): 117114 Edge of the Brush
stands on solid brush ground, the pool north of it; no see-through floor, no sheet over the room. No code changed here; the candidate in
the record (GroundHeight.land_holds() asking the authored cell, not the drawn rectangle) is still how the code reads, but the bake's land
under the moved rectangle (FIX.764, one land under one rectangle) seems to have taken the case away. Judge on the picture.

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.507/2026-12-07-117114-play-north.png
- <keep>/finds/after-pictures/FIX.507/2026-12-07-117114-play-south.png
- <keep>/finds/after-pictures/FIX.507/2026-12-07-117114-overview.png
- <keep>/finds/after-pictures/FIX.507/2026-12-07-117114-close.png
