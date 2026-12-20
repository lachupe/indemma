---
id: "PERF.156"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "agy-perf-1219"
verification: {"measurement": "Fewer triangles and lower GPU frame time on the matched Laptop walk"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "graphics_settings_smoke checks Laptop and switching back to Balanced"
deep_check: "Matched Mobile East of Bree tour and manual near scenery check"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71"]
stage: "package"
branch: "perf/laptop-budget-1220@50907bb7d3"
stage_note: "Landing gate 5/5 Godot and 13 Python modules passed. Replacement request b9dbc175d5c8 needs 8t bake."
worktree: "mume3d"
assignment: {"session": "01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "name": "agy-perf-1219", "machine": "archalpha", "worktree": "mume3d", "branch": "perf/laptop-budget-1220@50907bb7d3", "started": "2026-12-20T08:00:00Z"}
---

# PERF.156 — Laptop polygon and overdraw budget: coarser land mesh, low model textures, tighter near cover/grass caps and LOD reach

## Goal and scope

Request: the user, 2026-12-19, approving item 4 of `docs/plan/performance-track.md` ("Sounds VERY good. I also thought about tweaking with defaults this morning. Go on with your plan").
Outcome: cut triangle count and fragment overdraw on the `Laptop` preset (`props="near"`) without making the player's room look bare:
- `PRESETS["laptop"]`: `land_mesh: "2"`, `model_textures: "low"` (reset cleanly when switching presets; legacy configs without `model_textures` still match `"laptop"`).
- `data/render/distance_dial.json` (`near` row): halve ground cover and grass clump caps (`clump: 4000`, `grass: 2500`, `clump_kind: 1200`, `model: 100`, `model_kind: 40`).
- `src/runtime/render/cover_plan.gd` (`near` tier): tighten cover and grass reach/share (`reach: 44`, `tuft_reach: 30`, `share: 0.45`, `grass_reach: 22`, `grass_share: 0.55`).
- `src/runtime/render/draw_reach.gd`: raise `LOD_PIXELS["near"]` to `6.0` so distant props and trees switch to cheaper far LODs sooner.

## Acceptance

- `GraphicsSettings.PRESETS["laptop"]` sets `land_mesh = "2"` and `model_textures = "low"`, and switching away resets them.
- `distance_dial.json`, `cover_plan.gd`, and `draw_reach.gd` apply the tightened `near` budgets.
- `tools/quick_gate.sh` and `tools/handover_check.sh` pass; laptop off-screen tour measures reduced triangle count and GPU frame time on the `Laptop` preset.
