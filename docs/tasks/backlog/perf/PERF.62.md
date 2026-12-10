---
id: "PERF.62"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "314874840727 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# PERF.62 — The sampled land's texture inputs down to 16: the merges at their sources
Depends on: PERF.15 (the placer, branch `perf/15-land-placer`)
## Goal and scope

The variants that draw the land from LandBake's levels (`world_terrain_sampled*.gdshader`) declare at most 16 texture
inputs on every renderer (ADR 0293; the user, 2026-12-08: "Ok, lets do for 16 always"). PERF.15 brings them from 42 to
about 20 on Forward+ and Mobile with the levels as two arrays and validity as uniform bits; the rest stands above 16
because the inputs are separate textures at their sources, shared with the full land shader and the floors.

What stands above 16 (counted on PERF.15's branch, Forward+): the shared vertex stage alone reads 10 (world_height,
world_near, world_near_cuts, world_faces, world_owned, room_mask, sight_mask, detail_mask, noise_map,
water_level_near); the placer's fragment adds the two level arrays, the ground arrays (2, near detail), cover_land,
zone_map, the stand-in's world_classes and world_country, the steep face's ms_rock_map, ms_normal_map, ms_snow_map and
world_region_rock, and cover_tables (the road table of the near detail's ways).

Owned paths: `src/runtime/world/world_terrain.gd` (who builds and binds the world textures),
`src/runtime/world/shaders/` (the land's includes), the ground and mountain picture packs.

Fact and owner: the 16-input rule, `tools/shader_inputs.py` with `tests/shader_inputs_ratchet.json` (ADR 0293).

## Options, with their cost (to weigh; none chosen)

1. **Country and region rock into channels of an existing texture** (WorldTerrain builds them; for example
   world_country and world_region_rock into free channels of world_classes or of one another). No look change; every
   land variant and the floors that read them follow. Saves 1-2.
2. **The mountain pictures as layers of the ground arrays** (ms_rock_map, ms_normal_map, ms_snow_map as layers of
   gs_albedo_map and gs_normal_map): an asset pack change (sizes and formats must match; `tools/pack_ground.py`). No
   look change if resampled well. Saves 3.
3. **The face rock from the ground array's rock layer, with flat snow**: a look change on steep faces, the user's call.
   Saves 3-4.
4. **The stand-in's two reads go once the far levels ship from the release bake** (study slice 6; the user said "Yes"
   to a GPU step in the bake, 2026-12-08): a shipped level always holds the point, so `land_stand_in()` and its
   world_classes and world_country reads are deleted. Likely the cheapest path for those two; it rides on slice 6.

## Acceptance

- `python3 tools/shader_inputs.py --over=16` lists no sampled land variant on either family; their ceilings are
  removed from `tests/shader_inputs_ratchet.json`.
- The full land shader, the producer and the floors draw as before (the pictures the merge touches, before and after).

## Validation

`tests/test_shader_inputs.py`; `tests/shader_compile_smoke.gd` on the three renderers; one picture pair a place where
the merged inputs show (a mountain face, a far view during a fill) on the test machine; quick gate.

## Decisions and evidence

Filed 2026-12-08 by the PERF.15 placer worker on the coordinator's word (the land study's Fable session): land PERF.15
with its ceilings at the exact counts the tool gives, and ticket the merges here. The hard 16 is OpenGL's
(Compatibility), where LandBake does not run; on Vulkan the count is a compile-time and cost question, so the land
may stand above 16 while this is open. Counts and the arrays' design: `<storage>/bake-model/switch/PLACER-STATE.md`.

## Handoff / resume

Updated: 2026-12-08 (Europe/Berlin)
Commit: ticket only, on `perf/15-land-placer`
Implemented: nothing
Validation: none
Next action: after PERF.15 lands, choose among the options above (3 needs the user)
Blockers / unverified: PERF.15 landed; option 4 needs study slice 6

### Slice 1 (2026-12-09, branch `perf/62-placer-16-inputs`, cut from `perf/15-land-placer`)

Implemented: 6569869cb the props' `cover_map` no longer declared by the land (every land variant one input fewer);
b5b313fdf the placer holds the road and layer tables as a uniform array instead of reading `cover_tables`
(`tools/gen_cover_codecs.py` HELD, a rule test in `tests/test_land_placer_reach.py`). Sampled variants: 24 -> 22 on
Vulkan, 18 -> 16 on Compatibility; full land and producer 30 -> 29 and 23 -> 22.
Tried and dropped: options 1 and the mask merges (`world_owned` with `zone_map`, `detail_mask` with `sight_mask`,
`world_near_cuts` with `world_near`): each pair has its own grid, window or update moment, and the regions' rock uses
all four channels, so a merge costs a per-cell loop at every discovery for one input.
The rest of the route (22 -> 16 on Vulkan) rides on the bake, not on merges: the far levels shipped from the release
bake drop `world_classes` and `world_country` (option 4) and carry the regions' rock (a small look change, one picture
pair for the user); the mountain pictures become layers of the prepared material arrays (option 2). Design, reviewed
twice by the Bake reshaping session's Fable: `<storage>/bake-model/switch/LAND-16-DESIGN.md`.
Validation: `tests/test_shader_inputs.py`, `tests/test_land_placer_reach.py`, `tests/test_cover_codecs.py`;
`shader_compile_smoke` parsed headless and drawn on Forward+ (Compatibility and Mobile drawn runs: see the hand-over).
Blockers / unverified: lands after PERF.15; the bake pieces wait for `feat/edges-python-main`.

