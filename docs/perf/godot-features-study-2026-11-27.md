# Five Godot features for Indemma: a study (2026-11-27)

Study only. No code changed. This note covers five engine features: Movie Maker, the stencil buffer, the shader baker,
decals and MultiMesh. For each feature it gives what Indemma does today, what Godot 4.7 offers, how it would fit, the
gain, the risks and a first package. HLOD and mesh LOD are a separate study.

Measurements were taken on the test machine (RTX 3060 Ti, Forward+, Vulkan) off screen under Xvfb, from a detached
worktree at `15c91e7da`. Raw logs are in `storage/gf5/` beside the checkout on the test machine. The job script is
`storage/tmp/gf5_runs.sh`. Six other Godots were running there at the same time, so wall times are noisy. Under Xvfb
the NVIDIA driver also copies each frame back, which caps frames near 50 ms (PERF.1). Read the GPU and CPU columns,
not the wall time.

## Ranking

| Rank | Feature | Verdict | Ticket |
|---|---|---|---|
| 1 | Repeatable captures (a fixed step plus a pinned clock) | Worth doing, but it is more than one flag: see the correction in section 1 | FEAT.381 (P1) |
| 2 | Shader baker + caches | Worth a measured trial. Cold-start compiles are the biggest stall measured here. | PERF.39 (P2); findings added to PERF.18 |
| 3 | MultiMesh | Already the way; two gaps found: wall kits batch about 1.2 pieces a batch, and props are one node each | findings added to PERF.16 / PERF.20 (no new ticket) |
| 4 | Stencil silhouettes | A cheap prototype, but how it looks is the user's call | FEAT.380 (P2) |
| 5 | Decals | Not for roads or terrain edges. The shader paint is already better. | none |

## 1. Movie Maker mode

**Today.** Captures run through the capture console (`tools/capture_console.gd`, `tools/lib/capture_console.gd`) under
Xvfb on the NVIDIA card. A `#shot` waits for the `settled` event and then 1 to 3 drawn frames. Pictures are compared
by `tools/capture_diff.py` against the noise between two runs of main (`--noise`). The console pins the hour, the
weather and the HUD. It does not pin shader `TIME`, tree sway or animation; `#clock` and `#anim` are listed as "not
yet". There are about 45 uses of `TIME` in the world shaders (water, waterfalls, sea waves).

**Godot.** `--write-movie PATH` (`.png` gives a PNG sequence, `.avi` MJPEG) together with `--fixed-fps N`. Every frame
then steps by exactly 1/N s, whatever the wall time, so `TIME`, physics and animation advance by frame count. V-Sync
is off and audio is written beside the frames.

**Trial (arch, 2026-11-27).** The same script ran four times with warm caches: `#goto 117089` (Old East Road, Bree),
`#cam orbit 45 0.9 40`, `#shot settled`, `#wait frames 90`, `#shot after90`. Two runs were plain and two used
`--write-movie f.png --fixed-fps 30`.

| Pair | Pixels differing at all | Pixels over 8 | Max |
|---|---|---|---|
| plain 1 vs plain 2, settled | 44.0 % | 1.17 % | 217 |
| plain 1 vs plain 2, after90 | 45.5 % | 1.16 % | 120 |
| movie 1 vs movie 2, settled | 0.027 % | 0.013 % | 139 |
| movie 1 vs movie 2, after90 | 0.028 % | 0.008 % | 110 |
| movie 1 vs movie 2, last movie frame | 0.028 % | | 136 |
| fixed-fps 1 vs 2 (`--fixed-fps 30`, no movie), settled | 0.029 % | 0.009 % | 170 |
| fixed-fps 1 vs 2, after90 | 0.027 % | 0.009 % | 160 |

The first reading was "yes, repeatable with `--fixed-fps 30` alone". That held for this one view only.

**Correction (same evening, FEAT.381 trial, branch `feat/381-fixed-fps-captures`).** The trial used
`tools/verify_capture.sh` with three views in one boot: town 117089, land 1578 and water 104369. Each line below is two
runs with the flag.

