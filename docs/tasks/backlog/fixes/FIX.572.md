---
id: "FIX.572"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.572 — Land shader takes 10+ min (or never) to compile on Intel: street-stone code inlined 15-45 times
Area: render / land shader (`src/runtime/world/shaders/`), land bake warm-up (`src/runtime/world/land_bake.gd`)
Depends on: none (follows FEAT.248 street stones, FEAT.313 floors)

## Goal and scope

On the ThinkPad (Intel Arc ARL iGPU, Mesa 26.0.8 anv, Mobile renderer) the game freezes for good once the land's
pipelines are needed: no frame, the main thread waits in `vkCreateGraphicsPipelines`, five worker threads at 100 % CPU
inside the driver's compiler. Seen twice on 2026-11-20: run 1 (10:36) frozen from 10:47 when the user moved, killed after
~36 min without finishing; run 2 (11:12) played normally for ~24 min (the land bake is set up only once the world terrain is visible,
`world_terrain.gd` land_bake_frame()), then the land bake started at ~11:36 and the game froze at 11:39, when its
warm-up gave up. Before the street stones a
cold compile of the same two variants took 37-47 s on this laptop (2026-11-13 logs).

Cut the cost of the land shader's variants (`LAND_SAMPLED`, `LAND_BAKE`, and the plain one) for the driver's compiler so
a cold start compiles them in about a minute again, without changing the stones' look. Any player on Intel graphics would
hit this; NVIDIA (arch) does not show it.

## Acceptance

- A cold start on the ThinkPad (Mesa and Godot shader caches of the land shader cleared) compiles the land variants
  within the land bake warm-up's wait: the log says "the worker threads still", not "waited out at 90 s".
- No frame waits minutes on a land pipeline when walking onto a paved or stone way.
- Street stones, setts, flags, fieldstones and gravel look the same as now near the camera and in the bake (before/after
  pictures of a few paved streets and a fieldstone road).

## Validation

Short compile-time measurement on the ThinkPad (allowed: short perf measurement) before and after, caches cleared;
pictures on arch; `tools/quick_gate.sh`. A follow-up guard (below) may become its own ticket.

## Decisions and evidence

Stack of the frozen run 1 (`sudo gdb -p … thread apply all bt`, symbols from the
`mesa-vulkan-drivers-dbgsym 26.0.8-1ubuntu0.3` ddeb), all five busy workers on the same path:

```
vk_create_graphics_pipeline → vk_pipeline_precompile_shader → anv_shader_preprocess_nir → brw_preprocess_nir
  → brw_nir_optimize → nir_opt_dead_write_vars → update_unused_writes → nir_compare_derefs
```

`nir_opt_dead_write_vars` is about quadratic in the local-variable writes of a block. The GPU compiler inlines every
call, so each call site of a function is a full copy. Copies of `road_stone_at()` (one stone: `RoadStone` struct,
`road_stone_cell()`, and for scattered kinds `road_stone_scatter()`'s 3×3 search, unrolled to 9 bodies, with `out`
parameters):

- `road_stones_look()` = 7: the stone, 2 for the slope by finite differences (`road_stones.gdshaderinc` ~343), 4 for
  the shadow march toward the light (the fixed `for i 1..4` loop, unrolled).
