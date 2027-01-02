---
id: "PERF.329"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce TileStore instances/placements decode, GroundHeight.land_at_point sampling, and rain/blizzard CPU particle frame time with byte-identical native/GDScript twins and GDScript height rules kept intact"}
worker_size: "large"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "tile_store_smoke, crowd_smoke, minimap_source_smoke, native_fallback_smoke, and vocab_parity_smoke"
deep_check: "Paired Bree and forest streaming + blizzard/rain frame CPU measurements with native twin parity verified byte-for-byte"
track: "Performance track"
---

# PERF.329 — Move TileStore instances and placements to NativeBands (-O3 -flto), sample raw GroundHeight buffers in GDScript, and move WeatherView off CPUParticles3D
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell".
Outcome: accelerate runtime tile unpacking, height sampling, and weather particles without a rebake: add C++ `NativeBands` twins for `TileStore.instances()` (16 byte-plane passes), `TileStore.placements()` (12 passes), and whole-section `geometry()`; hoist un-inlined GDExtension C-API `.size()`/`begin()`/`end()` calls in `minimap_edges.cpp` and `crowd_clearance.h` and build `native/` with `-O3 -ffp-contract=off -fno-fast-math` + LTO (`-flto`); sample cached `PackedFloat32Array` / `PackedByteArray` buffers in `GroundHeight.land_at_point()` / `cut_bits()` / `lattice()` **in GDScript** instead of 4–7× `Image.get_pixel()` calls per point; and replace `WeatherView`'s 2,400–3,400 `CPUParticles3D` (+ 7.5 s synchronous `preprocess` burst) with a zero-CPU shader/GPU representation across Forward+, Mobile, and Compatibility.
Depends on: none.
Constraints: **Standing user rule (`docs/plan/performance-handover-0102.md`): `"Park c++ move for now"` for height rules — `GroundHeight` stays in GDScript, never moved to C++!** Also check `python3 -m bake.needs` before editing `src/shared/map/tile_store.gd` or `src/shared/map/height/ground_height.gd`: if touching `src/shared/` wakes a bake step's code hash, either keep the runtime buffer/native hook outside bake-hashed files or coordinate with the next planned bake! Native `band_body` methods keep exact parity with their GDScript twins (ADR 0361).

Fact and owner: `tiles.store` (`src/shared/map/tile_store.gd:decode_tile`); `land.plate_cut` (`src/shared/map/height/ground_height.gd:plate_rect`).

## Acceptance

- `NativeBands` (`native/band_body/`) unpacks `TileStore` `instances` and `placements` (and batches `geometry` section calls) with exact parity against the GDScript twin on valid, truncated, and malformed tiles (`tile_store_smoke` and `native_fallback_smoke` green).
- `minimap_edges.cpp` caches `sides.size()` and `arcs.size()` outside loops, `crowd_clearance.h` wraps `props`/`doors` pointers once outside the outer loop, and `native/` CMakeLists build Release with `-O3 -ffp-contract=off -fno-fast-math` and `CMAKE_INTERPROCEDURAL_OPTIMIZATION ON` while keeping `crowd_smoke` and `minimap_source_smoke` exact.
- `GroundHeight` (`land_at_point`, `cut_bits`, `lattice`) stays in GDScript and reads pre-extracted `PackedFloat32Array` height data and `PackedByteArray` cut bits with zero `Image.get_pixel()` calls or per-sample `PackedFloat32Array` allocations, giving identical heights everywhere.
- `WeatherView` replaces CPU-integrated `CPUParticles3D` (and its 7.5 s synchronous `preprocess` burst on `fall_beyond()` restarts, plus unconditional clear-weather material alpha writes) with the GPU / stateless wrapping vertex-shader design chosen by Fable (design call 5), warmed in `ShaderWarmup` so zero shaders compile in play (ADR 0478).

## Validation

- `tests/tile_store_smoke.gd`
- `tests/crowd_smoke.gd`
- `tests/minimap_source_smoke.gd`
- `tests/native_fallback_smoke.gd`
- `tests/vocab_parity_smoke.gd`
- Paired before/after measurements on `TileStore` decode, `GroundHeight.land_at_point` batch sampling, and rain/blizzard frame CPU + `fall_beyond()` doorway transition time.

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `src/shared/map/tile_store.gd:467-513, 616-702`: `instances()` runs 16 GDScript byte-plane passes + per-row `Quaternion`/`pow`/`Transform3D`; `placements()` runs 12 passes + un-resized `.append()` loops; `geometry()` crosses FFI per mesh batch.
  - `native/band_body/src/minimap_edges.cpp:18-27` (~220k un-hoistable GDExtension C-API `.size()` calls), `crowd_clearance.h:8-35` (6 C-API calls/point + `std::sqrt`), `native/band_body/CMakeLists.txt:20` & `native/mumecore_godot/CMakeLists.txt:34` (`-O2` overriding `-O3`, no LTO).
  - `src/shared/map/height/ground_height.gd:246-254, 369-372, 682-699`: 4–7× `Image.get_pixel()` calls + `PackedFloat32Array` heap allocation per height sample.
  - `src/runtime/render/weather_view.gd:26-61, 126-129, 200-285`: 2,400 rain / 1,600–3,400 snow `CPUParticles3D` with `preprocess = 7.5` synchronous main-thread stalls on `restart()` and clear-weather per-frame `albedo_color.a` writes.
- Design calls 5 and 6 for Fable (`docs/plan/runtime-cpu-track.md`): confirm stateless wrapping vertex shader on `MultiMesh` for `WeatherView`, check `python3 -m bake.needs` before touching `src/shared/map/` files, and evaluate unlaned C++ `PlanJob`s (`RoomPlans.lane`) + `EarlyPicture` `early_ms` threshold as follow-up slices if needed.

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable records design calls 5 and 6 (and recommends splitting into 2–3 sub-commits/slices if large: `band_body` tiles+flags, GDScript `GroundHeight` buffers, `WeatherView` shader).
Blockers / unverified: none
