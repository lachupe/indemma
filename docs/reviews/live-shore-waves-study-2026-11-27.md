# Live shore waves: Reboot16's "Realistic Shoreline & Ocean Waves" (study, 2026-11-27)

The user remembered a plugin that makes water move live and asked whether we can use it. It is "Realistic Shoreline &
Ocean Waves" by Reboot16 (Godot Asset Store, `store.godotengine.org/asset/reboot16/waves/`). This note judges it against
mume3d's own water (baked reaches, per-room flow maps, the clearing round the character, muted Tolkien look,
readability first) and FEAT.376/377 on `feat/water-ssr`, which own the water shaders until they land. Nothing here
changes code. The ticket that follows from it is [FEAT.384](../tasks/backlog/features/FEAT.384.md).

## Short answer

1. **A live window round the character on coasts: yes, and cheap.** A 512 x 512 window of 0.5 m cells (256 m, about
   16 rooms square) costs about 0.2 ms of GPU time a frame on the test machine's RTX 3060 Ti, measured. Coasts only: rivers keep
   their flow maps, and lakes get a wake at most. We port the solver ourselves, as typed code. We do not adopt the
   plugin. That is FEAT.384, P3, after FEAT.377 lands.
2. **Its Gerstner open-ocean shader: not better for us and not cheaper.** It has 8 trains, moves the vertices, and lights
   them with normals: a glossy, realistic sea. Ours (FEAT.376 `sea_waves()`) has 3 trains, colour only, lit on the level,
   which is cheaper and matches the muted look. The MIT licence would let us copy its maths with the notice. Nothing in it
   is worth copying except, perhaps, its way of deriving the trains from a few knobs.
3. **Code: the solver is good, the rest is a demo.** The compute shaders are careful, well-documented numerics.
   The GDScript driver is a single-scene demo: inferred types, untyped dictionaries, fixed grid, and constants baked in
   for the demo's west-facing beach. The store page's AI note says AI was used for the documentation and to help port
   some of the wave shaders.

## What it is

Checked from the download (v1.0, 2026-07-05, marked unstable by its author; one review). It is 647 MB, of which 636 MB
are Poly Haven textures, rock scans and skies (CC0). The code is about 130 KB:

| part | files | lines |
|---|---|---|
| GPU solver (Vulkan GLSL compute, `RenderingDevice`) | `sim/pass_step`, `pass_boundary`, `pass_derived`, `pass_ground`, `pass_genbathy`, `pass_init`, `pass_solitary`, `pass_debug` (+ `pass_flux`, `pass_integrate`: unused, kept as the unfused reference) | 1150 |
| driver and demo | `scripts/sim_controller.gd`, `main.gd`, `scenario.gd`, `gerstner_ocean_demo.gd`, cameras | 1280 |
| surface shaders | `shaders/water`, `sand`, `wall`, `ocean_terrain`, `gerstner_ocean` | 790 |

- **Solver:** the shallow-water equations, finite volume, Kurganov-Petrova 2007 central-upwind. It has a positivity-preserving
  wet/dry front, is well balanced on a sloping bed (a lake at rest stays at rest up to the shore), and has a foam
  scalar carried with the water. Each substep is one fused dispatch for flux, bed source, friction and foam, with first-order
  (Euler) time steps, plus one boundary dispatch. Once a frame it runs a "derived" pass (heights, speeds, foam as RGBA16F)
  and a "ground" pass (wet sand drying over 45 s, foam left on the sand, impact flashes).
- **State on the GPU:** RGBA32F textures (surface, two momenta, foam) handed to materials as `Texture2DRD`, with no copy.
  The sea floor is a texture too: the bed at the cell middle and at the east and north faces.
- **Boundaries:** a wavemaker on the west edge (4 analytic trains with a relaxation zone 80 cells wide), sponge strips on
  the other edges in ocean mode, or mirror walls.
- **Scenarios:** a beach of 608² cells at 5 cm (30 m square, 12 substeps of 2 ms a frame), and an island of 2048² at
  1 m (2 km square, 7 substeps of 8 ms). The grid size is fixed when the scene starts.
- **Licence:** MIT, "Copyright (c) 2026 Reboot16 / Enrico K." Copying substantial parts means shipping that notice with
  them (a comment credit alone is not enough), and the assets are CC0. Godot 4.7 and Forward+ are required, and the
  author has verified it on Windows only.

## Measured cost on the test machine

Measured with `bench.gd`, a probe of ours (in the test machine's `storage/tmp/rsw-bench/`, run through `godot_slot.sh` and
`headless_gpu_run.sh --display=xvfb` on the NVIDIA card, nothing on screen). It compiles the plugin's own `pass_step` and
`pass_boundary` from the keep copy and times batches of 100 substeps over a beach (4 m deep, rising 1 in 20 above the
water) with the wavemaker running. Two runs agreed within 10 %. Four other Godots were using the GPU at the time (69 %
busy), so these are upper bounds.

