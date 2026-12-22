---
id: "FIX.1099"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f8a22a00e044 2026-12-12"
closed: "2026-12-16"
---

# FIX.1099 — Land cuts over the shader's 16: 32 cuts on a play walk, nearest dropped 3 km away (FIX.879 back)
## Goal and scope

Every land cut is drawn, however many the map and the window hold; no cut is dropped and no warning. Owned:
src/runtime/world/land_cut_grid.gd, src/runtime/world/land_window.gd, WorldTerrain.cuts_for_shader()/push_cuts(), land_finish.gdshaderinc in_land_cut(),
tests/land_holes_smoke.gd.

Fact and owner: way.land_hole (WorldTerrain.set_cuts), unchanged; new: land.window (LandWindow.compose), the layout of the
land's window texture.

## Acceptance

- No fixed count of cuts anywhere: the shader reads the cuts from the land window texture (a bucket grid, then the cuts).
- test_shader_inputs at its limit, not raised: no land shader over 16 texture inputs.
- The ground looks the same: the window's detail texels equal the old R8 mask's exactly.
- A fragment tests only the cuts of its own 128 m bucket.
- The shader compiles on Forward+, Mobile and Compatibility.

## Validation

land_holes_smoke (201 cuts, each found where it stands; a cut wider than a bucket found in each); shader_compile_smoke
on all three renderers; door_ways_down_smoke (12926's way down cut); quick_gate.

## Decisions and evidence

Cause: the shader held the cuts in a fixed uniform array of 16 (land_cuts[16]), while the land hands it every partial
plate cut of the whole map (land_inputs.plate_cuts, 32 now) plus the window's way holes. FIX.879 made the overflow said
(the warning) and kept the 16 nearest; the map's data then passed the count again. Fix: the count limit is removed,
not raised. LandCutGrid buckets the cuts (world xz, 128 m) into an RGF grid image (first entry, how many) and an RGBAF
entry image (rect, then its rounding); WorldTerrain pushes both as textures with the grid's box; in_land_cut() reads
its bucket's span only. The focus no longer orders the cuts, so a push follows only a change of the cuts or the
land's frame. MOST_CUTS, cuts_dropped() and the warning are deleted.

The Coordinator's call, 2026-12-12: "take A, no Fable. One texture for the cut grid and entries; free the Mobile slot by
packing detail_mask into a channel of an existing window-sized texture of the same cells (one owner of that texture's
layout, a facts row). Condition: no visible change to the ground ... and test_shader_inputs stays at its limit, not
raised." Why A: two new samplers put world_terrain_sampled(_lit) at 17-18 inputs (Mobile was at 16). No existing texture
covers the detail cells (the sight mask follows the seen rooms, the near window has 8 texels a cell and its own
recentring, the room mask is the whole map), so the detail mask's own R8 texture became the window texture: one FORMAT_RF
image, the detail mask in its top rows, the cut grid below (LandWindow, facts row land.window). The texture count is
back where it was. Equality: land_holes_smoke compares every detail texel with the R8 mask's and every cut float.

## Handoff / resume

Updated: 2026-12-12 CET
Commit: fix/land-cuts-1099
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the land window texture (detail mask + cut grid); the 16 uniform cut slots and the detail mask's own texture deleted.
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: land.
Blockers / unverified: the look on a play walk past many plates waits for the package bake.

## Seen 2026-12-12 (the user, playing main ca67ec5aba)

    WARNING: WorldTerrain: 32 land cuts, the shader holds 16: the 16 farthest (nearest dropped 3039 m from the focus) drawn uncut
    at cuts_for_shader (world_terrain.gd:542) <- push_cuts <- set_cuts <- show_owned <- update_mask_now <- update_mask <- prepare_mask <- process_frame_work

FIX.879 (done) covered this limit; the count now passes it again.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
