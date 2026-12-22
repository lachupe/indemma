---
id: "FEAT.298"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FEAT.298 — Distance dial: ground cover by rank and a finer near ground layer

Type: task
Area: land cover
Depends on: FEAT.294 (the dial's value and curves); the land cover branches (feat/cover-look, cover-stage, cover-detail,
cover-radial) landed
Owner: the land cover track (session "Land and skins")
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16, on the ground: "the idea would be the same, it reacts on the distance, probably with the props that
belong to it. More crops, more thickets when zoomed in. Size adjusted. They are also area objects, just always take a room
and a bit outside."

Spec: [distance-dial/spec.md](../../distance-dial/spec.md). The piece-by-piece answer of the land cover track is
[ground-cover-pieces.md](../../distance-dial/ground-cover-pieces.md): which pieces thin and shrink, which only shrink,
which never change, and the mechanism. Follow it.

Two steps:
1. **A finer near ground layer** (agreed with the user, may start before FEAT.294): a third, finer scale of the ground
   textures (about 0.8 units) or a detail-normal tile, near the camera only, faded by pixel size (not by the dial), behind
   a quality flag, in `ground_surface.gdshaderinc`. Reason: beside small pieces the ground reads soft
   (`img/combe-low-near-size01.jpg`).
2. **Standing pieces on the dial:** plan each chunk once at the finest level, a rank per instance in INSTANCE_CUSTOM,
   `cover_clutter.gdshader` chooses size and visible ranks from the SAME value as FEAT.294 (distance from the figure plus
   zoom; today the shader shrinks by camera distance). `LAND_DETAIL_SCALE` stays the one size setting; the dial
   multiplies it.

Fixed, never on the dial: patch masks, furrow and row spacing and direction, field edges, the room-centre blend,
clearances (2.5 units round a room's middle, paths, water, slopes), the texture tiling.

Active area (FEAT.303): when the shared `ActiveArea` exists, the land cover track replaces `CLEAR_MIDDLE` in `cover_plan.gd`
with a call to it (the disc round the stand point plus the ways). Inside it: models and anything taller than about 0.3
units are dropped; low tufts, stubble and small stones stay, thinned; the ground keeps its cover.

## Acceptance

- Rule: the dial's value used by the cover shader equals FEAT.294's at the same point (one definition, no second curve
  file).
- Rule: the CPU twin in `cover_plan.gd` still equals the shader for the patch masks; no distance term on one side only.
- Rule: counted pieces (stumps, fallen trees, "few" accents) show the same count at every t.
- Sheaf stooks and haycocks are not counted pieces: they shrink and their number may grow with distance, on a much
  flatter count curve than trees (the user, 2026-11-16: "may also change in numbers, just not as much as forests").
- Rule: a vine row has no gap at any t.
- By eye: a crop field near the figure shows stalks on its ridges; the same field six rooms away shows the rows as lines
  with no swimming when walking toward it; the ground near the camera is crisp with the finer layer on.

## Validation

- The rule tests; a frame sequence walking toward a crop field and a heather patch; frame time with the finer layer on
  and off on the laptop preset.
- `tools/preview_bake.sh` only if the bake's cover output changes; `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- Never re-plan per frame (about 1.6 ms per cell on a worker; chunks are cached by focus).
- The near-tier budgets (12k clumps, 220 models per view) are counts per view: more ranks far away needs new numbers,
  set in FEAT.300.

## Handoff / resume

Updated: 2026-11-17 CET
Branch: feat/cover-dial
Implemented (step 1, the finer near ground layer):
- `ground_surface.gdshaderinc`: `gs_near_share()` / `gs_near_detail()`, a third, finest scale (GS_TILE_NEAR 0.8 units) of one
  ground layer (GS_WORN, a detail tile: thin grass, moss and earth), hex-tiled as the others, as a grey grain on the colour
  (GS_NEAR_GRAIN 0.32) and a fine relief on the normal (GS_NEAR_BUMP 0.4). Fades by the pixel's size (0.015-0.075 units, a
  quarter of the 3.2 scale's 0.06-0.3: the same texels a pixel, no shimmer) and the camera's distance (24-34 units); never
  by the dial. Not on water.
- `world_terrain.gdshader`: applied live in the shared tail (`#ifndef LAND_BAKE`), so it shows over the baked land too
  (LandBake: ring 0 is drawn from 0.03-0.06-unit texels in every preset, which no bake-side layer could sharpen). Forward+
  and Mobile only (GROUND_SURFACE); Compatibility has stubs.
- Quality flag: Graphics > Fine ground (`GraphicsSettings.GROUND_FINE_KEY` "ground_fine", bool, default on), a preset row
  `fine`: Laptop off, Balanced and Full on; a file without the row still reads as its preset. WorldTerrain hands it to the
  rings' shader (`ground_fine_on`) the frame it changes.
- Cost: 6 texture reads (3 colour, 3 normal, by gradient) plus the hex hashes per pixel within about 34 units, none
  elsewhere (dynamic branch). The live ground point takes about 18-40 reads; the sampled ring 0 about 10, so near the camera
  on the laptop preset it would be up to about +60 % of ring 0's reads. ThinkPad estimate if switched on: about 0.5-1 ms at
  1280x800 x 0.67 (half the screen near ground); off in its preset, so 0 there. Not measured (no frame timing run).
- Tests: graphics_settings_smoke (presets with `fine`, the dialog's row, Custom after a change); shader_compile_smoke
  headless, Forward+ and Compatibility (xvfb) green, the LandBake variants included.

Step 2 (cover pieces on the dial): NOT started. Blocked on one dial: the coordinator's rule (2026-11-17) is that
`cover_clutter.gdshader` uses `dial_scale()` through an include, never a copy. `palette.gdshaderinc` cannot be included
there: it defines `vertex()` at file scope (the clutter shader has its own), plus seven material uniforms, varyings and the
snow, grain and sight code. Missing: a small shared include (e.g. `distance_dial.gdshaderinc`) holding the five global
uniforms (`focus_point`, `dial_zoom`, `dial_reach`, `dial_grow`, `dial_window`) and `dial_scale()`, included by
`palette.gdshaderinc`; the scale session owns that split. After it: ranks in INSTANCE_CUSTOM in CoverPlan/CoverClutter, the
classes of ground-cover-pieces.md, ActiveArea (`bake/rooms/active_area.gd`) in place of CLEAR_MIDDLE, new TOTALS.
Next action: step 2 once the dial include is on main.
Blockers / unverified: the look of step 1 by eye (no capture: a package was running); the frame time on the ThinkPad.
