# HLOD, visibility ranges and mesh LOD: study (2026-11-27)

A study only: no game code changed. Question: how much memory and frame time can Godot's visibility ranges (HLOD:
`visibility_range_*`, `visibility_parent`) and automatic mesh LOD (import levels, `lod_bias`) win in Indemma, and in
which order to do it. Tickets: PERF.40-PERF.44 (below). Programme page: PERF.34; yardstick: PERF.1.

## How it was measured

`tools/hlod_study_probe.gd` (on the study branch): `frame_cost_probe.gd`'s rows and census, plus one memory line
(RSS, the renderer's video, texture and buffer memory, static memory, nodes, objects) and, per class, the triangles in
the instances drawn within 60 / 120 / 250 units of the camera and beyond, and how many nodes already have a range end,
a range begin, a visibility parent, or meshes with levels. Off screen on the ThinkPad (Intel Arc iGPU, Mobile,
1920x1080, cage), main at b27b387b8, the project's default graphics (props `normal`, shadows on). arch was full that
evening (four to five Godots, 2-6 GB free), so its rows are still to take (PERF.40's first step).

Three views at two places: the Old East Road at Bree (117089, the tour's heaviest town view) and Fangorn Forest
(20326, the heaviest wood): the play view (camera size 21), the wheel's farthest view (size 52, "map view") and
first person (eye view). Raw logs: `storage/tmp/hlod-study/{play,zoom,fps}/godot.log` on the ThinkPad (machine-local).

**Caution on GPU ms.** The iGPU's times were noisy (the base row 90 then 39 ms at Bree in one run) and Fangorn's
were pathological (~550 ms a frame). Hiding the land alone took Fangorn from 559 to 99 ms: the land's shader on that
GPU, not geometry (PERF.15's subject). Use primitives and draw calls below as the geometry signal; GPU ms only where a
row moves far beyond the noise.

## What we found

### Memory: geometry is not where it is

| View | RSS | video | of it textures | of it mesh buffers | static (CPU) | nodes | objects |
|---|---|---|---|---|---|---|---|
| Bree, play | (not read) | 909 MB | 702 MB | 88 MB | 2,179 MB | 10,960 | 29,097 |
| Bree, map view | 4,657 MB | 990 MB | 784 MB | 103 MB | 2,194 MB | 12,092 | 31,270 |
| Fangorn, play | (not read) | 1,017 MB | 774 MB | 122 MB | 2,392 MB | 22,299 | 49,804 |
| Fangorn, map view | 5,659 MB | 994 MB | 765 MB | 115 MB | 2,410 MB | 24,265 | 52,494 |
| Bree, eye view | 6,504 MB | 1,022 MB | 797 MB | 107 MB | 2,201 MB | 12,553 | 31,986 |
| Fangorn, eye view | 7,190 MB | 1,019 MB | 778 MB | 120 MB | 2,409 MB | 24,375 | 52,483 |

(RSS grows from run to run inside one process as the frame cache fills; the eye-view run came last.)

- All mesh buffers together are **0.09-0.12 GB**. Mesh LOD levels add index data only (at most about as much again
  as the base indices), so mesh LOD costs or saves a few tens of MB at most. Textures are 0.7-0.8 GB (PERF.21).
- A built room costs ~1.1 MB, 91 % of it CPU-side nodes and objects (`MemoryBudget.ROOM_BYTES`, measured 2026-10-01).
  The window builds up to 289 rooms (~320 MB) and the frame cache keeps more up to its budget (8 GB ceiling).
- So **visibility ranges and mesh LOD do not lower memory.** HLOD lowers memory only where a stand-in REPLACES built
  detail: a far ring of the window drawn as stand-ins instead of built rooms, or rooms at rest kept as stand-ins
  only. That is the memory lever in this study (PERF.43), together with PERF.2 (the cache budget) and PERF.20 (nodes).

### Frame: shadows and the far ring

Drawn primitives (after the engine's culling and levels) and the instances' own triangles:

| View | tris in visible instances | drawn prims | of it shadow | draw calls | sun shadow off |
|---|---|---|---|---|---|
| Bree, play | 2.40 M | 0.22 M | 0.13 M | 298 | - |
| Bree, map view | 2.40 M | 0.97 M | 0.66 M | 1,022 | 0.31 M prims, 574 draws |
| Fangorn, play | 121 M | 2.80 M | 1.86 M | 1,056 | - |
| Fangorn, map view | 121 M | 7.27 M | 4.87 M | 2,549 | 2.40 M prims, 1,209 draws |
| Bree, eye view | 1.42 M | 0.53 M | 0.22 M | 976 | 0.31 M prims, 835 draws |
| Fangorn, eye view | 121 M | 9.41 M | 3.81 M | 2,250 | 5.60 M prims, 1,591 draws |

- **Mesh LOD already works hard:** Fangorn's instances hold 121 M triangles (the forest band 82 M, room trees 28.5 M)
  and 2.8-7.3 M primitives are drawn. Levels come from the import (`meshes/generate_lods=true` on every model) and,
  where the kits copy meshes (which drops the import's levels), from `FarLevels` at run time (FEAT.314) and `FarTree`.
- **But coverage is partial:** props with levels: 584 of 2,601 nodes at Bree, 527 of 994 in Fangorn; scatter 1,094
  of 1,966. Under `FarLevels.TRIANGLES_LEAST` (200) nothing is made, and the importer stops early on Meshy's open meshes.
- **Shadows are two thirds of all drawn primitives** in every view, and the sun's shadow off cuts the map view's
  primitives by 3x and its draw calls by half. Far casters are the cheapest large win: a shadow is not readable at 100
  units. Most far casters are props (Bree: 912 casting nodes, 1.73 M caster triangles) and trees and the band.
- **The far ring holds most of the triangles.** Bree map view: 1.9 M of 2.4 M are 60+ units from the camera; Fangorn
  map view: 117 M of 121 M. Ranges already exist on 1,646 of 2,601 props at Bree (PropDetail's small pieces, 45/70/110)
  but on 197 of 994 in Fangorn, none of the 521 tree batches and none of the 757 band chunks.
- **Eye view (first person) is the heaviest view.** Fangorn draws 9.4 M primitives, 5.58 M of them in view; hiding the
  forest band alone drops the view's primitives to 1.74 M (band: 3.8 M in view, 1.4 M shadow). The band lost its
  ranges in FIX.552 because of the third-person zoom, but in first person the camera IS the body: a range on the band's
  chunks is safe there and is the single largest geometry win measured (PERF.41 sets ranges per camera mode). At Bree
  in first person, hiding the props takes draws 976 -> 381 and the frame's wall time 103 -> 22 ms (CPU and GPU both
  lower; the iGPU's noise is large, to confirm on arch).
- **What hiding a class gives** (map view, primitives): Bree props 0.97 -> 0.21 M (draws 1,022 -> 413); Fangorn trees
  7.27 -> 3.68 M, props -> 5.81 M, band -> 6.07 M, scatter: draws 2,549 -> 1,463. No visibility parent is used anywhere:
  there is no HLOD today.

### Two levels exist already

The game is a two-level system already: the window builds rooms in detail within 8 cells (128 units) of the body (5 in
first person), and level 0 (`MapHorizon`: every room as one unshaded MultiMesh instance, plus the land) draws the rest.
Spaces seen from outside are already symbols (`TownModel`, `PortalIcon`). So HLOD here is not "a far version of the
world" but **a middle ring inside the window**: what stands 60-130 units away is built at full detail today.

### The trap: ranges are measured from the camera

A visibility range is the camera's distance, and the third-person camera's distance grows with the zoom (21 -> 52 and
more). FIX.552 took the ranges off the forest band for this reason: whole chunks vanished as the camera drew back. Any
range rule must therefore follow the zoom: the ranges are set from `distance to the body + the camera's offset`, and
re-set when the zoom settles (a few hundred nodes, a rare event), or keyed in rooms around the body as the window
already is.

## Fading (visibility_range_fade_mode)

- `DISABLED` (with a margin as hysteresis): a pop, no extra cost. Right for things under ~2 px change: far props,
  shadow-only twins, stand-in switches hidden by distance.
- `SELF`: the node fades with dithered alpha over its margin. While in the band it is drawn in the transparent path
  (the probe's alpha census counts it so: no depth prepass, sorted, overdraw). Keep the margin small (8-16 units) and
  use it only where a pop would be seen near (PropDetail does). Not in the Compatibility renderer (SurroundCover
  fades in its own shader for that reason).
- `DEPENDENCIES` (HLOD): the parent fades its visibility children in and out. During the band both the detail and
  the stand-in are drawn: twice the cost for the margin's width. Fine for a few spaces; not for thousands of nodes.
Recommendation: DISABLED with margins for prop and shadow ranges; DEPENDENCIES only on the space stand-ins
(PERF.43), with a margin of about one room (16 units).

## Mesh LOD at import

- On already: every model imports with `generate_lods=true` (Godot's default); there is nothing to turn on. Import
  time and disk are already paid. The real gap is the meshes that lose or never get levels (kit copies, Meshy open
  meshes, pieces under 200 triangles), covered by `FarLevels` partly.
- Cost of more levels: index data only, a few MB in all (mesh buffers are ~0.1 GB together); CPU at load for
  `FarLevels` (it runs on load threads). Source models stay untouched, as the model rules ask.
- Knobs not yet used: `rendering/mesh_lod/lod_change/threshold_pixels` is 1.0 on every preset. 2.0 on the laptop
  preset is a free, one-line trial; `lod_bias` per class (props 0.5 far off) likewise.

## Readability and Discovery in any stand-in

- Never part of a far version, never under a visibility parent: exits and their arrows, entrances and portals,
  figures (people, mobs), labels and words. They stay their own nodes with their own rules.
- A stand-in is a child of its space's or tile's node and follows its Discovery state: a space whose rooms are not all
  discovered draws its detail (which already hides the undiscovered) or nothing, never a stand-in that would show
  what is undiscovered. Simplest rule: a stand-in exists per discovered space only; a discovery rebuilds it.
- Landmarks (`DialRanks.LANDMARK`) and the distance dial's extra ranks stay as they are: the dial owns their size.

## Gain estimates

From the numbers above (primitives and draws; GPU ms to confirm with the tour on arch):

| Move | Primitives | Draws | Memory |
|---|---|---|---|
| Far shadows cut (casters past ~60 units, tree and band shadows by range) | -40..55 % in map view, -30..45 % in play | -25..40 % | 0 |
| Ranges on every decorative class by size, following the zoom | -20..35 % map view (props, scatter, tree batches) | -20..40 % | 0 |
| Mesh LOD coverage (FarLevels for the props without levels) + threshold 2 px on laptop | -5..15 % | 0 | +few MB |
| Space stand-ins in the window's far ring (PERF.43) | -10..20 % in towns | -30..50 % in towns | -100..200 MB (rooms 60-128 units not built) |

Frame time follows primitives and draws where the GPU is the limit (the ThinkPad; arch's Fangorn). On arch the walk is
limited by the main thread building rooms (progress.md), where only PERF.43 helps (fewer rooms built).

## Packages, in order

1. **PERF.40 — measure on arch, then the cheap knobs (no bake).** arch's rows of this probe; then the far shadow
   cut (with PERF.5) and `threshold_pixels` per preset. One worker (Sonnet), ~half a day; a code-only landing.
2. **PERF.41 — ranges by size, one API, following the zoom (no bake).** One function sets every decorative node's
   range from its size and the preset; a census test forbids unranged decorative geometry over N triangles (ratchet
   to 0). One worker, ~1 day; a code-only landing.
3. **PERF.42 — mesh LOD coverage (no bake).** FarLevels for the meshes that lack levels; a census line "drawn meshes
   over 200 triangles without levels" as a ratchet. One worker, ~half a day; batch with PERF.41.
4. **PERF.43 — space stand-ins (HLOD) in the window's far ring (bake).** A merged low-poly stand-in per space and
   per town block, baked as a release step (PERF.23's place), `visibility_parent` over its detail, DEPENDENCIES fade;
   then the window builds detail only to ~60 units and stand-ins beyond. Design with a Fable adviser first; then one
   worker for the bake step and one for the runtime switch; one batched baked landing.
5. **PERF.44 — impostors for the band and far trees** (refines PERF.8): only if the tour after 1-4 still shows trees
   past 120 units as the cost.

Packages 1-3 need no bake and can land together as one code package. Package 4 is the only baked one: it goes into
the next batched bake package, never alone (AGENTS.md, "Land in batches").