| grid | one substep (step + boundary) | per cell |
|---|---|---|
| 256² | 0.019 ms | 0.29 ns |
| 384² | 0.043 ms | 0.29 ns |
| 512² | 0.070 ms | 0.27 ns |
| 768² | 0.28-0.36 ms | 0.5 ns |
| 1024² | 0.43-0.50 ms | 0.45 ns |
| 1536² | 1.0 ms | 0.43 ns |
| 2048² | 1.78 ms | 0.42 ns |

Cross-check: the island's 2048² x 7 substeps is about 12.5 ms of solver alone. That agrees with the store's "about
28 fps" on an RTX 4070 laptop, a card of about the same class.

The time step follows the plugin's own stability margin (wave speed x dt / dx about 0.125). With the window's water
capped at 4.5 m deep, that gives dt = 0.019 x dx s:

| window | covers | substeps at 60 fps | solver a frame | memory |
|---|---|---|---|---|
| 256² at 0.5 m | 128 m (8 rooms) | 2 | about 0.06 ms | 7 MB |
| **512² at 0.5 m** | **256 m (16 rooms)** | **2** | **about 0.2 ms** | **27 MB** |
| 512² at 0.25 m | 128 m | 4 | about 0.33 ms | 27 MB |
| 1024² at 0.5 m | 512 m | 2 | about 1.2 ms | 109 MB |
| 1024² at 0.25 m | 256 m | 4 | about 2 ms | 109 MB |

(The derived and ground passes are added at about one substep's cost. Memory is the state pair, bed, residual,
derived and ground textures: 104 bytes a cell.)

**Cell size and window for our scale.** One unit is one metre, a cell is 16 m and a Man is 1.7 m. The camera sits at
60 to 220 m (`MapLighting.NEAR_ZOOM` 110, `FAR_ZOOM` 220, `MapRoof.CLOSE_ZOOM` 60). At 110 m and 1080p a pixel is about
0.12 m, so a 0.5 m cell is about 4 pixels: fine enough for a bore, a swash tongue and foam lace, and coarse enough to stay
cheap. A swell of 8 s in 4 m of water is about 50 m long, which is 100 cells, well resolved. The bake's fine land is 2 m a
point (8 a cell, `WorldSurface.FINE_PER_CELL`), so the bed is read with bilinear filtering, 4 cells to a point. 0.25 m
buys nothing a player can see from there. **Recommendation: 512² at 0.5 m.** That covers the near-zoom view. At far zoom,
the part of the view outside the window falls back to today's water.

## Fit with mume3d

- **Where it adds something:** the sea's shores (the Gulf of Lhun, the Lhun's mouth, Grey Havens and the coasts the
  world sea touches). Waves come in, steepen and break, run up the sand and drain back, foam goes round rocks, piers and
  walls, and the sand darkens where it got wet. Today's `sea_surf()` only imitates this with a band.
- **Where it does not:** rivers. Our reaches are flat sheets stepping down from level to level. A solver would need
  inflow and outflow at each reach and would fight the baked levels. The flow maps already carry the ripples round
  bends. Lakes have no swell to drive. The one live thing worth having there is a **wake** behind someone wading or
  swimming (momentum put in at the character's feet), which the same solver gives anywhere in the window.
- **Not the whole map:** a window of the sea around the body, recentred in whole cells when the body moves a quarter of
  the window away (a copy pass with an offset; the new strip starts at rest and the sponge settles it).
- **Look:** our colours, not theirs. The plugin's water is clear and glossy (roughness 0.06, a green glow in thin crests).
  The live state should drive only our existing shading (`water.gdshaderinc`'s muted foam, the sea colours, FEAT.376's
  pale grey-green foam), never the plugin's surface shader.
- **Seams:** in the outer 30 m of the window (the sponge) the live height, foam and wetness fade to nothing, and the water
  becomes today's `sea_waves()` and `sea_surf()` again. The incoming sea is forced with the same headings and lengths as
  `sea_waves()` (swell from the west, crests in the same place), so the two read as one water.
- **Renderers:** compute needs a `RenderingDevice`, so Forward+ and Mobile only. On Compatibility, "Live" is not offered
  (as `water_ssr_steps()` already does for reflections). The ThinkPad's iGPU was not measured.

## Their Gerstner sea versus FEAT.376's `sea_waves()`

| | Reboot16 `gerstner_ocean.gdshader` | ours, `sea_waves()` (feat/water-ssr) |
|---|---|---|
| trains | 8, a geometric series from 5 knobs (base length, amplitude, steepness, wind, spread) | 3, set by hand, warped so crests never rule straight |
| geometry | vertex displacement (needs a dense mesh) | none: colour at the point the water came from (one fixed-point step) |
| lighting | analytic normal, GGX, roughness 0.06, green glow in thin crests | lit on the level; a shade of a few hundredths, crests catch the north-west light |
| caps | Jacobian, broken by a lace texture | Jacobian ("crowd"), broken by noise patches |
| per-pixel cost | 8 x (sqrt, sin, cos) + 8 directions (sin, cos) + 3 texture reads; the same again per vertex | about 15 transcendentals + 2 noise reads |

"Hundreds of FPS" is a lone ocean in an empty scene, so it says nothing about the cost inside ours. Theirs is roughly
2.5 times our arithmetic a pixel and needs a dense mesh, which our sea sheets and the terrain's sea do not have (FEAT.376
rejected vertex displacement for that reason). It is more realistic, but that realism is a glossy blue sea, against
the muted look and the rule that the seas are lit on the level. **Verdict: keep `sea_waves()`.** Both use the same textbook
method (Finch, GPU Gems 1 ch. 1, which their comment cites as well), so reimplementing it needs no notice. If we ever want
the trains art-directable, their knob scheme (each train 0.62 times the previous length, amplitude falling by a fixed
ratio, headings spread round the wind) could be adopted with credit. It is a few lines and not worth a ticket on its own.

