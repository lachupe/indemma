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
Commit: none
Implemented: nothing yet
Validation: none
Next action: start when the track takes it
Blockers / unverified: none
