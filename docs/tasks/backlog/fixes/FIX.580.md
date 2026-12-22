---
id: "FIX.580"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.580 — After leaving an instance the land draws its full unbaked shader until the bake is ready: 88 % of the GPU frame, ~20 s at 2 fps

Area: land / world terrain (`src/runtime/world/world_terrain.gd`, `land_bake.gd`, `src/runtime/world/shaders/` land shaders)
Depends on: FIX.573 (land bake warm-up), FIX.572 (cover tables in a texture)

## Goal and scope

The user, 2026-11-20: "When i walk out of blue mountains, it takes like 20 seconds to get from 2 fps back to actually
20." A RenderDoc capture of that stretch (frame 2402, laptop, Mobile): ONE pipeline, the land, takes 382 of 435 ms of
GPU time (88 %): 7 land tiles (59,904 indices each) 276 ms and one large land mesh (230,400 indices) 106 ms. In a
frame where the land is baked (Fangorn, frame 12439) the same 7 tiles take 3.5 ms (2 %) under another pipeline. So
until the land bake is ready, every land pixel runs the full cover shader (cover_ground / road_surface with the
FIX.572 table fetches); the game log of the same run shows 27 s of long frames after the exit (frames 2329-2528:
first ~11 s kit loads/meshes and disk, then ~16 s GPU-bound).

Make the land cheap from the first frame after leaving an instance: e.g. keep the bake alive across an instance visit,
bake the land around the exit while still inside, or draw a cheap stand-in (the bake's low level, a flat cover
colour) until the bake is there, never the full shader over the whole view.

## Acceptance

- Laptop: walking out of the Blue Mountains (and any instance), no stretch of frames with the land over 30 % of the GPU
  frame; the frame rate back to its normal level within 3 s.

## Validation

A RenderDoc capture right after the exit (rdoc/gpu_by_shader_fast.py), or the frame log with INDEMMA_FRAME_DETAIL=1
(gpu ms) over the exit, before and after.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20/rdoc/frame2402_*.tsv` and `frame12439_*.tsv`; the user's game
log of 2026-11-20 20:12 (frames 2329-2528). The full shader's own cost (incl. FIX.572's texelFetch tables) matters
here: shrinking it also helps, but the main fix is never to draw it over the whole view.

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: find when the land draws the unbaked variant after an instance exit and why the bake is not ready
Blockers / unverified: the two other captures of the stretch (2530, Bree 3404) hang the GPU on replay

## Track C triage 2026-12-11

54c1ad001d places the land from levels alone, the full land shader is gone; LandBake passes 0e2824328b; a picture of the land is left.

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: 54c1ad001d land placed from levels alone, full land shader gone; LandBake passes 0e2824328b.
