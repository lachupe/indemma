---
id: "FIX.266"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.266"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.266 — Bake: a built-name room under the open sky held as a floor plate over a drop (8343 Animal Pen class)
## Goal and scope

The user, 2026-10-24 (MAPEDIT.91, 8343 Animal Pen): "this room breaks the terrain somehow"; why "terrain again broke down under the
squeezed in room". Cause (MAPEDIT.91, "Cause of the terrain break"): `bake/fine.py` `natural_places()` skipped every INDOORS room
whose name hits `PLACE_BUILT` (`pens?`, `yards?`, `farms?`, `huts?` ...), so `bake/surface_plates.py` (`kind "floor"`, INDOORS in
`PLATE_TERRAINS`) made it a flat floor plate and `plate_sd()` held the land at it over its whole rect: 8343, read under the open sky
(readings.json `sky: open`, MAPEDIT.45), stood 18.3 over the valley east of it, a table top on a column. The client's mirror
(`tools/found_gd/rooms/place_floor.gd` `PlaceFloor`) made the same choice.

One rule, bake and client: a room whose sky a layer states open is a natural place (its floor the land's) unless its name names a
thing off the ground, afloat or the top of a structure (`PLACE_RAISED` / `PlaceFloor.RAISED_NAME`: towers, walls, roofs, battlements,
platforms, bridges, balconies, trees, stairs, docks, boats, ferries, gates, castles, keeps, terraces, lofts, wells, holes ...). A house,
a hut, a farm, a pen, a yard, a fold, a garden under the open sky is a roofless ruin or an enclosure on the ground. The town rule
(more compass ways to CITY than to the land) still makes a built floor.

Owned paths: `bake/fine.py` (`PLACE_RAISED`, `SKY_LAYERS`, `stated_skies()`, `natural_places()`), `tools/world_bake.py`
(read stage: `stated_skies()`), `tools/found_gd/rooms/place_floor.gd`, `src/shared/map/map_overlay.gd` (`open_skies()`), `src/shared/map/map_catalogue.gd`
(`open_skies`), `src/shared/map/layout_pipeline.gd`, `bake/held_over_drops.py` (plates), `bake/verify.py` (`verify_held()`),
`tests/place_floor_smoke.gd`, `tests/ground_edges_smoke.gd` (a natural INDOORS place gives way to the land), `tests/test_held_over_drops.py`.

## Acceptance

- Natural places map-wide (the map, the shipped layers): 964 -> 976; the 12 new ones are all INDOORS, open sky, built name on the ground:
  2069 A Crumbling House, 2803 A Pig Pen, 3029 In a Farm, 8343 Animal Pen, 16154/16158 Canyon Floor, 99000 Earile's Garden of
  Meditation, 103000 Fountain Court, 110531 Sheepfold, 113742 Ruined Hut, 113746 Ruined Farmhouse, 115513 Fenced Duelling Yard.
  Of these the bake stamps 6 (the others stand in spaces, and 8343 is an instance on main, MAPEDIT.91): their floor plates become the
  land's (`blob`). The open-sky rooms with a raised name keep their floor (17759 An Abandoned Watchtower, 111275 Ferry in the Anduin,
  119736 Flowery Terrace, 103784 A Deep Hole, the tower tops, the battlements).
- The check (`world_bake.py --verify`, `bake/held_over_drops.py`): every built floor plate with a side a storey (4) or more over the land
  6 units out is listed; it fails at a cell's width (16): higher over the land than the room is wide, a column, no terrace. The shipped
  data/world (before MAPEDIT.91's instance) fails on 8343 (18.31); main's trial bake passes (deepest 119241 Mirror of Ice 11.66, 760 The
  Stables 10.27, 7730 Small Hut 9.39).

## Validation

See the handoff. `python3 -m unittest tests.test_held_over_drops` (the rule, the lists equal to the client's, the check on made-up
plates); `tests/place_floor_smoke.gd` (the client's rule through `MapOverlay.open_skies()` and `MapCatalogue.open_skies`).

## Decisions and evidence

- "Natural whatever its name" (the first proposal) would have laid 30 open-sky rooms with raised names (tower tops, battlements,
  ferries, balconies, tree platforms) on the land: the raised list keeps them built.
- The stated sky only (the overlay's room entries, `SKY_LAYERS` in MapOverlay.DEFAULTS order), not SkyRule's derived sky: the bake has
  no SkyRule, and the stated sky is what a reader or a hand said. data/world_overlay.json (the user's working layer) is not a bake input.
- The census of the 157 floor plates (MAPEDIT.91) and the check's thresholds are from main's trial bake
  (`storage/tmp/bake-fixes/main/world`): the report-only band 4-16 holds 8 roofed or dug rooms (a hut, the stables, ice caverns); a
  cut terrace is right for them.

Closed 2026-10-25 by test: world_bake.py --verify held_over_drops check (no built floor plate a cell wide over the land beside it) and place_floor_smoke/seat_vertical_smoke, release bake verify ok at 7574f6012, map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-24 (Europe)
Commit: branch fix/bake-plates-reaches (see the report to the coordinator for the SHA)
Implemented: the rule in the bake and the client, the plate check in --verify, the tests.
Validation: release trials main vs branch in `storage/tmp/bake-fixes/{main,branch}`; see FIX.267's handoff for the shared numbers.
Next action: the coordinator lands it with a release bake (the land of the 6 rooms changes; found refresh as for any release).
Blockers / unverified: **found refresh needed** (code that seats a way changed): `tools/found_refresh.sh --dry-run` lists one entry,
space:root-cellar's stairwell seat (entered by 113746 Ruined Farmhouse down, now a natural place), UNEXPLAINED by a layer: the found
layer's owner accepts it by hand. Until then layout_pipeline_smoke, seat_vertical_smoke, adopt_overlay_smoke and discovery_smoke fail
on that one space (main's client on the same trial world passes them). The user's look at a changed pen in play.
Proposed TODO / changelog text: FIX.266: a built-name room under the open sky (a pen, a fold, a roofless ruin) stands on the land as a
natural place, in the bake and the client, unless its name names a thing off the ground; --verify fails on a floor plate a cell's
width over the land beside it (8343 Animal Pen stood 18.3 over its valley).