| Runs | Land | Town | Water | Pixels |
|---|---|---|---|---|
| fresh caches each | 0.16 % | 0.71 % | 3.6 % | over 8 |
| identical warm caches | 0.17 % | 0.61 % | 4.9 % | over 8 |
| shots aligned to a 150-frame boundary | 0.18 % | 1.0 % | 3.6 % | over 8 |

- **Water.** The differing pixels are the moving reflection and foam patches: shader `TIME` differs at the shot.
- **Town.** They sit on the edges of every roof and wall: the camera, and the shadows that follow it, stop at slightly
  different spots.
- **Cause.** A fixed step makes each frame advance time by exactly 1/30 s. The picture still depends on how many
  frames the run needed to reach `settled`, and that varies from run to run by more than 150 frames.
- **Alignment.** Waiting for a common frame boundary did not help: the two runs landed on different boundaries (6,000
  against 6,150).
- **The single-view match above.** Most likely chance.

What repeatability needs is a pinned clock at each shot (the console's planned `#clock` step):

- shader `TIME` set to the same value, for example a short `rendering/limits/time/time_rollover_secs` together with
  shots aligned to that period;
- the world clock (sun) frozen;
- the camera snapped exactly to its target instead of eased.

`--fixed-fps` stays a needed part of that, not the whole of it.

**Cost of the trial.** The PNG writer limits a run to about 3 frames a second: `#wait frames 90` took 28 s, against
about 1.5 s without it. Run 1 wrote 998 frames (725 MB). A Movie Maker run took about 7 minutes; a plain run took 2.

**Fit.** A fixed step on every off-screen capture command line, plus a pinned clock at each shot, as above. Then
`capture_diff.py` can use a small fixed tolerance for before/after checks instead of a second run of main for the
noise. Movie Maker itself (`.avi`) is for showing the user a recorded walk, not for checks.

**Risk.** Waits measured in seconds (timeouts, the watchdog) still run on the wall clock. Under a fixed step, game
time runs slower than wall time on a slow frame, so any game timer counted in seconds stretches; captures wait on
events and frames, so they are unaffected.

**First package (FEAT.381, P1).** Start from the work-in-progress branch `feat/381-fixed-fps-captures`, which has:

- the flag in the three capture scripts;
- the console's fixed-step check, which compares frames 9 to 12 because Godot smooths the first six;
- shots aligned to the frame count;
- `capture_diff.py --tolerance`.

Add `#clock`: a short shader-time rollover, the world clock frozen at the shot, and the camera snapped. Then pass the
repeat test (town, land, water, under 0.1 % of pixels over 8).

## 2. Stencil buffer: figures behind walls and roofs

**Today.** The rule (decisions, line 154): "Everyone in the player's room remains visible, with nobody behind the
player or camera." It is served by four separate mechanisms, all keyed to the camera and the player's focus point:

- `Chamber.update_wall_visibility()` swaps a whole wall side to a see-through twin (`MaterialLibrary.see_through()`:
  alpha, or `palette_fade.gdshader` with `depth_prepass_alpha`) when the camera and the subject are on opposite sides
  of it.
- `map_roof.gd` hides roof pieces by node visibility when the body is inside.
- `world_terrain.gdshader` cuts away land along the sight line (`cutaway`, a discard with a ragged edge).
- `water_surface.gdshader` lowers alpha near the camera-to-focus line.

All four clear the line to the player only. A mob or another character in the same room standing behind a wall that
does not fade, or behind a house corner seen from the street, stays hidden. Nothing in the project uses stencil
today; `stencil_*` appears only as material-key properties in `material_library.gd:103`.

**Godot 4.5+.** Materials gain `stencil_mode` (Disabled, Outline, X-Ray, Custom) with flags (read, write, write on
depth fail), a compare function and a reference value. The X-Ray preset adds a next pass with no depth test. Custom
mode can instead draw a flat-colour pass only where the figure is occluded: write a stencil bit where the body is
seen, then in a next pass with an inverted depth test draw only where that bit is unset. The docs say stencil reads
work only in the transparent pass. Forward+ and Mobile support it; Compatibility support is listed in the original PR
but not confirmed here (sources below).

**Fit.**

- Give the figures in the player's room (BodyFade's bodies, `room_mobs.gd`) an occluded-only silhouette pass: a flat
  muted tint, unshaded, no shadow.