- `world_terrain.gdshader` ~1243 (GROUND_SURFACE in LAND_SAMPLED): 2 looks (at the parallax-shifted pixel, and at the
  bake's texel to take back the stones the bake painted) + 1 march copy = 15.
- `road_paint()` (`road_surface.gdshaderinc` ~339): `road_paint_one()` for `here` and `beside`, a look each = 14;
  called from `world_terrain.gdshader` ~1807 and `land_paint.gdshaderinc` ~204.
- `land()` in `terrain_body.gdshaderinc`: 1 look (~379) + 1 march (~1516) = 8.

So 15-45 copies per variant (not traced per `#ifdef`), hundreds of unrolled 3×3 bodies, thousands of local writes.
The Godot side (glslang to SPIR-V) finished in minutes; the time is in the Intel driver. The land bake's warm-up
(`land_bake.gd` warm_step(), WARM_MOST_MS 90 s per stage) then gives up and the first bake/ring 0 draw blocks the frame.

Proposed cut (about 45 → 4-6 copies, look kept):
- the shadow loop kept a real loop (a bound the compiler cannot fold), one copy;
- the slope from 2 height-only lookups (no colour, cracks, moss), or from the stone's shape directly;
- the texel look reduced to the plain mean, or the bake no longer paints stones under them;
- `beside` reuses `here`'s stone (`road_stones_blend()` already decides per stone which side lays it);
- `RoadStone` and `out` parameters returned as packed vec4s.

Bigger alternative if the stones keep growing: the near stones as their own small material on paved rooms, out of the
land shader.

Follow-up guard (own ticket when this lands): a headless warm-up of the land variants under Mesa's lavapipe on arch
(the same NIR pass) as a warning-only compile-time check; and the land warm-up saying "still compiling" on screen when it
gives up, instead of a silent freeze.

### Fable adviser review, 2026-11-20 (advised by Fable; read-only, nothing measured)

Corrections to the count (traced by `#ifdef`):
- Each `road_stone_at()` holds two `road_stone_scatter()` copies (its own, `road_stones.gdshaderinc` ~233, and one in
  `road_stone_cell()` ~154).
- LAND_SAMPLED: 15 copies (~31 scatter), only `world_terrain.gdshader` ~1243-1245 plus the blend's cell (~1222).
- LAND_BAKE and the plain variant: 28 copies (~66 scatter), from `road_paint()` at `land_paint.gdshaderinc` ~204 and
  `world_terrain.gdshader` ~1807, each two `road_paint_one()`; no march there.
- `terrain_body.gdshaderinc` is not in the land variants but in `terrain.gdshader` / terrain_land / terrain_cliff:
  `built_floor()` (4 looks + `land()`, called twice), `land()` twice more, cobbles: ~13 looks, ~90 copies. If the floor
  shaders compile cold on the ThinkPad, copy count alone is not the cause: check first.
- Doubt: dead_write_vars is quadratic per basic block, so something must build very large blocks; NIR probably does
  not unroll the 4-step shadow loop.
- Other suspects: dynamically indexed const tables (`COVER_ROAD_TABLE[195]` read 13× per `road_paint_one()` via
  `road_row()`, `COVER_LAYER_TABLE`, `COVER_BASE_TABLE` in `cover_add_cell()`) may become a local array initialised at
  every inlined site (~10k stores; a hypothesis); `CoverMix` (~27 members) and `GroundPoint` (18) by value / `inout`
  inside loops; indirect local arrays `ids[5]`/`ws[5]` (`world_terrain.gdshader` ~1196) and the 16-sort in `cover_read`.

First step: bisect on the ThinkPad before changing anything: stub `road_stones_look()` to a constant, then
`road_row()`, and time a cold compile (`MESA_SHADER_CACHE_DISABLE=true`); `perf top` for the dominating pass.

Fixes ranked (same look):
1. One loop per look with a bound the compiler cannot fold (`uniform int stone_taps`): the stone, the 2 slope taps and
   the 4 shadow taps in one loop; 7 copies to 1. (Godot has no noinline/dont-unroll; check `stones_noise` uses textureLod.)
2. `here`/`beside` as a loop in `road_paint()` (and `road_kerb`, `road_pools`), bound through a uniform.
3. One `road_paint()` call site per variant, if the two never apply at the same pixel.
4. One cell lookup per stone: `road_stone_cell()` returns `edge`; the look hands id and `p` out for the ragged edge,
   the gaps' middle and the blend.
5. Pixel and texel looks as a 2-iteration loop (keep the texel look; the mean would change the look).
6. Tables: read a surface's row once, or move the tables into a small data texture read with texelFetch (possibly the
   largest gain).
7. Packed vec4 returns, fewer `out`s: last.
With 1-5: bake/plain 28 copies to 1, sampled 15 to 2.

Structure:
- A `STONES_MEAN` plain variant (flat mean, no stones) that compiles in seconds as the always-ready fallback.
- The warm-up never times out into a blocking draw (`land_bake.gd` ~209, ~230): keep drawing the fallback while the
  workers are busy, with a small "preparing land" notice; start both variants at load (`warm_materials()`), not when
  the terrain first shows.
