---
status: current
checked: 2026-12-19
---
# Performance track plan (2026-12-19)

Active plan for Goal 5 (Performance track), building on [loading-track.md](loading-track.md),
[room-build-track.md](room-build-track.md), and [shader-track.md](shader-track.md).

## Landed / queued baseline (2026-12-18 to 2026-12-19)

- **Landed on `main`**:
  - **PERF.139**: procedural prop prefabs (`prepare_props`), bridge look prep in Loading, shared glow/lamp/window meshes.
  - **PERF.145 / GPU wall**: eliminated `FrameStats` → `hud.layout()` → `Minimap.place()` periodic thrash (`+397` draws, `+9–20 ms` `after.other` every 250 ms); enabled `dynamic_scale=true` on `Laptop` preset (`0.7 → 0.5` when GPU-bound). Laptop steady play improved from `56.6 ms / 46.1 ms GPU` to `~28 ms / ~19 ms GPU` (39–45 fps standing, 0 `>600`-draw spikes).
  - **PERF.154**: removed `FrameBudget.Mode.HOLD` 50 ms arrival stall (instant zone entry under `PlayPacing`), deferred `WorldTerrain` ground-mask build on zone entry and first world entry (`ask_later()` + `StartupWatch`), preloaded `CultureFloors.pictures()`, guarded `KitWarmer` on `KitLoad.reader.closed()` (0 KitLoad errors).
  - **PERF.153**: closed (P-core pinning proved harmful on 15 W balanced laptop profile).
- **Queued with coordinator**:
  - **FEAT.664**: all 6 `PerformanceSwitches` enabled by default + Performance options in the launcher's Graphics settings (`feat/perf-switches-launcher-1219`).
  - **PERF.2**: unified memory-bounded bake pool sizing and shared `slot_charge.py` ledger (`perf/2-pool-sizing-1216`).

## Next stages, in order

### 1. Kill remaining freezes and stutters (General + Laptop)
1. **PERF.18 (`ShaderWarmup` completion + `room.shell` 3.2 s spike)**:
   Format-23 hypothesis was refuted (`room_tiles.bin` has 0 format-23 batches; rooms 1 and 284 drew formats 7 and 39, already in `warm_kinds.json`). Find why `ShaderWarmup` did not complete before play in `laptop-trace-1219` and trace the single-room 3.2 s `room.shell` arrival spike.
2. **PERF.143 — Share materials (678 code materials → ~79 shared kinds)**:
   Eliminate per-room/per-node `ShaderMaterial.new()` / `material_override` copies (`RoomAttach.ground_material()`, props, sides) through `MaterialLibrary`, cutting batch breaks, RAM, and late pipeline compiles.
3. **PERF.149 + PERF.150 — Boot time & `before.other`**:
   Cut the 11–13.5 s boot before Loading starts and 2–3 s frame 0 (+5,600 HUD nodes, +320–520 MB) by lazy-building HUD windows on first open and naming `before.other`/`after.other`.

### 2. Push Laptop from ~21 fps walking to 30+ fps (Laptop-specific)
4. **Laptop polygon & overdraw budget** (details below — cutting `~318k` tris on `Laptop` without looking bare):
   - **`land_mesh` on `Laptop`**: switch `Laptop` preset from `"adaptive"` (`Ring0Tiles` `SUB=4`, up to 8,192 tris/tile) to `"2"` or `"1"` (already a built-in `GraphicsSettings.LAND_MESH_CHOICES` setting) and/or reduce `LandRings` grid density on `Laptop` (`96×96` → coarser ring grid, cutting ~50–80k terrain tris).
   - **Ground cover & near grass (`CoverClutter` / `GrassClutter`)**: on `props="near"`, `distance_dial.json` still allows 8,000 cover + 5,000 × 28-blade grass clumps (`cover_plan.gd`: `reach=56`, `grass_reach=30`, `grass_share=0.8`). Lowering `near` clump/grass caps (~50%), trimming `grass_reach` (30 → 22), or using a lighter 12–16 blade grass clump on `near` cuts ~60–100k triangles and heavy fragment overdraw while keeping the player's room and immediate surroundings lush.
   - **Model & character texture tier on `Laptop`**: `Laptop` currently inherits `model_textures="high"` and `character_textures="medium"`; dropping `Laptop` to `"low"` / `"medium"` relieves shared iGPU memory bandwidth and swap pressure.
   - **Room window radius / far LODs**: `DrawReach` `WINDOW_CELLS["near"]=5` (112 rooms) and `LOD_PIXELS=2.0` keep full-detail meshes far from the camera; raising `LOD_PIXELS` on `near` switches distant props/trees to cheaper far LODs sooner.
5. **FEAT.664 slice 5 — `RenderingServer` room chunks**:
   Hand static room parts to `RenderingServer` per chunk instead of keeping thousands of scene-tree `MapRoomView` nodes (~1.15 MB/room in `FrameCache`). Cuts both RAM/swap (laptop was 3–5 GB into swap) and walking CPU time (`158 ms` step), and ends multi-second room pop-in while standing still.

### 3. Eliminate background churn (General)
6. **PERF.142** (ring-0 land tiles from bake + zone map in Loading — stops `LandBake` running 85 s in play) and **PERF.138 / PERF.128** (ready far LODs and mesh copies in Loading/bake).