- It complements the wall fade; it does not replace it. The fade keeps the player's own line clear and the
  silhouette covers everyone else.
- Interactions:
  - Water is `depth_draw_never`, so figures under or behind water are not counted as occluded. That is correct.
  - The terrain cutaway discards, so it writes no depth and gives no false silhouette.
  - The faded wall twin `palette_fade` writes depth (`depth_prepass_alpha`), so a body behind a faded wall would get
    both the faded wall and a silhouette. Either skip the silhouette behind faded sides, or accept the double look.
  - The `nearest` see-through twin's front-depth pass (`render_priority` + `next_pass`) needs one test so the
    silhouette's priority sits after it.
- Limit the silhouette to the player's room. Otherwise every mob behind a hill shows through the land.

**Cost.** One more draw per figure surface in the transparent pass. A room holds a few to some tens of figures;
the census of the Bree view counts `figures nodes=2`. That is negligible next to the 700 to 3,500 draws of a view.

**Risks.**

- The look is a taste call ("muted Tolkien look", restrained screen text). A glowing outline would be wrong.
- Compatibility may not have it. Fall back to today's behaviour there; body fade is already ignored on Compatibility.
- Skinned bodies come from the native BandBodies path. The pass must be set on the material the native code hands
  over.

**First package (FEAT.380, P2).**

1. Add `MaterialLibrary.silhouette_pass()` (a custom stencil pass, cached like the other twins, and warmed with them).
2. Turn it on for the figures of the current room only, and off when they leave the room.
3. Take an A/B capture behind a Bree house corner and behind a roof edge.
4. The user chooses the tint and strength from the pictures before anything lands.

## 3. Shader baker and the shader/pipeline cache

**Today.** `project.godot` turns on `shader_compiler/shader_cache/enabled` and `rendering_device/pipeline_cache`.
`shader_warmup.gd` (1,922 lines) builds 122 to 252 material "kinds" a few per frame behind a held first view, records
the kinds it meets in play (`user://warm_kinds.json`), and ships a list in `data/render/warm_kinds.json`.
`export_presets.cfg` has no baker setting. The Web export is Compatibility and the "Linux probe" preset is used by
`tools/export_bench.sh`. PERF.18 already tracks the warm-up's gaps.

**Godot 4.5+.** The shader baker is an export option. It scans the exported resources and scenes for shaders and
stores them precompiled in the driver's format (SPIR-V, DXIL, Metal), so a first start does not compile shader source.
Pipeline creation in the driver still happens at run time. The 4.4 ubershaders cover that with one generic pipeline
while the specialised ones build in the background, and the pipeline cache keeps them for the next start. The baker
applies to Forward+ and Mobile only; Compatibility (GL) gets nothing.

**Measured (long frames probe, walk from the wood at 1578 into Bree and round it, 964 frames).**

| Run | Caches | Warm-up | Worst frame | Owner of the worst | Frames over 250 ms | Pipelines made in play |
|---|---|---|---|---|---|---|
| cold_off | empty | off | 27,239 ms | kit.load (blocked 26,372 ms) | 21 | +213 |
| warm_off | from cold_off | off | 1,007 ms | side_draw 820 ms | 23 | +209 |
| cold_on | empty | on (default) | 9,660 ms | kit.load (blocked 9,410 ms) | 30 | +146 |

- In cold_on the warm-up itself took 115.8 s at start: 292 pipelines at 396 ms each, 121 of 122 kinds shown, 1 could
  not be made. The first view was held meanwhile.
- The only difference between cold_off and warm_off is the empty `user://` (shader cache, Vulkan pipeline cache) and
  the driver cache. So the 27 s stall on the first approach to Bree is shader and pipeline compiling. In this run the
  main thread waited on a kit's load (`kit.load`, `blocked_ms`) while its materials compiled.
