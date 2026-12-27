---
id: "PERF.263"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "No land shader requested by script load, both variants available on demand."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "test_shader_materials.py and warm_pick_smoke"
deep_check: "Cold Mobile cache requests and warm_kinds_smoke"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "in-progress"
branch: "perf/sky-reuse-1227"
worktree: "mume3d-sky-reuse-1227"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-sky-reuse-1227", "branch": "perf/sky-reuse-1227", "started": "2026-12-27T10:38:51Z"}
---

# PERF.263 — Avoid asking the driver for the inactive outdoor land shader when scripts load
## Goal and scope

User, 2026-12-27 · “Keep going. Let Performance handle the freeze. I am still curious why we need to compile shaders every time. Can we cache more of it? And look for other expensive shaders we can simplify. Build, test, land.”

The laptop's verbose Mobile restart logged one shader cache miss while loading land_lit.tres even though it selected land_map. LandShaders preloads both generated export materials. In Godot 4.7.2 ShaderMaterial::set_shader requests a rendering RID. A bare Shader defers the request. Keep the saved materials for export only. LandShaders owns the variant selection.

## Acceptance

- Loading scripts requests neither land RID. Selecting one variant still lets the other be warmed and switched to later.
- Retain the release baker's materials and both census entries with identical needs (0477, 0478, 0561).

## Validation

warm_pick_smoke, warm_kinds_smoke, test_shader_materials.py and a cold Mobile renderer check with an isolated cache.

## Decisions and evidence

The earlier PERF.190 selection test covers the warm list only. Check material creation before that list runs.