- Guard: a static tool walking the shader call graph per define set, reporting inlined statement count and const-table
  reads per entry point, as a quick-gate ratchet; a cold-compile probe on the ThinkPad as a warning. Lavapipe may not
  reproduce it; Mesa's intel drm-shim could, if packaged.
- No split into a separate near-stones material while 1-2 copies are reachable.
- The floors (`terrain_body`) need the same treatment, probably their own ticket; fix 1 covers most of it.

### Run 3, 2026-11-20 12:02 (ThinkPad)

The startup's "Compiling shaders" step never finished (27+ min) while the game itself played: the shader set was
capped at 300 s (the view opened at 322 s), but no `Shader warm-up (...)` summary was ever printed, two worker threads
stayed at 100 %. `shader_warmup.gd` Stage.MARK (~1438) goes on only when `_workers_idle()`; the caps at ~1391/~1397
cover the set and the tail, not the steps after the set (HOLD/OPEN/STEP marks), so a pipeline that never finishes keeps
the step open for good. From 12:30 the game ran at about 1 frame a second, each frame ~950 ms waiting on the GPU
(`drm_syncobj_array_wait_timeout`) in `draw`; not diagnosed. The warm-up's worker wait needs a cap of its own (part of
the warm-up item above).

### The cause found, 2026-11-20 afternoon (ThinkPad, tools/land_compile_probe.gd)

Cold compile of the land shader's plain variant (no Mesa cache, empty user dir, a hidden piece, timed until the workers stand
still; a trivial shader 0.6 s):

| land shader as of | plain variant, cold |
|---|---|
| 11-13, 11-15 12:00, 11-16 06:00 | 11.8 s |
| 987affbd9 (11-16 01:51, the cover map read) | 16.0 s |
| 25189411f (11-16 09:32, cover_add_cell with the state/crop tables) | 43.7 s |
| 6227e1ae4 (11-16 11:14, cover_is_grass: one more table read a cell) | 80.2 s |
| 11-18 15:00 | over 150 s |
| 11-20 main | over 300 s |

Stubbing the stones, the road tables, the whole road paint, land paint, cover cells, mountain and ground (alone and together)
left it over 120-150 s; replacing every const-table read by a texelFetch made it 31 s. So the main cause is the cover's
const tables (COVER_*_TABLE, ~1,200 floats), read at computed indexes in ~60 places: each read copies the whole array into a
local in the compiled shader (every inlined call again), which is what nir_opt_dead_write_vars ground through. Making the
loops non-unrollable did not help. The stone copies were not the cause (the Fable count stands, but it is a small share).

## Handoff / resume

Updated: 2026-11-20 15:00 CET
Commit: branch fix/land-shader-compile-ticket (546f6941d)
Implemented: cover tables in a float texture (gen_cover_codecs.py: CoverCodecs.tables_texture(), global `cover_tables` set by
WorldTerrain, cover_table() in the shader); stone look / road_paint here-beside / pixel-texel looks as loops; the start's
warm-up stops waiting for busy workers after 120 s (VIEW_CAP_MS, one line: the file is at its size limit); tests/test_shader_tables.py forbids const arrays over 32;
tools/land_compile_probe.gd (VARIANT[:DEFINE,...], one process a case, LAND_PROBE_CAP_S).
Validation: cold compile on the ThinkPad after the fix: plain 30.4 s, LAND_SAMPLED 7.8 s, LAND_BAKE 27.5 s;
tests.test_cover_codecs and tests.test_shader_tables pass; quick gate PASSED at b68dae925 (4 Godot tests, 75 Python modules).
Next action: the coordinator lands it; then the user starts the game on the ThinkPad (cold start, all shaders compile once).
Blockers / unverified: no pictures taken (the tables' values are the same, checked by cover_plan_smoke; the look should be
unchanged); the land bake warm-up's own 90 s give-up into a blocking draw (LandBake.warm_step()) is unchanged; the 1 frame
a second on the GPU seen at 12:30 is not diagnosed.
