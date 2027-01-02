---
id: "PERF.324"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Fable runtime CPU"
verification: {"measurement": "Reduce standing crowded-room CPU in bodies.entity_view, bodies.nameplate, and bodies.steady_label to near zero while stationary with identical visuals"}
worker_size: "medium"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "label_kinds_smoke, dial_settled_smoke, and architecture_smoke"
deep_check: "Settled crowded view frame scopes (bodies.entity_view, bodies.nameplate, bodies.steady_label) before and after on the test machine"
track: "Performance track"
implementers: ["0e3bba12-b4e9-5f31-b2cb-4f2002981f2c", "Fable runtime CPU"]
stage: "in-progress"
branch: "perf/settled-frames-324"
worktree: "mume3d-far-inputs"
assignment: {"session": "0e3bba12-b4e9-5f31-b2cb-4f2002981f2c", "name": "Fable runtime CPU", "machine": "archalpha", "worktree": "mume3d-far-inputs", "branch": "perf/settled-frames-324", "started": "2027-01-02T11:38:54Z"}
---

# PERF.324 — Stop settled-frame figure, skeleton-modifier, and label CPU churn (BodyHold, BodyLife, GripReach, LabelKinds)
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell".
Outcome: eliminate steady-state per-frame CPU churn across living figures, resting corpses, skeleton modifiers, nameplates, and exit/place labels while stationary, without changing drawn scale, label positions, or combat/walk animation timing. Spatial overlap indexing while moving stays in `PERF.244`.
Depends on: none (`PERF.244` covers moving-view label overlap box indexing separately).
Constraints: runtime-only (`src/runtime/bodies/`, `src/runtime/world/room_corpses.gd` — zero rebake; verify `python3 -m bake.needs` is empty). Preserve `PERF.208`'s dirty-input rule (`DialFollow.frame()` and `dial_frame()` stay in step) and `RoomCorpses.hold_resting()` sizing parity.

Fact and owner: `figure.gait` (`src/runtime/bodies/entity_view.gd:stop_moving`); `DialFollow` / `LabelKinds` (`src/runtime/bodies/label_kinds.gd`).

## Acceptance

- `BodyHold.to(factor)` returns immediately without allocating `Dictionary`/`Array` instances or writing child `Node3D` `scale`/`position` when `factor` matches `held` and no child was added or externally repositioned.
- `LabelKinds.world_per_pixel(camera, point)` uses a per-frame cached camera position, forward axis, projection mode, and viewport height rather than calling `camera.global_transform.affine_inverse()` 150–400+ times per frame; unscaled font string dimensions are cached per label until text or font size changes.
- `SteadyLabel` and `Nameplate` (including settled corpse plates in `RoomCorpses._rest()`) perform no per-frame `_process` transform/modulate work when hidden or when camera, subject position, cover, and dial state are unchanged, and reappear at the exact same scale and lift when inputs change.
- `BodyLife` and `WeaponProps.GripReach` set `SkeletonModifier3D.active = false` whenever their weights (`breathe`, `daze`, `weight`) are zero, and off-screen `RetargetedBody` dual-skeleton evaluation follows Fable's design call (`docs/plan/runtime-cpu-track.md`, design call 1).
- Standing crowded-room CPU time in `bodies.entity_view`, `bodies.nameplate`, and `bodies.steady_label` drops measurably on matched before/after inputs.

## Validation

- `tests/label_kinds_smoke.gd`
- `tests/dial_settled_smoke.gd`
- `tests/architecture_smoke.gd`
- Paired before/after settled crowded-room frame scope measurement on the test machine.

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `src/runtime/bodies/entity_view.gd:926-948` & `src/runtime/bodies/body_hold.gd:26-48`: up to 53 `EntityView` nodes call `sizing.hold()` -> `BodyHold.to(factor)` every frame with no `is_equal_approx(factor, held)` guard (unlike `src/runtime/world/room_corpses.gd:355`), causing ~50 `Dictionary` + ~450 `Array` allocations and ~200 `Node3D` transform dirties per frame while stationary.
  - `src/runtime/bodies/steady_label.gd:29-30, 115-153`, `src/runtime/bodies/nameplate.gd:202-238`, `src/runtime/world/room_corpses.gd:367-368`, and `src/runtime/bodies/label_kinds.gd:257-299`: `SteadyLabel` uses `HIDDEN_SCALE = 0.0001` instead of `visible = false`, keeping `_process` active; `Nameplate` never disables `_process` when hidden and is forced `PROCESS_MODE_PAUSABLE` on settled corpses; `world_per_pixel()` computes `camera.global_transform.affine_inverse()` 1–3× per label per frame; and `screen_box()` calls `font.get_multiline_string_size()` on static text on every camera-move frame.
  - `src/runtime/bodies/body_actions.gd:503-508`, `src/runtime/bodies/body_life.gd:47-51`, `src/runtime/bodies/weapon_props.gd:130-169`, `src/runtime/bodies/retargeted_body.gd:18-31`: `BodyLife` and `GripReach` leave `SkeletonModifier3D.active = true` at zero weight across all 52 figures, and dual ~65-bone retargeted skeletons tick at full rate off-screen.
- Design call 1 for Fable (`docs/plan/runtime-cpu-track.md`): confirm off-screen `RetargetedBody` throttling rule (idle/non-moving figures only, snapping pose on screen re-entry).

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable records design call 1, then a fixer implements and measures settled crowded-room frame scopes before and after.
Blockers / unverified: none

## Note 2027-01-02

Fable, 2027-01-02: measured in the user's play log of today: bodies.entity_view 73-90 us, bodies.steady_label 21-58 us, bodies.nameplate under 10 us a standing frame. First slice on perf/settled-frames-324 (e32f22dbd0): BodyHold.to() without allocations or repeated writes, world_per_pixel() by a dot product.
