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
review: {"reviewer": "Claude Opus 5.6 2bb7aae1 and 13095996 (test delta)", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "73460477fd", "verdict": "land", "check": ["test_shader_materials.py", "warm_pick_smoke", "warm_kinds_smoke", "variance_smoke"], "measured": "Mobile isolated cold start: 0 land misses loading scripts, 1 map miss on selection. Old preload pair requested inactive natural once, new requests it only at switch.", "source": "storage/perf/sky-reuse-1227/review-exit.md carries 25ec32cbba to this tip. storage/perf/sky-reuse-1227/review-land.md, storage/perf/sky-reuse-1227/land-final.json, storage/perf/sky-reuse-1227/results.md. Trailer on 25ec32cbba.", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/sky-reuse-1227@73460477fd"
worktree: "mume3d-sky-reuse-1227"
stage_note: "Official PLEASE LAND request 6bebfc013c36 from Shaders, 7/7 gate, 23 Python modules, all three drawn renderer checks, simulated save shutdown clean isolated and shared. No holds. See storage/perf/sky-reuse-1227/results.md."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-sky-reuse-1227", "branch": "perf/sky-reuse-1227@73460477fd", "started": "2026-12-27T14:18:08Z"}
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

## Independent review 2026-12-27 · 73460477fd · Claude Opus 5.6 2bb7aae1 and 13095996 (test delta)

- reviewer: Claude Opus 5.6 2bb7aae1 and 13095996 (test delta)
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 73460477fd
- verdict: land
- check: test_shader_materials.py, warm_pick_smoke, warm_kinds_smoke, variance_smoke
- measured: Mobile isolated cold start: 0 land misses loading scripts, 1 map miss on selection. Old preload pair requested inactive natural once, new requests it only at switch.
- source: storage/perf/sky-reuse-1227/review-exit.md carries 25ec32cbba to this tip. storage/perf/sky-reuse-1227/review-land.md, storage/perf/sky-reuse-1227/land-final.json, storage/perf/sky-reuse-1227/results.md. Trailer on 25ec32cbba.
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
