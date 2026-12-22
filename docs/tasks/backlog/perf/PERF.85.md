---
id: "PERF.85"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "c584eca99f7f 2026-12-10"
closed: "2026-12-10"
---

# PERF.85 — the forest band's reach by preset and camera, through DrawReach (laptop draws it less far)
## Goal and scope

The user, 2026-12-10, on the weak laptop (an integrated GPU that shares CPU and RAM with the game):

- "Okay, i just saw my weak laptop still struggling as hell. May suspects - amount of polygons, draws, heavy shaders."
- "Its a non-discrete adapter. If cpu and ram are busy, gpu struggles and vice versa"
- "I think main issues might be trees and other smaller objects."
- "What I also see happening is that rooms get "detailed" very slowly. May be we should change how the laptop renders the
  rooms around the player to less aggressive filling?  Because it just does not manage to render all of them anyways."

The forest band (MapFiller's chunks of ForestBand's trees, the wood drawn past the rooms) had no visibility range and its
reach by preset was MapFiller's own number (DETAIL "reach": 150 / 200 / 240 units), outside DrawReach. Study:
docs/perf/hlod-lod-study.md ("The trap: ranges are measured from the camera"; the band is 3.8 of 5.6 M primitives in
Fangorn's first-person view); PERF.41 made DrawReach the one owner of ranges and left the band out.

Now the band's reach is DrawReach's (`band_reach(detail, in_eyes)`), both for which chunks MapFiller builds and for the
range every band layer carries (`DrawReach.band()`): from the body, following the zoom as every DrawReach range does
(FIX.552 cannot return), and tighter through the eyes, where the camera is the body.

Fact and owner: new: band.reach, owner src/runtime/render/draw_reach.gd:band_reach

## Census (by reading, 2026-12-10)

| Class | Built by | Had a reach | Has one now |
|---|---|---|---|
| Forest band layers (`Filler_*`, `Beyond_*`) | MapFiller.make_layer() | no range; chunks built by MapFiller's own number | DrawReach.band(): band_reach + a layer's half diagonal, from the body |
| Band shadow layers (`Shadows_*`) | MapFiller.lay_shadows() | built 2 cells round the body | the same, and the band's range |
| Room trees, bushes, rocks, grass (`Terrain_<kind>`) | TerrainDressing.lay_groups() | DrawReach.decor() by height for kit trees only (a tree over about 2 units has no end); shadows DrawReach.tree() | the window's reach ends them: DrawReach.window_cells() (PERF.86) |
| Wood crowns (`WoodCrowns`), room tree crowns (`TreeCrown`) | wood_crowns.gd, room_trees.gd | none (a room's children) | the window's reach (PERF.86) |
| Band kit (hedges, tree lines on a side) | band_kit.gd | shadows only (DrawReach.tree()) | the window's reach (PERF.86) |
| Barrier batches | barrier_batch.gd | shadows only | the window's reach (PERF.86) |
| Side pieces and kits | side_draw.gd | small pieces DrawReach.decor(); tiles built to SideDraw.REACH 130 / 190 / 250 | unchanged (SideDraw.REACH is still its own number: a copy to move, not done here) |
| Cover clutter (grass, scatter) | cover_clutter.gd | DrawReach.within(), reach from CoverPlan.DETAIL | unchanged (the number is CoverPlan's: a copy to move) |
| Place cover, particles | place_cover.gd, place_particles.gd | built by their own "reach" from the body, no range | unchanged |
| Surround tufts | surround_cover.gd | DrawReach.camera_end() | unchanged |
| FarTree | far_tree.gd | makes mesh levels, draws nothing | n/a |

## The numbers and why

| Detail word (presets) | band from above | band through the eyes | before |
|---|---|---|---|
| near (Laptop, Minimum) | 112 | 96 | 150 |
| normal (Balanced) | 200 | 160 | 200 |
| far (Full) | 240 | 240 | 240 |

- Laptop from above 112: the window's 80 units (PERF.86) plus two cells, so the wood does not end on the window's own line.
- Through the eyes 96 and 160: the window builds 80 units there (EYES_REACH); the band goes one cell past it on the
  laptop. Full keeps its reach.
- A layer is a 32-unit cell (FillerPose.LAYER_CELL), and Godot measures a range to the layer's box centre, so a layer's
  range is the reach plus the cell's half diagonal (MapFiller.LAYER_EXTENT): nothing inside the reach goes.
- Before, a chunk (128 units) was built whole when its middle stood within the reach plus 96 units, so trees stood up to
  about 190 units past the stated reach; now they end at the reach on every preset (Full too: its far edge is the stated
  240, a small change in look at the band's far rim).

## Acceptance

- Laptop preset in a wood (Mirkwood 8778, Fangorn 20326): primitives and draws lower than before in third and first
  person; nothing near the character vanishes when zooming out (sizes 21, 35, 52).
- Balanced and Full from above look as before; through the eyes Balanced's band ends sooner.

## Validation

tests/graphics_settings_smoke.gd check_follow() (a band layer's range follows the zoom, tightens through the eyes, the
laptop's reach under Full's), tests/forest_filler_smoke.gd (no band layer without its reach, no chunk past it),
tests/test_fact_owners.py (band.reach forbids a "reach" number in the filler's files). The probe
(tools/hlod_study_probe.gd, --props=near, rooms 8778 and 117089, with and without --fps) before and after.

## Decisions and evidence

- The reach is keyed by the small-prop detail word, as DrawReach's other rows (PIXELS, LOD_PIXELS): no new dialog row;
  the Laptop and Minimum presets share "near".
- The chunk size (8 cells) is unchanged: the layers inside it are already 32-unit cells, which is what the range cuts.
- Not done: SideDraw.REACH, CoverPlan.DETAIL's reaches, PlaceCover's and PlaceParticles' are still numbers outside
  DrawReach (the census above).

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10
Commit: branch perf/laptop-reach
Implemented: DrawReach.band_reach()/band()/in_eyes()/range_of(), follow() takes the eyes flag (MapLighting.frame());
MapFiller reads the reach there and lays the range on every layer; facts row band.reach
Renamed by PERF.43 (branch perf/far-ring): band.reach is the facts row far.reach, `band_reach()` is
`DrawReach.far_reach()`, `DrawReach.band()` is `DrawReach.ring()`; the names above are history.
Validation: graphics_settings_smoke, window_reach_smoke, scripts_compile_smoke, architecture_smoke passed on the working
tree 2026-12-10. OWED (the coordinator stopped all Godot runs for the landing package): forest_filler_smoke with its new
checks, filler_dial_smoke, block_batch_smoke, far_tree_smoke, horizon_smoke; the probe before and after
Next action: run the owed smokes, then the probe on the laptop
Blockers / unverified: the look of the band's edge at 112 units on the laptop preset at the farthest zoom is not seen
