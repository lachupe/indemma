---
id: "BAKE.125"
kind: "bake"
status: "done"
priority: "P1"
area: "feature"
renamed_from: ["FEAT.600"]
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.125 — Story-off settle input and rectangle census as pieces (4)
## Goal and scope

Step 4 (64.0 s cold) runs `tools/found.gd bake-input` with the world disabled. Port the settle and census
calculations to Python using the shared layout (BAKE.119). The release reads the spaces from the found
layer's `bake` data, leaving step 4's separate `bake_input.json` unused. Part of FEAT.586.

## Acceptance

- 4 starts no Godot. Read people and found data as pieces and produce keyed settle and rectangle census
  pieces with the height story off, independent of any previous world.
- Replace `settle_input.json` and `census_storyoff.json` in both stage commands (5 and 7) and their readers,
  including settling and `rect_parity` in `tools/world_bake.py`. Migrate the baseline and quick-world commands too.
  Remove the unused `bake_input.json` write and declaration. Preserve the spaces and paths from found (BAKE.130).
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

Scope note (2026-12-13): `tools/found.gd bake-input --out` (which updates `data/overlays/found.json`'s `bake` section) stays until FEAT.605 moves that reader; step 4 no longer runs `found.gd` or writes `bake_input.json`. Single-owner decision (2026-12-13 review): step `3l` (`bake/steps/layout_rooms.gd`) emits the layout's own storey, bridge, deck, under-bridge, afloat/over-by-hand, space claim/level, house_floor, land, and small_plate_reach decisions once as `layout_storey` and `layout_land` pieces; step 4 only reshapes `3l` and `3r` pieces into `settle_input` and `census_storyoff` (no rule decided in step 4).

## Handoff / resume

Updated: 2026-12-13
Commit: fix/bake-600-review
Implemented: Step `3l` (`bake/steps/layout_rooms.gd`, `bake/layout_rooms/transform_layout_rooms.py`, schema 13) emits Godot's own `layout.storey_rule`, `LayoutLand` (bridges, decks, under, afloat, over_by_hand), `SpaceRead.footprints` claims/levels, `layout.house_floor`, `layout.ground.at_cell`, `WayRules.small_plate_reach`, and `PlateRim.HOLE_MARGIN` once as `layout_storey` and `layout_land` pieces. Step 4 (`bake/inputs/bake_facts_step.py`) runs in pure Python with no Godot and zero rule copies, reading `layout_room`, `layout_storey`, `layout_land`, `room_fact` (failing loudly on any missing input) and writing `settle_input` and `census_storyoff` pieces. Removed the second-owner `bake/layout_py/storey_rule.py` and `plate_fit.small_plate_reach()`, and cleaned up stale `bake_facts.gd` references.
Validation: Re-ran 3l and 4; verified 0/23 settle_input diffs and 0/30,057 census_storyoff diffs vs Godot reference (cold and with prior data/world present); touched Python unit and contract tests passing.
Next action: Owner merges into feat/bake-batch-a and runs batch gate + resumed bake.
Blockers / unverified: none

## Refresh 2026-12-22

Landed 2026-12-13: 26e94bb0e1. The release has no step 4 any more; "owner merges into feat/bake-batch-a" is done. It is part of every release bake since. Left: the shared proof of FEAT.586 (a bake without Godot): a cold bake compared, a one-room edit against a clean bake. Reviewed before landing (the record did not say so): HOLD at cfda627bc4; the port was reworked since, no second verdict by name (<storage>/bake-split/neon/REVIEW-600-opus.md).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
