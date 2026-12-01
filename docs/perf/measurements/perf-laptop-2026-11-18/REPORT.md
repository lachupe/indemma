# What limits mume3d's frame rate on the ThinkPad (Laptop preset) - study, 2026-11-18

Study only; no code changed. Sources: mume3d AGENTS.md, docs/current/performance.md (the 2026-10-23 round),
mume3d-knowledge/proposals/review-2026-10-28/performance/{laptop,stutter}-2026-10-29.md (the L1 laptop run and the
step-stutter round; the old storage/advice-2026-10-29/ no longer exists, FEAT.154 summarises it), FEAT.154/223/300,
graphics_settings.gd, road_surface/road_stones/land_paint shaders, distance_dial.json, map_filler.gd, two perf_probe runs on arch.
Nothing was measured on the laptop; arch GPU is an RTX 3060 Ti, so only counts are used.

## F1. What the Laptop preset is (facts)
- Preset rows: render scale 0.67, frame cap 30, sun shadows off, props "near", classic trees, tree shadows off,
  Land detail "low" (1024-texel bake levels), **Fine ground off** (graphics_settings.gd:121). The auto renderer on an iGPU is Mobile.
- NOT in the preset (so whatever the user last chose or the default stays): Land mesh (adaptive), Land features (on), Barrier detail
  (auto = light on Mobile), Full textures, character textures, the dial (data/render/distance_dial.json, on, no tier), camera mode.
  So "Laptop" is not one cost level: check the user's renderer.cfg [mume3d] section on the laptop first.
- Consequence for today's roads: the road-stone parallax (10 steps within 14 units, 5 within 30) and the 24-read near detail
  run only with Fine ground ON (ground_fine_on, gate in land_near_detail). On a true Laptop preset they do not run per frame.
  What does run for roads without Fine: stones height field, pools (puddles) and kerbs, but inside the LAND BAKE (LAND_BAKE
  variant: road_paint -> road_pools / road_kerb in land_paint.gdshaderinc:191-200), i.e. once per baked texel, not per screen pixel.

## F2. Measured counts on arch (perf_probe, Laptop preset via throwaway XDG_DATA_HOME, Forward+ Vulkan, 1280x800 xvfb)
| view | window nodes | surfaces | materials | draws | primitives | render CPU ms | GPU ms (3060 Ti) |
|---|---|---|---|---|---|---|---|
| Bree, Old East Road (117089) | 9208 | 5464 | 581 | 1393 | 0.50 M | 0.4 | 1.4 |
| same, after 12 steps (moving, rooms built) | 9208 | 5464 | 581 | 1627 med, 2226 max | 1.55 M med, 2.95 M max | 0.6 (max 38 on a build frame) | 1.7 |
| Woody End Forest (local 3162) | 3352 | 1895 | 128 | 1501 | 2.00 M | 1.1 | 2.3 |
- Renderer CPU is tiny (~0.5-1 ms). Draw calls 1.4-2.2 k are modest for a CPU, but the primitive count swings 0.5 -> 3 M by view:
  the iGPU's vertex + fill load follows primitives and foliage overdraw, not draw calls.
- Scene weight: ~10.9 k nodes, 5.7 k MeshInstances in a Bree window, 2.8 GB static memory, 107 k objects.
- Step cost on arch: 4.2 ms median per step (own frame); load to settled 22-38 s (bake and rooms streaming; not a frame-rate issue).
- Caveat: perf_probe's frame_ms is vsync-paced here (17 ms); it says nothing about the laptop.

## F3. Evidence from the laptop's own L1 run (2026-10-29, Mobile, Intel ARL iGPU) - the best data we have
GPU ms p50 (dt p50): Bree 31 (38), zoom150 44 (47, 4887 draws), town first person 11 (15), walk 27 (30), open 12 (14),
**forest 56 (64, only 1485 draws)**. Walk: p50 59 ms, p90 189, max 700; "draw" waits named first in 772 long frames.
GPU throttled in 476 of 593 samples; clock avg 560 MHz (100-2100). So: GPU-bound in dense places, and the GPU clock itself is
the multiplier (power limit PL4, heat). Compatibility could not be compared (textureGather fails; FIX.317).
That was before FEAT.148 (compressed textures), the stutter fixes (read backs, panel cut), the dial, roads steps 1-2.

