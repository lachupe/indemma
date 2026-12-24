---
id: "FEAT.86"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
legacy_id: "FEAT.86"
owner: "Mapedits"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "b640b521-18a6-4f2c-bab7-45aeef48daa3"]
stage: "in-progress"
branch: "fix/me-85-snow-high-tops"
worktree: "mume3d-take-ticket"
stage_note: "The snow work is on fix/me-85-snow-high-tops, handed over for the next bake with BAKE.186"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "fix/me-85-snow-high-tops", "started": "2026-12-24T09:54:44Z"}
---

# FEAT.86 — Mountain surface tuning: snow on mid hills, strata, horizon relief, far noise
## Goal and scope

The tuning the mountain-surface POC left (branch `poc/mountain-surface`, session mume-00; integrated on
`terrain/mountain-surface`, 2026-10-22). Owned paths: `src/shared/world/shaders/mountain_surface.gdshaderinc`,
`src/runtime/world/shaders/horizon_relief.gdshader`, the mountain part of `src/runtime/world/shaders/world_terrain.gdshader`
(and `land_paint.gdshaderinc`'s `mountain_says`). The pictures are the store's `mountain` pack
(`assets/mountain/README.md`); `MUME_MOUNTAIN_SURFACE=off` draws the old look to compare.

1. **Snow overshoots on some mid-height hills**: the mountain land's snow line (`MS_SNOW_DROP` below `snow_line`,
   `mountain_snow_share()`) whitens hills that are only middling high. The line should follow the height the
   mountains' rooms read as snowy, not every mountain-country hill.
