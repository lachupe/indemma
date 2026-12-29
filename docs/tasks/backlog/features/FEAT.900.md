---
id: "FEAT.900"
kind: "feature"
status: "open"
priority: "P1"
area: "world/camera"
renamed_from: []
owner: "Camera 900"
verification: {"scenario": "Wheel zoom eases smoothly, at_rest waits on zoom and lead, pace-smoothed follow cuts 4 Hz ripple, Reduce camera movement disables automatic camera motion"}
topic_plan: "self"
fast_check: "travel_zoom_smoke,view_modes_smoke,menu_smoke"
deep_check: "map_smoke,body_scale_smoke,first_person_smoke,third_person_camera_smoke"
review: {"reviewer": "indemma-reviewer-medium (3e796cb4-8bd3-4137-938d-ba6d2a1ce50b)", "model": "inherit", "day": "2026-12-29", "sha": "41f4cb8124", "verdict": "land", "check": ["travel_zoom_smoke", "view_modes_smoke", "menu_smoke", "map_smoke", "body_scale_smoke", "wave5_ux_smoke", "input_routing_smoke", "architecture_smoke"], "source": "storage/small-fixes-1225/review-900-pre2.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Camera 900"]
stage: "handed-over"
branch: "feat/camera-smoothness-1229@41f4cb8124dba59af156887f7aef85a64543c2f6"
worktree: "mume3d-cam-smooth"
stage_note: "Two pre-Godot reviews LAND, landing gate PASSED in 139 s (11/11 smokes, 12/12 Python)"
assignment: {"session": "Camera 900", "name": "Camera 900", "machine": "archalpha", "worktree": "mume3d-cam-smooth", "branch": "feat/camera-smoothness-1229@41f4cb8124dba59af156887f7aef85a64543c2f6", "started": "2026-12-29T15:52:58Z"}
---

# FEAT.900 — Camera smoothness: explicit wheel zoom, at_rest coverage, pace-smoothed follow, and Reduce camera movement
## Goal and scope

Request: the user, 2026-12-29, following Fable's review of `FEAT.726` (`storage/small-fixes-1225/review-726-fable.md`): chose option 2 to build all four camera smoothness follow-ups now.

Outcome:
1. **Zoom & look-weight in `OrbitRig.at_rest()` + high-view-only `follow_response()` gate**: `at_rest()` waits on zoom easing, `TravelZoom` settling, and pace lead; `follow_response()` tightening (`12 -> 22`) applies only to high view outside fights (leaving third person and fights at `12`).
2. **Explicit wheel intent + single zoom owner + smooth ~100 ms wheel zoom**: `OrbitRig` emits `zoom_requested` for wheel/pinch notches, stacking rapid notches cleanly from `zoom_target()`, and eases `camera.size` smoothly (`~100 ms` 90% settle), snapping on cuts/reset/pan.
3. **Pace-smoothed follow**: during steady same-direction high-view runs, camera focus moves smoothly at mean step velocity with a subtle forward lead (capped at 0.4 rooms, zeroed on reversals/zigzags), cutting 4 Hz whole-screen stop-go while letting the figure hop smoothly inside the frame.
4. **"Reduce camera movement" switch**: one checkbox under `Settings > Camera & View` (`reduce_camera_motion`, default off) that forces high view to `One height`, third-person walking camera to `Off`, disables `CombatCamera` framing and camera shake, and disables pace-smoothed follow, restoring the player's saved preferences when turned back off. Also saves settings on `reset_view()`.

Depends on: `FEAT.726` (landed `a7b8d6d8ea21`).

## Acceptance

- Wheel notches ease `camera.size` smoothly (~100 ms) rather than jumping in one frame, stack cleanly on rapid scrolling, and never fight `TravelZoom`.
- `OrbitRig.at_rest()` returns false while wheel zoom, `TravelZoom`, or pace lead is easing, and true once settled; `follow_response()` stays at `12.0` in third person and fights.
- Steady same-direction high-view runs advance smoothly with a capped forward lead and drop lead to zero on reversals/zigzags and at rest.
- `Settings > Camera & View > Reduce camera movement` disables automatic height changes, third-person walking zoom, combat framing, camera shake, and pace-smoothed follow without erasing saved preferences.

## Validation

- `tests/travel_zoom_smoke.gd`, `tests/view_modes_smoke.gd`, `tests/menu_smoke.gd`, `tests/map_smoke.gd`, `tests/body_scale_smoke.gd`, `tests/first_person_smoke.gd`, `tests/third_person_camera_smoke.gd`, `tests/camera_keep_out_smoke.gd`.

## Independent review 2026-12-29 · 41f4cb8124 · indemma-reviewer-medium (3e796cb4-8bd3-4137-938d-ba6d2a1ce50b)

- reviewer: indemma-reviewer-medium (3e796cb4-8bd3-4137-938d-ba6d2a1ce50b)
- model: inherit
- day: 2026-12-29
- sha: 41f4cb8124
- verdict: land
- check: travel_zoom_smoke, view_modes_smoke, menu_smoke, map_smoke, body_scale_smoke, wave5_ux_smoke, input_routing_smoke, architecture_smoke
- source: storage/small-fixes-1225/review-900-pre2.md
- recorded_by: unregistered
