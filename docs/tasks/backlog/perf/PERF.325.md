---
id: "PERF.325"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Eliminate periodic 1.2-2.5 ms OrbitRig keep_out spikes and per-frame storey/group/var_to_str scans in settled views while keeping resting/cached room wake identical"}
worker_size: "medium"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "frame_state_smoke, local_spaces_smoke, instance_surround_smoke, and architecture_smoke"
deep_check: "60 s settled-view frame log at 8778, 6321, and 1607 comparing cave_shell, explorer.camera, explorer.light, and window scopes before and after"
track: "Performance track"
---

# PERF.325 — Eliminate standing-frame 3D world scans, OrbitRig 30-frame spikes, hidden-room processing, and uniform spam
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell".
Outcome: remove per-frame and sub-second CPU waste across 3D world subsystems when standing still—whole-storey `CaveShellDraw`/`CaveFormationDraw` string scans, `SideDraw` `OS.get_environment` & dictionary-hash polls, `PlaceCover`/`PlaceParticles` `var_to_str()` serialization, `WallFade` unguarded group hashing & global `holding` bug, duplicate `EdgeLayer.sync()` + $O(R \times E)$ `EdgeLayer.release()`, `OrbitRig.keep_out()` 30-frame 1.2–2.5 ms spikes, `MapExplorer.sweep_rock()` 0.3 s wildcard subtree walks, `SkyDome` per-frame `Sky.sky_material` dirtying, and 900+ hidden `RestingPool`/`FrameCache` rooms left enabled in `SceneTree`.
Depends on: none.
Constraints: runtime-only (`src/runtime/` and shaders — zero rebake; verify `python3 -m bake.needs` wakes zero steps). Visual output, wall/roof fading, camera keep-out height, rock lighting layers, and woken room colliders must match `main`.

Fact and owner: `side.rock_wall` (`src/runtime/rooms/side_pieces.gd:rock_wall`); `room.daylight` (`src/runtime/render/map_lighting.gd:own_daylight`).

## Acceptance

- `OrbitRig.keep_out()` invalidates on camera/target movement or world/room geometry version changes (`views_serial`, `GroundField.shaped_version()`, land version) rather than blindly every `KEEP_STALE_FRAMES = 30` frames while motionless, and skips `update_camera()` when `focus`, angles, zoom, and geometry stamps stand still.
- `RestingPool.put_to_rest()` and `MapWindow.hide_frame()` disable `process_mode` (and doorway `StaticBody3D` colliders per Fable design call 2), restoring them on `wake()` / `show_frame()`, and `AfloatBob` / `SkyDome` cloud drift stop dirtying `Node3D` transforms and `Sky.sky_material` every frame when invisible or underground (`MapLighting._fit_glow` moves off `RenderingServer.frame_pre_draw` to `Viewport.size_changed`).
- `CaveShellDraw.ask_near()` and `CaveFormationDraw.ask_near()` gate on `(frame, storeys, tile_cell)` with pre-parsed cell coordinates; `SideDraw` caches `OS.get_environment()` once, skips unchanged `clear_to` uniform writes, and replaces `crowned_rooms()` + `.hash()` with integer revisions.
- `PlaceCover.stale()` and `PlaceParticles.stale()` replace `var_to_str(detail_now())` with scalar/revision checks; `WallFade.fade_walls()` tracks `cap_faded` per `LocalSpaceRoot` (fixing the global `holding` bug) and replaces `get_nodes_in_group(STANDING_HOUSE).hash()` with a counter; `WorldTerrain` reads grid booleans directly instead of polling `get_shader_parameter` twice per frame.
- `EdgeLayer.sync()` runs once per frame only when dirty, `EdgeLayer.release(view)` releases a view's claimed edges in $O(1)$ instead of copying `_edges.keys()` and `.filter()`ing all edges, and `MapExplorer` updates `RenderLayers.set_rock` on `underfoot_rock` change and child addition rather than walking `find_children("*", "GeometryInstance3D")` every 0.3 s.

## Validation

- `tests/frame_state_smoke.gd`
- `tests/local_spaces_smoke.gd`
- `tests/instance_surround_smoke.gd`
- `tests/architecture_smoke.gd`
- Paired before/after settled-view frame scope measurements (`explorer.camera`, `explorer.fade`, `explorer.light`, `cave_shell`, `window`, `land`) at stops `8778`, `6321`, and `1607`.

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `src/runtime/world/camera_rig.gd:181, 344-348, 602-615`: `OrbitRig.keep_out()` forces a 96-sample height + rock `TriangleMesh` sweep (1.2–2.5 ms) every 30 frames while completely stationary.
  - `src/runtime/world/resting_pool.gd:41-54`, `src/runtime/world/map_window.gd:541, 746, 1345-1384`, `src/runtime/rooms/edge_layer.gd:199-247`, `src/runtime/bodies/afloat_bob.gd:18-27`: up to 900+ hidden resting/cached rooms stay `PROCESS_MODE_INHERIT` with active `StaticBody3D` colliders; `edges.sync()` runs twice every frame; `EdgeLayer.release()` is $O(R \times E)$ quadratic.
  - `src/runtime/world/cave_shell_draw.gd:46-113, 434-450`, `src/runtime/world/side_draw.gd:190-196, 249-255`, `src/runtime/world/place_cover.gd:135-160`, `src/runtime/world/place_particles.gd:110-126`, `src/runtime/world/wall_fade.gd:243-287`, `src/runtime/world/world_terrain.gd:315-316`, `src/runtime/render/map_lighting.gd:172, 964-971`, `src/runtime/render/sky_dome.gd:90-121`, `src/runtime/app/map_explorer.gd:851-860`.
- Design call 2 for Fable (`docs/plan/runtime-cpu-track.md`): confirm doorway `CollisionShape3D` disable/enable on `RestingPool` and `FrameCache` transitions.

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable confirms design call 2 (`RestingPool`/`FrameCache` `process_mode` + doorway collider toggling), then dispatch a fixer (may split into two commits/branches if large, one problem per commit).
Blockers / unverified: none
