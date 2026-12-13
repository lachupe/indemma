---
id: "FEAT.600"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.600 — Story-off settle input and rectangle census as pieces (4)
## Goal and scope

Step 4 (64.0 s cold) runs `tools/found.gd bake-input` with the world disabled. Port the settle and census
calculations to Python using the shared layout (FEAT.599). The release reads the spaces from the found
layer's `bake` data, leaving step 4's separate `bake_input.json` unused. Part of FEAT.586.

## Acceptance

- 4 starts no Godot. Read people and found data as pieces and produce keyed settle and rectangle census
  pieces with the height story off, independent of any previous world.
- Replace `settle_input.json` and `census_storyoff.json` in both stage commands (5 and 7) and their readers,
  including settling and `rect_parity` in `tools/world_bake.py`. Migrate the baseline and quick-world commands too.
  Remove the unused `bake_input.json` write and declaration. Preserve the spaces and paths from found (FEAT.605).
- No step needs these three files. Only final exporters write game binaries.

## Validation

Set `work` to a prepared scratch run through 3r with the matching store, including 2p's people.

```sh
python3 -m bake.step_folders try 4 --work="$work"
```

Compare all settle records and census rectangles with the story-off Godot reference, including with a previous
world present. Compare settled floors and rectangle parity results for both stages.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: feat/bake-600-step4
Implemented: Step 4 (`bake/inputs/bake_facts_step.py`) runs in pure Python with no Godot, reading `layout_room`, `layout_space`, `room_fact`, `people`, `props_room` pieces and writing `settle_input` and `census_storyoff` pieces. Shared `bake/layout_py/storey_rule.py` (reusable by FEAT.599 L4) and `bake/ways/plate_fit.py:small_plate_reach()`. Deleted `bake/steps/bake_facts.gd` and `--facts`/`--census` from `found_tool.gd` while preserving `found bake-input` (`FEAT.605`).
Validation: 0/23 settle_input key diffs and 0/30,057 census_storyoff room diffs vs Godot reference (9.3s Python vs 64.0s cold Godot); Python unit and contract tests passing.
Next action: Owner merges into feat/bake-batch-a and runs batch gate + resumed bake.
Blockers / unverified: none
