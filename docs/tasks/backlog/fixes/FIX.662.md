---
id: "FIX.662"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/ground"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.662 — A miniature's ground covers its bounding box: empty cells show a wall-less slab
## Goal and scope

Batch D job D2 (storage/packages/batch-d-plan.md; FIX.653's slab = FEAT.216 point 2; FEAT.360 class (d) `plate_no_room`). A miniature's
ground is owned per cell, not per bounding box. A miniature with a ground of its own (a cellar: LayoutLand.miniature_on_land() false) laid a
flat plate over its whole footprint box (LocalSpaceRoot.build_ground()) and the land was cut over the box (GroundDiscovery.foot_rule()), so a
box cell no room takes was a slab with no walls: A Musty Old Room's south-west corner (344, -85), beside the bedroom 6168 (FIX.653).

Links: FIX.653 (the reported slab), FEAT.216 point 2 (no plate under a miniature), FEAT.360 class (d).

## Acceptance

- `tools/place_walls_census.py --miniatures` class (d) `plate_no_room` = 0 (was 11 in 4 spaces: alley, between-the-gates, a-steep-slope,
  a-musty-old-room).
- A rule test of an L-shaped house with a cellar and an empty corner cell.
- Pictures of 6164, 6165, 6168 (wide) and one other of the four spaces: the empty cell is the world's land, no slab, nothing torn at the seam.

## Validation

Python rule tests (tests/test_bake_spaces.py, tests/test_place_walls.py), tests/miniature_ground_smoke.gd's synthetic part, the census on a
scratch bake answer, off-screen captures, tools/quick_gate.sh.

## Decisions and evidence

- Batch D decision 4 (decided by Fable, 2026-11-26): a cellar miniature keeps a plate, only under its rooms' cells; removing it waits for FIX.366.
- One shared function, LayoutLand.ground_cells(layout, space, cells) (pure core cells_taken(), rects from room_rects(): every member on any
  storey, nested spaces' realised rooms too): the cells of the footprint its rooms take. Read by LocalSpaceRoot.build_ground() (the plate),
  GroundDiscovery.spaces_index()/foot_rule() (the land's cut and paint: per cell, not the box), GroundEdges.lays_ground()/owner()/
  land_sides_of()/foot_across() (who lays a cell's ground), and exported by tools/found_gd/steps/bake_answer.gd as each miniature's `room_cells` and
  `own_ground` (schema optional keys). The bake (bake/spaces.py land_cells(), world_bake `land_cells`, surface_outputs.owned_cells()) owns
  every other footprint cell as the land's; the census reads `room_cells`/`own_ground` for the plate's cells.
- Census before 11 in 4; on a scratch answer of this branch (found bake-input --out) 0. Of the four only a-musty-old-room has its own ground
  (the other three stand on the land: the old proxy counted floor_by `cells`); the GDScript room cells agree with the census's realised rects
  on all 71 miniatures with a footprint (11 land cells in all).
- The owned mask (empty cells owned by the surface) takes effect at the landing bake (found refresh + surface); the client part (no plate,
  no cut at the empty cell) needs no bake.

## Handoff / resume

Updated: 2026-11-26 (Europe)
Commit: see the branch fix/batch-d
Implemented: per-cell miniature ground (above).
Validation: rule tests pass; census class (d) 0 on the scratch answer; captures storage/tmp/preview-mume3d-batchd/capture (6164, 6165, 6168,
7806 wide/far/play): the south-west corner of the house is field land, no slab, the house's plinth meets it with no hole; alley unchanged.
Next action: land with batch D (needs the found refresh: bake_answer.gd and src/shared/map changed).
Blockers / unverified: the surface mask change seen only in the rule test until the landing bake.

Capture rooms: 6168 6165 6164
