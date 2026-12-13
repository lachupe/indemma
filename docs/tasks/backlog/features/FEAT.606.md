---
id: "FEAT.606"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.606 — Move the existing props writer into the release recipe
## Goal and scope

`tools/bake_props.gd` dumps word-rule inputs. `tools/props_bake.py` decides the room contents in
`plan()` and writes `data/overlays/props.json.gz`. Migrate that writer into one Python release step
and port the word input calculation. Part of FEAT.586.

## Acceptance

- Register a single tag in `bake/recipe.py`, `bake/folders.json` and `bake/release.sh` before its consumers.
  Declare readings, rules, registry, hand overrides and other inputs. Store the decisions by room. Remove
  the Godot dump, separate layer writer and any dependence on the previous generated layer.
- Remove generated props from ingest and the input lists in `bake/inputs/overlay_defaults.py` and
  `bake/bake_inputs.py`. Feed overlay consumers from pieces and game readers from the final binary.
  Replace the layer digest in `tests/test_props_layer_fresh.py` and the old bake input checks with freshness
  based on the step's reads and pieces. Verify a changed rule, reading or hand edit reaches the affected rooms.
- Retire the stale-layer rebuild and commit in `tools/land.sh` and the no-world-bake `phase_props` path
  in `tools/land_package.sh`. A props-only change must reach the same step and its consumers.
- FEAT.606 owns which props a room gets. PERF.36 owns their inclusion in room tiles and runtime loading.
  When 8t takes props it consumes these pieces without deciding them again. Only final exporters write binaries.

## Validation

There is no props tag today. Use `props` as the proposed tag and update this command if registration chooses
another. After registration set `work` to a prepared scratch run with all preceding steps and their store current.

```sh
python3 -m bake.step_folders try props --work="$work"
```

Compare per-room props, variants, removals and hand overrides with the old writer's decoded layer.
Exercise both landing cases and verify neither invokes `tools/props_bake.sh` or commits generated props.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

See `tools/lib/props_dump.gd`, `tools/props_bake.sh` and [PERF.36, Ownership](../perf/PERF.36.md#ownership-2026-12-11).

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none
