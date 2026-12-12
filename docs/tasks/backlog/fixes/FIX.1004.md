---
id: "FIX.1004"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "09135b5cd035 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1004 — The land bake is never told when the detail mask changes
## Goal and scope

`GroundTextures.update_detail()` (`src/runtime/world/ground_textures.gd`) remakes the detail mask (FIX.22: which rooms
round the character are built in detail) whenever its key changes, and the key holds the detail box's centre, so it
changes on almost every step. The land bake's producer reads that mask: the rooms loop of
`src/runtime/world/shaders/world_terrain.gdshader` asks `cell_built()` (through `built_in_detail()`) whether a room
beside a point is built in detail, and a room built in detail lends its ground only to a room the land draws beside it.
Nothing calls `WorldTerrain.land_changed()` or `land_changed_in()` when the detail mask changes, so `LandBake` keeps
the tiles it drew with the old mask.

What the player would see: near the edge of the rooms built in detail, the ground a room lends to the land beside it
stays as it was when that tile was drawn (a room's ground colour reaching into the land where it should not, or
missing where it should), until some other change of the land requeues the tile. It moves with the character, so it
shows as a seam of wrong ground colour round the detail box that lags behind the walk.

Change: `update_detail()` knows the old and the new detail mask; announce the cells whose built-in-detail state
changed (their bounding rectangle, or the old and new boxes' rectangles where that is simpler and still small) through
`WorldTerrain.land_changed_in()`, PERF.61's path, so only the units those cells reach are drawn again. Not a full
`land_changed()`: that would refill the whole land on every step.

Depends on: PERF.61 landing first (`land_changed_in()` and `LandBake.changed_in()` exist only on its branch).

Fact and owner: none new (the land bake's inputs; `GroundTextures.update_detail()` owns the detail mask).

## Acceptance

- A step that changes which rooms are built in detail requeues the bake's units round the cells whose state changed,
  and no others (a rule test on the function that turns the old and new detail mask into changed cells).
- A step that changes no room's built state requeues nothing.
- In a GPU run with the land bake on, the ground beside the rooms built in detail matches the live shader's after a
  walk (no lagging seam at the detail box's edge).

## Validation

The rule test of the changed-cells function; `tools/quick_gate.sh` on the test machine; one GPU tour leg with the land
bake on (`tools/perf_tour.sh --mode=gpu --preset=full`), its TOUR_LAND line's requeued count beside PERF.61's numbers.
NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Found 2026-12-08 while building PERF.61 (the region requeue): checking which land inputs the bake reads and who
  announces their changes. The sight mask (`update_sight()`) is also never announced, but the bake's colour, bump and
  cover passes never read its result (only the vertex stage's `footprint_sunk()` does), so it is not a visible fault;
  the detail mask is, through `cell_built()` in the rooms loop.
- Filed on the land build coordinator's word, 2026-12-08.

## Handoff / resume

Updated: 2026-12-08
Commit: ticket only
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: after PERF.61 lands, announce the detail mask's changed cells through land_changed_in()
Blockers / unverified: PERF.61 landing first; the seam is inferred from the shader and not yet seen in a picture

### Slice 1 (2026-12-09, branch `fix/1004-detail-mask-requeue`, cut from main after PERF.61 and PERF.15)

Implemented: `GroundTextures.detail_changed()` bounds the mask texels whose built state differs between the old and
the new detail mask (a texel outside a mask's box counts as not built, so a moved box announces only real changes);
`detail_cells()` turns them into cells; `update_detail()` hands that one rectangle to `WorldTerrain.land_changed_in()`
when it has area. A step that changes no room's built state announces nothing.
Touches only `src/runtime/world/ground_textures.gd` and tests; not `world_terrain.gd`, not the land shaders.
Validation: `tests/detail_changed_smoke.gd` (300 made-up masks and moves against a texel-by-texel comparison; an
unchanged mask is quiet; the first mask; texels to cells); `tools/quick_gate.sh`.
Blockers / unverified: the GPU tour leg of the acceptance was not run (the user, 2026-12-09: no long measure runs
today); the seam is still inferred from the shader, not seen in a picture.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (09135b5cd0 2026-12-09 The land bake hears when the detail mask changes); not re-verified by picture.
