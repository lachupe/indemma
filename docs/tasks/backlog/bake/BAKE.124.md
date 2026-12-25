---
id: "BAKE.124"
kind: "bake"
status: "done"
priority: "P1"
area: "feature"
renamed_from: ["FEAT.598"]
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.124 — Terrain facts in Python from elevation records and area pieces (1t)
## Goal and scope

Step 1t (95.5 s cold) already assembles the facts in Python. In `bake/facts/terrain_facts.py`, `run_elevation()`
calls `tools/terrain_facts.gd` for elevation records with no land and the height story off. Python's `generate()`
combines those records with the other sources and Python writes the JSON. Port the elevation calculation once,
sharing the underlying layout rules with BAKE.119. Keep the existing fact resolver. Part of FEAT.586.

## Acceptance

- 1t starts no Godot. Read the area masks from 1m (BAKE.132) and write terrain facts by ID and summaries by area.
  Keep these separate from step 2's reading facts.
  Preserve fact IDs, values, evidence, sources and which area owns a fact when masks overlap.
- Move the knowledge layer in `bake/land/knowledge.py` and both stage commands (5 and 7) to those pieces.
  Update recipe, manifest, verification, baseline and quick-world readers together. Keep the hand layer as an input.
- Use the old generated `terrain_facts.json` only for the parity comparison. Remove it from release outputs
  and file dependencies. Only final exporters write game binaries (ADR 0328).

## Validation

Set `work` to a prepared scratch run with the matching store and earlier steps through 1m complete.

```sh
python3 -m bake.step_folders try 1t --work="$work"
```

Compare the elevation records with Godot's and the assembled pieces with the old Python result for every area.
Check both stages with a changed elevation and an overlapping mask.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: feat/bake-598-terrain-facts
Implemented: Step `3l` (`bake/steps/layout_rooms.gd`, `bake/layout_rooms/transform_layout_rooms.py`, schema 14) emits `layout.elevation_groups` records once as `layout_elevation` pieces (single owner: `SpaceElevation.solve`, zero extra Godot time; BAKE.119 G4 owns `bake/layout_py/space_elevation.py`). Step `1t` (`bake/facts/terrain_facts.py`) runs in pure Python with no Godot, reading `area_mask` and `layout_elevation` pieces and writing `terrain_fact` (by ID) and `terrain_fact_area` (by area) pieces; deleted `tools/terrain_facts.gd`, removed `terrain_facts.json` from release outputs and file handoffs, and moved `knowledge.py`, `story_cache.py`, `window_regions.py`, `recipe.py`, `manifest.py`, `bake_inputs.py`, `world_bake.py`, `release.sh`, `baseline.sh`, and `height_quick_world.sh` to the store pieces.
Validation: Re-ran 3l and 1t; 47/47 elevation records and 0/885 fact diffs + 0/20 area summary diffs vs `sf-time/1t/out/terrain_facts.json`; `step_folders try 1t` exit 0 in ~2s (vs 95.5s cold Godot) with `1t/out/` empty and 2nd run 0 changed; touched Python unit and contract tests passing.
Next action: Owner merges into `feat/bake-batch-a` and runs batch gate + resumed bake.
Review round (fix/bake-598-review): the readers of the retired file read the pieces, the file routes are gone, 3l stamps its schema in the `layout_room` meta piece and 1t refuses an older one, a rule test holds the step order of every store read. Not rerun: a `try 3l` then `try 1t` on this branch (the next batch bake does it).
Blockers / unverified: none

## Refresh 2026-12-22

Landed 2026-12-13: e21c1a54a1. Step 1t runs from bake/facts/terrain_facts.py; "owner merges into feat/bake-batch-a" is done. It is part of every release bake since. Left: the shared proof of FEAT.586 (a bake without Godot): a cold bake compared, a one-room edit against a clean bake, an independent review.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
