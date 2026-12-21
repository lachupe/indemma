# 0352 — Found refresh and readings sides are authoring tools, not release bake steps
Status: superseded by 0462
Date: 2026-12-13
Tags: bake, architecture   Tickets: FEAT.605

## Context

`bake/release.sh` historically listed two steps at the start of a release bake:
- Step `1` (`tools/found_refresh.sh`, running Godot `tools/found.gd refresh`), which mutates tracked `data/overlays/found.json` in place.
- Step `1s` (`tools/readings_sides.py`), which mutates tracked `data/overlays/readings_sides.json` in place.

In practice:
1. Every real release path already skipped both steps: `tools/land.sh` always passed `--no-found`, trial bakes (`--out=DIR`) forced `found=0`, and `bake/step_folders.py` excluded `1` and `1s` via `OUTSIDE` because they violate ADR 0346 (mutating tracked files under `data/`).
2. Running them inside `bake/release.sh` was actively broken once the piece store was introduced: `bake_store_driver begin` runs first and ingests `found.json` and `readings_sides.json` into the piece store, and downstream transformers (`2..3r`) pass `--no-ingest`, so any mutation by `1`/`1s` was invisible to the store.
3. `data/overlays/found.json` has a single designated writer (`tools/land_package.sh` / manual `tools/found_refresh.sh` before landing), and both files are already freshness-gated before landing (`tests/found_fresh_smoke.gd`, `tests/test_readings_sides.py`).
4. Porting `found_refresh` (`SpaceRules` + `FoundTool` + `FoundReview` + `BakeAnswer`, ~5,550 LoC of GDScript) solely to keep a skipped authoring step inside `release.sh` is unnecessary for getting the release bake off Godot.

## Decision

1. **Remove steps `1` and `1s` from the release bake**: delete `"1"` and `"1s"` from `bake/recipe.py` `RELEASE_STEPS`, remove them from `bake/step_folders.py` `OUTSIDE`, and remove the step `1`/`1s` block and dead `--no-found` flag from `bake/release.sh` and `tools/land.sh`.
2. **Run a fast read-only freshness preflight at release start**: before `bake_store_driver begin`, `bake/release.sh --run` executes `python3 -m bake.layout_py.found_fresh --map="$map"`, which refuses to start if `data/overlays/found.json` is missing, lacks `bake`, has a stale `bake.layers` stamp, was made from other inputs than now (its header's rules hash, `rule_inputs` and `layout_inputs` against the same fingerprints taken of the code and the shipped layers; Codex review 2026-12-13), or carries baked land/placement data, or if `data/overlays/readings_sides.json` disagrees with `bake/inputs/readings_sides.py build()`.
3. **Keep `tools/found_refresh.sh` and `tools/readings_sides.py` as authoring tools**: authors and `tools/land_package.sh` continue running them before committing changes to map/overlays; they are not part of the release bake.

## Consequences

- `bake/release.sh` no longer mutates any tracked file under `data/overlays/` and no longer starts Godot for step `1`.
- A stale `found.json` or `readings_sides.json` fails fast and loudly before the bake store ingest begins instead of being silently used or overwritten mid-bake.
- Porting `SpaceRules` / `FoundTool` authoring verbs off Godot is cleanly decoupled from removing Godot from the release bake.