## Answer 1 - the likely bottleneck, in order
1. **GPU fill / shader on the iGPU, thermally throttled** (most likely, ~60% of the problem). Largest single item is the land fragment
   shader (docs/current/performance.md: 7014 cost 147 ms live, ~87 after shader fixes, ring 0 baked ~17-45). Land detail "low" keeps
   it baked, but cut faces, cover, light and the 8-ring clipmap stay live. Foliage/alpha overdraw is the next (forest = the worst L1 view
   at 56 ms with the fewest draws). Fine ground off removes the 24-read near detail and road parallax from the laptop.
2. **Geometry load that grows with the dial** (second): count_far trees x6, undergrowth x4, stones x3, filler extra_cap near 6000 ranks
   per mesh, cover budgets near 14000 clumps / 9000 grass clumps. `saving: true` trims visible_instance_count, but FEAT.300 (the
   per-tier load budget, a cheap far tree) is still OPEN; so zoomed-out/landscape views are the unbudgeted risk. L1 zoom150 already
   cost 44 ms GPU and 4887 draws before the dial existed.
3. **Main-thread streaming hitches** (third, these feel like stutter not low fps): room.build/sides/dressing, kit.mesh, gpu read-backs
   waiting on the GPU (fixed mostly by perf/step-stutter; check it is on main), the bake's chunk a frame, FrameBudget 6/12/3 ms.
   On a throttled GPU any read-back waits a whole queue.
4. **CPU scripts per frame**: ~106 scripts have _process but the heavy ones (MapFiller, GroundCover, MapWindow, cover) run under
   FrameBudget and tick at 0.25 s; I found no per-frame loop that scales with the map. Low suspicion. The third-person camera and
   dial follow are on branches (feat/third-person-camera 'WIP', dial-sides), not yet in main: cannot judge, probably cheap.
5. **Memory**: peak RSS 7 GB, VRAM 3.3 GB on a shared-memory iGPU (31 GB RAM) - not a limiter here, but texture bandwidth on shared RAM
   matters; keep "Full textures" off.

## F4. Things that look like waste (to verify on the laptop)
- Four DirectionalLights always in the scene (sun, rock_sun, open_sun, open_fill); three sit at energy 0 "shown at no strength"
  (map_lighting.gd:391-405, 1396, 1460) plus lantern omni and lantern spot always on. A zero-energy light still takes a slot in the
  forward light loop in Mobile (unverified in 4.7.2); the fix would be visible=false when 0 (but the code comments say it was kept on
  to avoid shader recompiles - keep that in mind: the shader programs depend on light counts).
- No MSAA/SSAO/glow/SDFGI are used (grep): the post pipeline is light, so render scale is the dominant resolution lever.
- Dial's `extra_cap` and cover `budgets` have a tier switch (near/normal/far) tied to props detail only; nothing ties them to frame time.
- Shader warm-up: cold start was 140 s of pipeline compile on Mobile (L1). Warm start was never measured; a first-run on a new laptop
  profile or a Mesa update re-pays this.

## Answer 2 - top 5 opportunities
| # | What | Expected gain | Cost | Risk | Changes the look? |
|---|---|---|---|---|---|
| 1 | **Adaptive resolution / dynamic render scale** around the 30 fps cap: drop scaling_3d/scale 0.67 -> 0.55 when GPU ms > 28 and raise back; the throttled clock (430-1450 MHz) makes a fixed scale either too slow or wasteful | high on the worst views (forest, zoom out): fill cost scales ~ with pixels, 0.67 -> 0.55 = ~-33% pixels | small (a controller reading viewport_get_measured_render_time_gpu) | low-medium (flicker if no hysteresis; FSR1 softness) | slightly softer in heavy views only |
| 2 | **Finish FEAT.300: a per-tier dial budget + cheap far tree**, and make the Laptop tier cap count_far (tree 6 -> 2-3, undergrowth 4 -> 2, extra_cap near 6000 -> 2500) | high for zoom-out/landscape and forest views (primitives 2-3 M -> <1 M); no effect on near views | medium (ticket already written, data in one JSON) | low | fewer far trees/stones when zoomed out on the Laptop tier |
| 3 | **Foliage cost**: kit tree LODs/impostors past ~40-60 units, no alpha-test overdraw far, shorter visibility range for side pieces and grass on "near" tier (FEAT.91 light barriers already on Mobile) | medium-high in forests (the worst L1 view) | medium (needs a probe on a forest room with hide_ rows) | medium (popping; FIX.552 just removed distance-hiding of trees because it jumped, so use LOD meshes not visibility) | far trees simpler |
| 4 | **Land shader live residue**: a "Land detail low" variant with the rooms loop, noise taps and cover reduced; measure with `--alt-land` and `--bake`; also freeze the bake chunk size so a walk does not re-bake more than N chunks (road stones/pools/kerbs add work per baked texel) | medium (ring 0 baked ~17-45 ms on the iGPU is still the biggest named item) | medium-high | medium (shader look regressions on cliffs/roads) | small if done as variant, none if only a bake-chunk cap |
| 5 | **Make the Laptop preset complete and guard the new road work**: add Land mesh / features / barrier / dial tier rows to the preset; ensure parallax stays Fine-only; if a laptop user turns Fine on, shorten parallax to 5 steps <8 units (third-person camera keeps the road under the feet inside the 14-unit full-step zone, a quarter of the screen) | small-medium (removes an unmeasured trap) | small | low | none on Laptop; slightly shallower road depth with Fine on |
Also cheap, tell-the-user items: fps cap 30 already helps heat; power profile "balanced" vs plugged-in; a cooling check (GPU throttled in 80% of L1 samples).