2. **Strata only above about 48 degrees**: `ms_strata()` shows its bands on cliffs only (it drew contour rings on the
   pass's steep hillsides, captures of 2026-10-21). Find a way to show bedding on the 30-48 degree rock faces too
   without rings seen from above (e.g. fade by the view angle or by the slope's direction against the dip).
3. **horizon_relief not visually checked**: the distant ranges' new mountain treatment (`relief_mountain()` in
   `horizon_relief.gdshader`) was never looked at in a capture. Check it beside the near land at the window's edge
   (colour, snow, strata matching), off screen, Forward+ and Compatibility.
4. **land_height_far's noise is dead once detail_baked lands**: `land_height_far()`'s own swells and crests
   (`detail`) feed the mountain surface's heights for the strata and the snow outside the near window; when the
   height field's baked detail (`detail_baked`, docs/tasks/archive/height-field) replaces that noise, the surface's strata,
   snow and curvature must read the baked heights, and the noise path goes.
5. **Snow edges**: the snow cover's edge wanders into the rock and never follows a cell line; snow only on the high tops (MAPEDIT.85).

## Acceptance

- Mid hills of mountain country below the snow rooms keep no snow cap; the high ranges keep theirs.
- Rock faces between about 30 and 48 degrees show bedding without contour rings in the play and wide views.
- The horizon's ranges match the near land's rock, snow and green foot at the window's edge (captures).
- After detail_baked: no mountain-surface input reads `land_height_far()`'s noise.
- Compatibility keeps the old rock and snow (the surface is `#if CURRENT_RENDERER != RENDERER_COMPATIBILITY`) and
  compiles without errors.

## Validation

`tools/quick_gate.sh terrain_smoke map_areas_smoke`; off-screen captures (Xvfb, NVIDIA, `tools/render_capture_set.sh`
or `tools/world_capture.gd`) of the Redhorn Pass (15164, 15266) and a mid-height hill, with and without
`MUME_MOUNTAIN_SURFACE=off`, when the user asks for pictures; `tools/frame_cost_probe.gd` before and after.

## Decisions and evidence

- The user, 2026-10-22: the four textures go into indemma-store as the `mountain` pack, not git. The user checks
  licensing (ambientCG, CC0, recorded in `data/asset-provenance.json`).
- POC notes: `docs/tasks/terrain-textures/PLAN.md`, `docs/tasks/terrain-textures/SHADER-DESIGN.md`.
- 2026-10-22, round 4 (branch terrain/surface-r4; the user: "FEAT.86 - yes" and "Anything that would make mountains around
  the trails more spikey? Add more rocky feelings?"). Shader side only (mountain_surface.gdshaderinc, horizon_relief.gdshader).
  - Item 1: the snow line on mountain land is the palette's snow_line, no 22-unit drop; a point's own lie (north face,
    flat, hollow, sharp ridge) moves it by at most MS_SNOW_LIE_MOST (16) and the land's noise by about 15. The old sum
    (drop 22, flat 18, hollow 30, north 14, noise 25) whitened hills 60-110 units below the line. Well above the line the
    snow holds on steeper ground (the high ranges keep their caps). Measured on the map (height.bin at the rooms):
    MOUNTAINS rooms stand at 11..117 (10th..90th percentile), so no room's own ground reaches the line; the room snow
    MUME reports stays GroundCover's (world_terrain's cover_land), unchanged.
  - Item 2: whole strata only past about 58 degrees (fine bands past about 70: from 48 they packed into a wood grain of
    rings round the pass's steep hills seen from above); 30-58 degree faces take broken bedding lines in outcrop
    patches only, no band shade (a first try with ledges drew a fingerprint of rings in pass-close).
  - Item 3: in the world the far ranges are the land itself (HorizonView.ranges is off when the rooms stand on the land,
    startup_watch.gd), drawn by the same surface; horizon_relief draws only in an instance's round view (InstanceSurround),
    e.g. Ered Luin from the Roof of Elostirion (114537). There it now takes the land's rock and snow tones, the north-face
    snow shade and strata 10-24 units by region on the steep faces only. Its green foot was already near the land's grass.
  - Item 4: nothing to remove in these files: the surface reads land_height() only, and with detail_baked
    (WorldSurface.bind() sets `detail` 0) land_height_far() adds no noise. The noise path itself is in
    world_terrain.gdshader and LandHeight (not this round's files): it can go once no unbaked world is loaded.
  - The stretched stripes on the cliffs (round 3's door-8227-west): the triplanar weights and the slope came from
    slope_normal, the smooth field's, while ring 0's cut faces and the let-down shelves beside them stand otherwise; a
    face took the picture laid from above (and `ground`, which leaves the let-down out, did not change down it), a shelf
    one laid from the side. ms_facing(): the triangle's own facing (screen-space derivatives of world_at) where it differs
    by more than about 25 degrees from the smooth normal, within ring 0's pixel size; a face is laid at world_at's height.
  - Rocky ground: outcrops through the grass and scree of mountain land's middling slopes, crevice and gully shade,
    ridged-noise cracks, scree fans in the hollows below steep ground, boulders with contact shadows in clusters.
  - Captures (SCRATCH/surface-r4/{before,after}, Forward+ NVIDIA Xvfb; horizon: after-horizon, before-elo); frame cost
    (frame_cost_probe, rooms 15158 and 8227, zoom 160, 1920x1080): land's GPU share 10.2 -> 7.9 ms and 6.9 -> 7.9 ms,
    base GPU 12.4 -> 12.5 and 10.7 -> 11.7 ms, within the run's own spread (9.8..15.3): no cost measurable over noise.
  - Not done here (other owners' files): the room grounds blended over a cut face (world_terrain's rooms-not-built blend)
    and the plate paint (land_paint's floor_ground at 35 % on rock) still use xz noise there.
- 2026-10-22, round 4b (the user: "yes" to bringing snow back on the high range; valley-range had lost nearly all of
  it): the line comes down by up to MS_RANGE_DROP (45) where the land stands 55-100 units over its local valley floor
  (ms_valley_floor(): the lowest of height.bin on two rings about 6 and 14 cells out, a third towards their mean) and
  over rock_line; there gullies hold snow far steeper (couloirs) and the steep rock keeps patches on noise ledges. The
  global snow_line is unchanged; the mid hills stay bare (hill-a). Captures SCRATCH/surface-r4/after2. The tallest
  cone's 60-degree flanks over the pass stay mostly bare below its cap.

## Handoff / resume

Updated: 2026-10-22
Commit: terrain/surface-r4 (round 4, see the decisions)
Implemented: items 1-3, item 4 checked (no noise read), the cliff stripes, the rocky ground
Validation: off-screen captures before/after; Compatibility compiles (gl_compatibility capture, no shader errors);
frame_cost_probe; quick_gate terrain_smoke horizon_smoke shader_compile_smoke
Next action: the user looks at the captures; tune outcrop density and the snow caps by eye
Blockers / unverified: horizon_relief seen only from the Roof of Elostirion; boulders read only in close views
Proposed TODO / changelog text: FEAT.86 round 4: mountain snow only on the high ranges, strata without rings, cliff
stripes fixed, rockier mountain ground (outcrops, cracks, scree fans, boulders), distant ranges in the land's tones.

## Map-edit package 2026-12-21

MAPEDIT.85 is covered here. Its acceptance: "Snow only on the high tops (less area), with soft, wandering edges that blend into rock, never along a cell line."

Capture lines: `m85:15161:orbit:30:0.9:160`