- With the default warm-up a cold start still meets one 9.7 s stall at the same spot. The warm-up's kinds do not
  cover the kits' own imported materials. This is new evidence for PERF.18.
- The other long frames (about 20 to 30 over 250 ms, `side_draw` 500 to 900 ms inside Bree) appear in every run,
  warm or cold. They are CPU work, not shaders, and stay as they are.

**What the baker would remove.** The shader-source compile part of a first start, for every shader resource the export
contains: the project's `.gdshader` files and the materials saved in imported scenes, which are exactly the kits' glb
materials behind the 9.7 s and 27 s stalls. It would not remove:

- the driver's pipeline builds, on a first start;
- the materials Indemma makes in code: `StandardMaterial3D` feature combinations in `MaterialLibrary`, and the
  see-through and faded twins. The baker cannot find these in resources unless they are also saved as resources
  (for example, `warm_kinds.json` written out as `.tres` files at export).

It helps only shipped builds, not `run.sh` development runs, and it does nothing for the Web build.

**First package (PERF.39, P2).**

1. Turn on the baker in the Linux probe preset.
2. Export with `tools/export_bench.sh`.
3. Run the cold_off and cold_on walks above against the export, with empty caches, on the test machine and on the
   laptop (the Intel iGPU, where the warm-up's header reports a 134 s first frame without caches).
4. Report the split: how much of the 27 s and 9.7 s stalls and of the 115.8 s warm-up remains.
5. Only then decide whether to generate the code-made material kinds as resources for the baker.

Add the "kits' imported materials are not warmed" finding to PERF.18 in any case.

## 4. Decals for roads, paths and ground wear

**Today.** Ways and terrain borders are drawn in the land shader, not by meshes:

- `world_terrain.gdshader` with `land_paint.gdshaderinc` reads `paint.bin` and `paint_ways`. These give the path
  distance, its kind and wear (trail, road, cobbles), wetness, and the offset to the nearest path's centre line.
- `road_line`, `road_surface`, `road_stones` and `road_wear` make roads meander, give them a ragged edge, and add ruts,
  pools and kerb stones.
- Cover classes come from the baked cover map and are blended with noise over "a few wandering units".
- Grass thins beside paths (`cover_clutter.gd`, `fine_worn`).

The one Decal in the project is cave wall art (`cave_wall_art.gd:78`). ADR 0003 says natural transitions wander,
straight edges are for built things, and roads must meet their exits.

**Godot.** A Decal node projects a texture onto everything in its box: the clustered renderer on Forward+, a per-object
limit on Mobile, and Compatibility has none. Decals cost GPU time for every pixel they cover. Their textures go into a
shared atlas, and each object can take only a limited number of them.

**Fit and verdict.** The shader approach is better here, and decals should not be used for roads or terrain edges:

- The paint is one texture lookup for the whole land, already wanders, already knows the way's centre line and kind,
  and costs nothing per road.
- Decals would add thousands of boxes along the road network, project onto props and bodies standing in them, cost
  fill on the GPU, and miss Compatibility.
- Their rectangular boxes would bring back the hard outline that ADR 0003 forbids, unless every edge texture fades out.

**Where a decal could still fit.** Small one-off marks the paint cannot hold: a scorch under a campfire, a blood stain
in a fight, a mark on a wall. Even worn ground at doorsteps and gates is better as a wear value in the land paint at
the door's cell than as a decal.

No ticket.

## 5. MultiMeshInstance3D for repeated props

**Today.** MultiMesh is already the main way to draw repeated things:

- `cover_clutter.gd`: per piece per chunk.
- `side_draw.gd`: per stand-in mesh per 16-unit part.
- `side_kit_draw.gd`: per edge, mesh, look and shade.
- `barrier_batch.gd`: per room border.
- Also `terrain_dressing`, `nature_kit`, `wood_crowns`, `room_trees`, hedges, marks, bands, `far_tree`,
  `map_horizon`, and others.

Separate nodes remain in these places:

- Room props in `map_props.gd`: one `MeshInstance3D` per prop, for tooltip picking, editor moving and `AfloatBob`.
- Tree-room leaf clumps in `room_trees.gd`, each with its own material.
- Door leaves.
- The code-made walls of PERF.26.

PERF.16 and PERF.20 already ask to batch repeated pieces and to draw static pieces without nodes.

**Measured (frame cost probe, Forward+, 1920x1080, play camera; census of the drawn view).**

| View | Draws (visible / shadow) | Objects | Primitives (visible) | Renderer CPU | GPU |
|---|---|---|---|---|---|
| Old East Road, Bree, play zoom | 713 (176 / 338) | 2,061 | 133 k | 1.2 ms | 5.1 ms |
| Dense Grove 1578, play zoom | 759 (267 / 206) | 1,838 | 726 k | 0.8 ms | 16.3 ms |
| Bree, zoom 150 (wide) | 3,478 (2,740 / 494) | 5,464 | 3.0 M | 4.2 ms | 6.6 ms |

Census of the Bree view (nodes / instances):

| Class | Nodes | Instances | Pieces per node |
|---|---|---|---|
| side_pieces (thicket, fence, rocks, tufts) | 228 | 3,172 | 13.9 |
| side_kits (house and cave wall kits on the land) | 1,702 | 2,092 | 1.2 |
| props (room props) | 2,579 | 2,579 | 1.0 |
| scatter | 118 | 497 | 4.2 |
| room_built | 161 | 161 | 1.0 |

Two findings:

1. **The wall kits are MultiMeshes in name only.** `side_kit_draw.gd` makes one MultiMesh per edge, mesh, look and
   shade, so most batches hold one or two pieces. For example, `Side_kit_wallkits_mannish_wall` has 44 nodes for 64
   pieces. That gives 1,702 nodes, all shadow casters, and about the same number of draws, for 2,092 pieces. The
   comment says the reason is that the whole edge fades as one. Batching per tile part and mesh, with a per-instance
   fade in `INSTANCE_CUSTOM` (as `cover_clutter` does for its dial), would cut these draws about tenfold.
2. **Room props are all single nodes.** That is 2,579 in the Bree view, many repeated: flowers 30, lamps 20, key
   racks 48, hearth parts 54, tables 26, shelves 45. PERF.20's plan fits: batch per room and kind, and answer picking
   from the room's data, not from the node.

**Gain.** On the NVIDIA card the renderer's CPU time is 1 to 4 ms even in the wide view, so draws are not the limit
there; the GPU and the main thread's building are. The gain is on the laptop (Mobile, Intel iGPU, CPU-bound in
PERF.1) and in node count. Node count also costs build and free time when the window streams (`side_draw` frames of
500 to 900 ms in the walk above). Expect the wide view's draws to fall from about 3,500 toward 1,500 once the kits and
props are batched. This is an estimate, not measured.

**Risks.**

- Picking and tooltips need a data-side lookup.
- The editor's prop moving needs a "lift one instance out" path.
- Per-edge fade needs the per-instance custom data.
- A MultiMesh is culled and LOD'd as a whole box, which is why `side_draw` keeps 16-unit parts. Use the same size.

**First package (in PERF.16, no new ticket).** Batch the side kits per tile part, mesh and look, with the fade in
`INSTANCE_CUSTOM`. Measure with the same `frame_cost_probe` rows (Bree play and wide, 1578) before and after, on the
test machine and the laptop. Props follow in PERF.20.

## Sources

- Godot 4.5 release notes (stencil, shader baker): https://godotengine.org/releases/4.5/
- Spatial shader reference (stencil modes): https://docs.godotengine.org/en/latest/tutorials/shaders/shader_reference/spatial_shader.html
- Stencil docs PR: https://github.com/godotengine/godot-docs/pull/11373
- Reducing pipeline compilation stutter (ubershaders, baker, Compatibility limits):
  https://docs.godotengine.org/en/4.5/tutorials/performance/pipeline_compilations.html
- Stencil read limits (forum): https://forum.godotengine.org/t/stencil-buffer-beginner-issues-only-usable-with-opaque-objects/122804