## Answer 3 - what to measure on the laptop (run one at a time, plugged in, same power profile, 60 s between runs)
First: `grep -A20 '\[mume3d\]' ~/.local/share/godot/app_userdata/"MUME · Room Playground"/renderer.cfg` - confirm it is really the Laptop preset
(ground_fine=false, land_detail=low, scale 0.67, fps 30), and `rendering_method` (Mobile expected).
1. Whole-scene table, same as L1, now with dial and roads (compare with F3):
   `S=$HOME/perf-1118; MAP=$(tools/store_paths.py map)`
   `tools/godot_slot.sh tools/headless_gpu_run.sh --out=$S/rp --method=mobile --size=1920x1080 --expect=Intel -- --script res://tools/render_probe.gd -- --map=$MAP --out=$S/rp --mode=igpu`
   Read events.txt / frames.csv per phase: `vp_gpu_ms` p50 = GPU time per frame (the limiter if > 30), `dt_ms` p50 = wall frame; if dt >> vp_gpu
   the main thread or the compositor is the limit; `draws` = draw calls; tmem/vmem = memory.
2. Where the GPU time goes in one place, A-B-A, under one clock (forest 3162 and Bree 117089, also --zoom=150 for the dial):
   `tools/godot_slot.sh tools/headless_gpu_run.sh --out=$S/fc --method=mobile --size=1920x1080 --expect=Intel --done='^FC done' -- --script res://tools/frame_cost_probe.gd -- --map=$MAP --rooms=3162,117089 --render-scale=0.67 --props=near --census=20 --measure=3`
   then once more with `--zoom=150`. Rows: `base` (noise = spread of the three bases), `sun_shadow_off`, `hide_*` (trees, props, sides: the cost
   of each class = base minus row), `surf_*_off` (land picture surfaces), `fine_off` (Fine ground; run with Fine ON by adding the
   `fine_off` row's setting, to price parallax/near detail), `lights_off`. `gpu=` is ms on the GPU, `prims`/`draws` are exact counts.
   Also `--bake --bake-detail=low --bake-repeat=3` (baked_ring0 vs live_ring0 = what the bake saves) and `--alt-land` for a shader change.
3. Walking hitches and who causes them (Bree then Fornost, as L1): `tools/godot_slot.sh tools/headless_gpu_run.sh --out=$S/walk --method=mobile --size=1920x1080 --expect=Intel --done='^FILLSTATS' -- --script res://tools/long_frames_probe.gd -- --map=$MAP --places=bree,fornost --label=laptop-1118`.
   Read: p50/p90/p99 ms, `over 50 ms`, and the owners of the worst frames (`draw` = waiting for the GPU, `room.build`/`room.sides` = CPU
   building, `gpu.readback` = read backs). MUME3D_FRAME_DETAIL=1 adds frame detail.
4. Thermal truth: each run writes gpu.csv (clock MHz, throttle flag); compare only runs with the same average clock. If the clock sits <700 MHz,
   the fix is cooling/power profile, not code.
5. In the live game (no probe): play the 3 views (Bree street, forest 3162, zoomed out) with Game > Graphics presets Laptop, then set
   Fine ground On and then Off, then render scale 0.5: write the fps seen. A gain from scale ~ proportional to pixels = fill-bound;
   no gain = CPU/main-thread bound.
Interpretation rule: GPU ms > 33 at 30 fps cap = GPU-bound; GPU ms < 20 but dt > 33 = main-thread/stream/compositor; prims > 2 M and low draws
= vertex/foliage; draws > 4 k = batching.