### Slice 2 (2026-12-09, branch `perf/62-rock-from-ground-array`, cut from main)

Implemented: the land's rock and scree are read from the ground arrays' own `rock` and `scree` layers (12 and 13: the
same Rock030 and Gravel040 sets as the mountain pack's pictures), so `ms_rock_map`, `ms_normal_map` and `ms_scree_map`
are no longer inputs of any land shader. `rock_parallax_layer()` takes the turn the land's rock uses. Sampled variants
22 -> 20 on Vulkan; full land and producer 29 -> 26. No asset, table or bake input changes.
Look: the same pictures through the arrays' lossy WebP sources and, for the scree, a 1024 layer in place of the 512
picture (a notch sharper very close). The mountain's pictures now need the ground pack too (one switch,
`mountain_surface_on`).
Next on this route: the snow into the arrays' spare layer (a pack rebuild and a table row, so it rides with a bake),
then the far levels from the bake.
Validation: `tests/test_shader_inputs.py` (ceilings lowered), `shader_compile_smoke` drawn on Forward+, Compatibility
and Mobile: see the hand-over.

### Slice 3 (2026-12-09, branch `perf/62-snow-in-ground-array`, on top of slice 2)

Implemented: the mountains' snow (Snow006) is the ground arrays' last layer, which was a flat spare
(`assets/ground/pack_ground.py`, `bake/cover_codecs.py` LAYERS and LAYER_MEAN, the generated codecs); the land shaders
read it there and `ms_snow_map` is gone, with `WorldTerrain.MOUNTAIN_MAPS`. Sampled variants 20 -> 19 on Vulkan; full
land and producer 26 -> 25. The land reads nothing from the mountain pack any more.
Needs with the landing: the rebuilt ground pack (two WebP files, in `<storage>/bundles/ground-pack-snow-1209/`) pushed
to the store and `data/store.json` recorded; `bake/cover_codecs.py` changed (a layer's name and mean), so the bake's
code digests move though no bake output does: it rides with a bake.
Look: the snow's grain from a 1024 layer in place of the 512 picture; the other layers re-encoded (differences of a
few levels).
Left on the route to 16: the far levels from the bake (`world_classes`, `world_country`) and the regions' rock.

### Slice 4 (2026-12-10, branches `perf/62-producer-unused-inputs` and `perf/62-near-array` on top of it)

Implemented: the level producer (LAND_BAKE) declares no zone map, land marks or cover land; `sea_noise` has its own
include; the cover kind tables are one uniform array on Vulkan; the room grounds, roads and offsets are one
Texture2DArray (`room_fields`). Then the near window is one two-layer array (`world_near`: heights, and the cuts as
halves converted by `Image.convert()`, so no per-cell loop), dropping `world_near_cuts`; the merge slice 1 dropped is
now one engine call a recentre. Inputs, Vulkan / Compatibility: sampled 19 -> 18 / 16 -> 15; producer 25 -> 18 / 22 ->
16; full land 25 -> 20 / 22 -> 18. No bake.
Left on the route to 16: the far levels from the bake (`world_classes`, `world_country`) and the regions' rock.

### Slice 5 (2026-12-10, piece A: branches `feat/land-far-bake`, `feat/land-far-game`, `feat/land-inputs-baked`, `feat/land-far-docs`; `feat/land-producer-16` pending)

Implemented, bake side: the far levels' file (`bake/far_levels_file.py`, `FarLevelsFile`, version 2, four parts under
95 MB, BC3 by the integer encoder `bake/bc3.py`, an apron of 4 texels, absolute tile keys); the far step
(`bake/far_levels.py`, harness `bake/steps/far_tiles.gd`, fact `land.far_texels`, `FAR_TILES` machine key); one fade a
level in `bake/land_table.py` (near 0, far 0.5); `land_inputs.bin` and `room_rows.bin` baked, their runtime builders
deleted; the far levels' discovery policy (`GroundSight.far()`).
Implemented, game side: the field read in the producer (`ground_field.gdshaderinc`, `cover_read()` weighting and
`cover_edge_pull()` deleted); `room_fields` fourth and fifth layers from `CoverCells`; `GroundFieldWindow` on `TileRing`;
`FarLevelsWindow`; the alpha contract (`blend_premul_alpha`); the one binder `LandBind`; the full land shader, its
materials and `land_stand_in()` deleted; Mobile keeps LandBake and reads marsh and mountain from the maps.
Inputs (`tools/shader_inputs.py`): placer 16 Forward+ / 18 Mobile / 13 Compatibility; producer 18 / 18 / 16 until
`feat/land-producer-16` lands (it takes the producer to 16).
Decisions (the user, 2026-12-10, recorded in ADR 0312): far levels "160,but split in files under 100mb?"; Mobile "Let me
first see, ship as it is..." then "Looks good to me, i do not recognise the difference"; far discovery "I think its ok,
lets try the cheaper solution" (far levels discovery-free, secrets and rooms behind secret ways hidden).
Open: the Godot proofs pending (the smokes written but not all run: `ground_field_window_smoke`, `cover_cells_smoke`,
`architecture_smoke`, shader compile on the three renderers, `land_bake_alpha_smoke`); the fixture run of the far
harness on a small map; Fable's review; one cold and one warm bake; one look at the far levels with no sight (Fable e5);
far shimmer (no mipmaps).
