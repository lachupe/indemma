---
status: current
checked: 2026-12-19
---
# Performance track plan (2026-12-19)

Active plan for Goal 5 (Performance track), building on [loading-track.md](loading-track.md),
[room-build-track.md](room-build-track.md), and [shader-track.md](shader-track.md).

## Current checkpoint (2026-12-19 23:25 CET)

**Paused for landing, automated laptop verification tour, and user manual testing.**
Once all 6 queued branches below land on `main` and we have fresh numbers from the laptop tour and manual play, we will decide the next move (Item 5 / `FEAT.664` slice 5 and `PERF.142`).

### Landed on `main`
- **PERF.139**: procedural prop prefabs (`prepare_props`), bridge look prep in Loading, shared glow/lamp/window meshes.
- **PERF.145 / GPU wall**: eliminated `FrameStats` → `hud.layout()` → `Minimap.place()` periodic thrash (`+397` draws, `+9–20 ms` `after.other` every 250 ms); enabled `dynamic_scale=true` on `Laptop` preset (`0.7 → 0.5` when GPU-bound). Laptop steady play improved from `56.6 ms / 46.1 ms GPU` to `~28 ms / ~19 ms GPU` (39–45 fps standing, 0 `>600`-draw spikes).
- **PERF.154**: removed `FrameBudget.Mode.HOLD` 50 ms arrival stall (instant zone entry under `PlayPacing`), deferred `WorldTerrain` ground-mask build on zone entry and first world entry (`ask_later()` + `StartupWatch`), preloaded `CultureFloors.pictures()`, guarded `KitWarmer` on `KitLoad.reader.closed()` (0 KitLoad errors).
- **PERF.153**: closed (P-core pinning proved harmful on 15 W balanced laptop profile).
- **PERF.18 + PERF.143**: root-caused laptop `room.attach` 833–923 ms freezes (`warm_up="off"` in laptop `renderer.cfg`, now fixed to `"on"`); fixed `ShaderWarmup.flags()` + skip logging; converted 8 per-node material allocations to shared `MaterialLibrary` entries. (Floor `ShaderMaterial` sharing via Godot 4 `instance uniform`s ruled out — 43 scalar uniforms + 6 neighbor arrays exceed Godot 4's 16-uniform cap.)

### Gated, reviewed & queued with coordinator
- **FEAT.664** (`feat/perf-switches-launcher-1219` @ `cb785594cf`, no bake): all 6 `PerformanceSwitches` enabled by default + **Performance options** in Launcher Graphics settings + `performance_switches.gd` in `export_presets.cfg`.
- **PERF.149** (`perf/149-frame-attribution-1219` @ `1b5d9eee90`, no bake): 16 `FrameBudget` scopes across boot and `before.other`/`after.other`.
- **PERF.150** (`perf/150-lazy-hud-windows-1219` @ `1248f106c7`, no bake): lazy-built `TextDialogs`, `TradeWindows`, and `SettingsWindow` (+ 5 pages), deferring 3,357 startup HUD nodes (`6,520 → 3,163`).
- **PERF.138** (`perf/138-loading-meshes-1219` @ `f6d8a09092`, no bake): extended `BarrierPreload` worker to build all 1,347 `NatureKit`, `ImportedPieces`, `TownKit`, and `CaveKit`/`WallKits` meshes with far levels during Loading before Play opens.
- **PERF.156** (`perf/laptop-polygon-budget-1219` @ `4b757cbb56`, 22:00 CET bake): Laptop polygon & overdraw budget (`land_mesh=2`, `model_textures=low`, halved `near` cover/grass caps in `distance_dial.json`, tightened `cover_plan`, `LOD_PIXELS["near"]=6.0`).
- **PERF.2** (`perf/2-pool-sizing-1216` @ `8e3853a32a`, standalone bake): unified memory-bounded bake pool sizing and shared `slot_charge.py` ledger.

## Next stages (after landing & fresh measurements)

1. **Verify landed batch**: run off-screen laptop tour via `Laptop performance and shader tracks` + user manual test on laptop (`warm_up="on"`, all 6 switches on by default, `PERF.156` polygon budget, `PERF.150` lazy HUD, `PERF.138` preloaded meshes).
2. **Item 5 — `FEAT.664` slice 5 (`RenderingServer` room chunks)**:
   Hand static room geometry (floors, walls, shells, dressing, static props) directly to Godot's `RenderingServer` per spatial chunk instead of keeping thousands of scene-tree `MapRoomView` node trees (~1.15 MB/room in `FrameCache`), shrinking `MapRoomView` to only live interactive elements (doors, lights, mobs, labels, particles). Must preserve instant zone entry (no arrival hold).
3. **Item 6 — `PERF.142` (Ring-0 land tiles from bake)** and **`PERF.128`** (bake-time ready far LODs / mesh copies, replacing `PERF.138`'s Loading worker).
4. **Optional follow-up — `PERF.150` part 2**: lazy-build remaining Tier-1 HUD windows (`InventoryWindow`, `CharacterSheetWindow`, `SkillsWindow`, `LogSettingsDialog`, `LineFateDialog`, `GroupWindow`) if frame 0 / startup RAM still shows them.

## Topic acceptance

- Verify all six branch tips or their reviewed replacements on main before the combined tour. Reapply Laptop and confirm the effective settings. A legacy preset label alone does not establish that the new budgets ran.
- Compare the same Mobile East of Bree walk with dynamic scaling and balanced power. Record build, switches, shader warm-up time, total Loading, FPS, frame and GPU times, triangles, peak RAM and swap change. Separate warm-up differences from runtime gains.
- Check nearby scenery and walking by hand before choosing the next change. Keep network and transcript responsive and zone entry immediate. A faster tour with missing nearby scenery or an arrival hold fails.
