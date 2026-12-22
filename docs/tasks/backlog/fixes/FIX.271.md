---
id: "FIX.271"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.271"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.271 — River Lhun 104394: the gulf's water meets the sea at the sea's level and reads as the sea
## Goal and scope

The user, 2026-10-25, at River Lhun 104394 (the Grey Havens, the Gulf of Lhun), release bake 68327eeaa, with a screenshot (blue sea
west, a strip of land, then the river as a flat murky grey-green surface): "It does not look like water. It still has this 'there is
a western bank of earthwall' on the west. The geometry needs to be fixed as well, i guess."

Folded in the same day, by Iron Bridge 238 and the River Lhun: "Strange steps in the water"; "Bridge is just gray"; "The bridge in the
background overlaps with texture underneath it. And the river actually does connect under the bridge. Rooms 104347 and 104453.
Interestingly, the 104453 is down exit from the bridge, but it is not under the bridge. So we just need a river connection under the
bridge, an artificial one." And at 15265 Bridge in the Pass: "Also redhorn - is there is a bridge, it has to be over something.
Description strongly suggests a canyon below etc".

And at 115363 Stone Bridge (Southern Mirkwood): "The bridge does not touch the canyon border. And the rooms 115360 and 115361 are in
general cut way too hard. The inner core of the room is also involved into canyon. And the bridge should be higher." Rules: a deck over a
cut sits at the lower of its end rooms' floors (bridges_under.rim_decks(), the floor stage); the gorge keeps 4 units off every other room
(surface_features.gorge_clear()). The trial of 2026-10-25 failed verify on 11 bridges: 9 with water on one side only (the planes tiles
dropped the water stage's line to the deck's middle: carve_and_fill() now draws it), 2 narrow cuts the check misread (it reads the
deck's middle along its span now); 21792's brook spanned in its words (SPANS_WATER); four with no reading listed in the verify note.

Owned: tools/water_bake.py, bake/{open_sides,surface_features,surface_recipe,surface_io,fine_stage,hand,planes_region,verify,
bridges_under}.py, tools/surface_bake.py, tools/world_bake.py, tools/planes_faces.py, src/world/{water_reaches,world_surface}.gd,
src/runtime/world/shaders/water_reach.gdshader, src/runtime/bodies/object_bridges.gd; tests/test_water_bake.py, tests/test_bridges_under.py,
tests/sea_colour_smoke.gd, tests/props_smoke.gd.

## Acceptance

- Every hand's room of the sea (sea_sides_hand.json open_sea) is in a reach at the sea's level (water.json `sea`, checks
  `sea_rooms_not_at_sea` empty; verify fails otherwise); the water joined to it under that level is at it too (tidal).
- No land over the water along the open sides (open_sides_over_water empty); the sea's water runs 10-14 units past them.
- A sea reach is drawn in the sea's colour with its calm waves, no wet band (sea_colour_smoke).
- Under every bridge deck the rule covers (water beside, or a cut's words) there is water or land a unit under the deck (verify).
- The iron bridge's iron is the palette's, in plates (props_smoke).

## Validation

- `python3 -m pytest tests/test_water_bake.py tests/test_bridges_under.py` (22 pass; the sea tests fail with the rule taken out).
- Bake unit tests touched: test_falls, test_bake_*, test_held_over_drops, test_updown_steps, test_massifs, test_mountain_banks,
  test_land_features, test_word_cliffs, test_sample_drawn: pass.
- Godot: sea_colour_smoke passed; props_smoke: the iron checks pass, one failure not ours (mapedit_timber_outlook's mesh,
  assets/props/meshy-mapedits/Timber_Outlook.glb missing from the store checkout); quick gate: see the handoff.
- NOT baked: needs a trial release bake (world_bake + planes stage), then `world_bake.py --verify` and the map tier. No visual check.

## Decisions and evidence

Diagnosis (data/world of 68327eeaa):
- The sea's level is 0: the bake's heights are units above the sea (bake.json heights.height_curve[0] = [0, 0], lift_of(0); the box
  beyond the DEM is filled at 0). The world's sea is the terrain drawn blue where classes/sea_mask say sea, at the land's height:
  about 0 off shore (-0.1..0.04).
- Reach 62 (28 rooms: the gulf 104369-104394, 104399, 104400) was a lake because lake_bodies() makes any 2x2 block of water rooms a
  lake at its lowest floor; the solve put the gulf's floors at -1.85, so the water stood 1.85 under the sea beside it. Nothing in
  the water stage knew the sea.
- The bank strip: open_water_areas() held the land across the open sides at the room's floor - 0.25 (-2.1), and it climbed back to
  the sea's 0 over 3-4 cells (a sea-coloured slope over the river); the open zone's water reached only 5-10 units past the side,
  while the land shader's blend of the room's ground runs about two thirds of a cell past it and, outside the water mask and over
  the level, draws the bank's earth (world_terrain.gdshader, `levels_here && watery && !under_water` -> land_ground) and holds the
  sea's colour off (`sea *= 1 - room_share`): the strip of earth.
- The murky look: the reach sheet (water_reach.gdshader) has only lake and marsh colours: deep_color slate green at 0.94 opacity over a
  2.2 deep bed; the sea's look (SeaLevel.SEA_COLOUR, sea_waves) was the room floor's only, under the sheet.
- 7b659ba01 fixed the bank and shore inside the rooms (no levee in the apron, water over the side) but kept the level and the hold
  at the room's floor; the strip check reads 4 units past the side only, so it passed (open_sides_over_water []).
- Bridges: the planes stage kept only portal/deathtrap/ridge areas and held every bridge plate as hard ground, so every gorge the
  surface cut under a bridge was filled to the deck (15265 Redhorn at 121.5 under a 121.7 deck); 875's water rooms are 0.31 of a cell
  off its cell, past water_links()' exact side touch, so no river ran under it; 104396/104397 (0.125 apart) were never linked,
  two reaches meeting at -1.34 and -2.60 (the steps); 469 such way-joined pairs over the map.
- Rule choices: the sea reach is raised to the sea (not the sea lowered to the reach); the shore beside it (20 rooms on the shipped
  data: the Havens' trails at -0.4..0, island 104368 at -1.4) is raised BANK_UNDER over the sea, the hand's floors kept; tidal rooms
  on the shipped data: 63 (the lower Lhun up to where it stands over 0, the southern gulf 110xxx).
- The combined trial 00424d2de's captures (104364, Iron Bridge 238), read on its world: (1) the gulf's water met the deep sea on one
  column, x 59.81, along 11 cells (main: x 60.06, the same line from OPEN_REACH): SEA_REACH's 4 units of noise a few points across were
  two points either way. Now 10 to 22 units by a noise 9 points across (open_sides.sea_reach_units()), no bank within it
  (apron_past()). (2) The pool by the bridge is the tributary 900/901, the same points in main and the trial (the planes stage's
  channel); what is new is its colour: the tiles re-solve the water into reaches of their own and dropped the `sea` mark, 39 rooms of
  the sea's water in 4 reaches at 0.0 (2364, 2368, 2651, 2656) drawn as a murky river beside the sea's water, the seam on the cell's line
  x 64.5 under the bridge. planes_faces.sea_mark() keeps it. Both ride the next trial (fix/bridge-brook-13847).

Closed 2026-10-25 by test: world_bake.py --verify (sea_rooms_not_at_sea and open_sides_over_water empty, water or land under every bridge deck), sea_colour_smoke (a sea reach in the sea's colour) and props_smoke (the iron bridge's iron in plates), release bake verify ok at 7574f6012, map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-25 (CEST)
Commit: fix/lhun-river-sea (see the branch head)
Implemented: water_bake.sea_reaches() / sea_shore_floors() and the sea's open sides (SEA_REACH, the hold at the sea's floor);
water.json `sea` drawn as the sea; water_links() BRIDGE_GAP and WATER_GAP (planes carve reads them); gorge words and ends; the planes
stage keeps the gorges; verify's sea and bridge checks; iron in plates.
Validation: unit tests and two smokes as above; no bake.
Next action: a trial release bake on this branch (the planes stage included), then --verify; look at 104394, 875, 238, 15265.
Blockers / unverified: the effect of WATER_GAP on the 469 way-joined pairs (more joined rivers, fewer breaks, maybe new ramps);
the 22 covered bridges now checked may not all be fixed by the rules (the check will name them); the 8 bridges no rule covers
(causeways 11603 and 14323/14330, flets 21924, rope bridges 119246/119249, 120627 Old Thickets, 21792) are the hand's.
Proposed TODO / changelog text: FIX.271: the gulf of Lhun and the tidal Lhun stand at the sea's level and are drawn as the sea, no bank
between them and the sea; every bridge spans water or a cut (Redhorn's canyon, the tributary under 875); needs a release bake.
