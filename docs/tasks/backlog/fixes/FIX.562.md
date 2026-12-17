---
id: "FIX.562"
kind: "fix"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# FIX.562 — Three elven tower fronts are unlaid: 1647 north, 1732 south, 1838 east ('the room has no plate on the land'), so the elven tower model never stands there
## Goal and scope

Three tower ways in that the room words make elven towers are never stood by the bake: data/world/mouth_seats.json `buildings`
holds them with `"laid": false, "why": "the room has no plate on the land"`:

- `1647:north` (piece tower, 8 x 8, a hand front: along 0, inside false)
- `1732:south` (piece tower, 8 x 8, a hand front: along 0, inside false)
- `1838:east` (piece tower, 8 x 8)

So bake/building_fronts.py never lays their land or gives them a model (TOWER_PICKS elven -> `ks2_tower_small_elven`, the
user's kept model); the game falls back to the edge's own model (Elven_Lighthouse) or EntranceModels' look. Of the elven tower
fronts only Elostirion (1191) gets the elven tower today. Owned paths: bake/building_fronts.py (lay_all, the plate lookup),
bake/mouth_land.py (the plates), whatever stage writes a room's plate.

## Acceptance

- Every building front whose room is drawn on the land gets a plate, or its unlaid reason names a real cause (the room is
  inside a space, under a roof, on water), never "no plate" for a room that stands on the land.
- 1647 north, 1732 south and 1838 east stand an elven tower model on their side line, door to the room, no spike, the whole
  room judged in a picture.

## Validation

`python3 -m pytest tests/test_building_fronts.py`; one preview bake of the fronts' steps with `--then=capture:1647,1732,1838`
(never while a package runs); quick_gate before hand-over.

## Decisions and evidence

- Found by the Models session's worker on fix/numenorean-after-bake (2026-11-19) while counting tower fronts per culture after
  package m1119h (main 65de2f5fa): elven intact 1 (1191), these three unlaid.
- Why these rooms have no plate is not known yet: check whether they are rooms of a space or a miniature (a tower whose rooms
  are an instance), or rooms the plate stage skips.

## Handoff / resume

Updated: 2026-11-19 (Europe/Berlin)
Commit: none
Implemented: nothing (ticket only)
Validation: none
Next action: find why the three rooms have no plate (mouth_land plates), then fix the class at its source
Blockers / unverified: none

## Narrowed (2026-12-17)

Old-bugs batch 8, narrowed after review: 1647 and 1732 are done (below); 1838 stays open.

- All 20 building rows that main's data/world/mouth_seats.json leaves unlaid with "the room has no plate on the land" are
  rooms of spaces drawn in their own frame (found.json and layout_hand.json spaces). 1647 Light Jetty is in
  space:the-grey-havens, 1732 Windblown Jetty in space:the-grey-havens and space:lighthouse-2, and 1838 Mindon Eldalieva in
  space:valinor. surface.json's plates are the world land's rooms only, so the reason names the real cause: the room is not
  on the world's land. tools/entrance_report.py already leaves such fronts out ("a building entered from a room that is not
  on the world's land: the game stands it at that room's side").
- What stands (edges.json.gz `portal`): at 1647 N (into space:inside-the-lighthouse) and 1732 S (into space:lighthouse-2) the
  elven model Elven_Lighthouse; at 1838 E (into space:inside-the-mindon) the white_tower look of the elven regions
  (bake/edges/portal_look.py). For the two lighthouses the models drawn now are the right ones.
- Open: 1838 E. The review found the user's words of 2026-10-10 (A.18, the thirteen Meshy imports): "new tower to
  replace most of our white towers", then "Take all of them, assess where to use", with the census naming "white tower 2
  (Mindon, Elostirion)". Elostirion took the small elven tower; the Mindon still draws the generic white_tower look.
  Next action: the Mindon's way-in (1838 E into space:inside-the-mindon) draws the new elven tower, by the way-in look's
  rule (bake/edges/portal_look.py), not a hand line; needs a bake.