## Code quality and our typed style

- **Compute shaders: good.** Each pass is commented with its physics and its reason (the KP07 corrections, why the
  dispatches are fused, why vec4 indexing is unrolled), and the passes are guarded against NaN and dry cells. The
  maths is published and checkable. A port can keep them nearly as they are, except for the demo constants below.
- **Demo constants baked into the shaders:** the foam injection in `pass_step` masks out the first 100 to 128 cells from the
  west (`west_mask`), the relaxation zone is 80 cells wide, and the sponge is 60. All of these assume one west-facing beach.
  A moving window with the sea on any side needs them as push constants or a mask texture.
- **First-order time steps** (Euler, where KP07 is usually paired with a two-stage Runge-Kutta). It is stable here only
  because the step is small (the 0.125 margin). We keep that margin, or add the second stage if bores ring.
- **GDScript: a demo, not a library.** `sim_controller.gd` mostly uses `:=` inference, holds its configuration in an
  untyped `CFG` dictionary, keeps its pipelines and sets in untyped `{}`, fixes the grid at startup, has no recentring, and
  runs a debug reduction in one workgroup. Functions are typed. It does not meet our typed style
  (`docs/current/architecture.md`, the strict-typing work) and would be rewritten, not adopted. "No addons" rules out
  installing it in any case.
- **The AI note** ("AI was used for documentation and to help porting some shaders for the waves") fits what the code
  shows: the GLSL is consistent and cites its sources. Nothing in the shaders looks unverified, but the shading files
  (`water.gdshader`, `sand.gdshader`) are the likely AI-ported parts, and we would not take them.

## Plan (FEAT.384)

It waits for FEAT.377 (`feat/water-ssr`) to land, because that branch owns the Water row and the water shaders.

1. **Port the solver** to `src/runtime/render/water_live/` (or wherever the architecture allowlist puts runtime GPU work):
   `pass_step`, `pass_derived` and `pass_ground` nearly as they are, with the demo constants turned into push constants;
   `pass_boundary` rewritten so the relaxation zone is wherever the window's edge lies over deep sea (forced by
   `sea_waves()`'s trains) and a sponge everywhere else. The MIT notice goes into a third-party notices file, with a
   credit comment in each file. The driver is new and typed: `WaterLive` (fixed 512² at 0.5 m, two substeps a frame,
   recentring by an offset copy).
2. **Bed:** a pass reads `world_near` (the 2 m fine land) into the window. Under the world's deep sea, check first whether
   the fine land holds a real floor. If it does not, make a shelf from the distance to dry land (a jump-flood pass),
   0 to 4.5 m.
3. **Shade, no new mesh first:** shader globals `water_live` (the derived texture), `water_live_ground` and
   `water_live_rect`. `world_terrain.gdshader`'s sea and `water_reach.gdshader`'s sea water read the live height
   gradient (the shade), foam (FEAT.376's foam colour) and a thin water film where the live depth lies over dry land (the
   swash). The sand darkens from the ground texture, and `sea_surround.gdshader` fades to `sea_waves()`. A displaced window
   mesh comes later, and only if the pictures show that flat swash reads wrong from 60 to 220 m.
4. **Wake:** put momentum in at the character's feet (and at wading mobs) while they are in the window's water.
   This works on lakes and calm reaches too.
5. **Graphics > Water: Plain / Low / High / Live.** Live = High's reflections plus the window, on Forward+ and Mobile only.
   It is off by default.
6. **Validation:** `shader_compile_smoke`, a recentring test (the volume and a lake at rest survive a shift), and
   off-screen pictures at River Lhun 104394's coast, Grey Havens and a lake with a wader, by day and night. GPU time is read
   with `perf_tour` against the same tour on High.

Rough size: one worker, Opus, two or three sessions (port and driver; bed and shading; wake and pictures).
