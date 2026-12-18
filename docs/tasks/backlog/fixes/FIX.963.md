---
id: "FIX.963"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.963 — Side meshes draw one model each: a side's variant is chosen by a rule (words, culture, state, hand), not a single list
## Goal and scope

Every side mesh the bake lays draws one to three models in the game, picked by a hash of the edge alone (`SideDraw.variant_from`), with no room words, culture, state or hand: `fence` 9,726 pieces are 75% split-rail and 25% wattle everywhere; stone, tuft, scree, log, wall, step, rubble, ice, wall_broken, fence_fallen have exactly one model. ADR 0133 (accepted) says variety is chosen by fit, the room's words, a hash of the room, with a hand choice winning; side meshes do none of it, and a model for a mesh goes into eight lists (`bake/side_pieces.py` MESHES, GROW, LONG_MESHES; `bake/side_census.py` LINEAR; `src/runtime/world/side_draw.gd` stand-in map, MODEL_OF, LINEAR; `tools/side_closers_census.py`), which is why nobody adds variants. Root cause to remove: a variant is a field of the piece decided once in the bake (from the course's kind, the room's culture, desolation state and the hand), the game only draws it, and the mesh families live in one table both sides read.

Fact and owner: new: `side.variant` (which model a side piece draws), today decided in the game by `SideDraw.variant_from()` from a list in `SideDraw.MODEL_OF`; ADR 0133 is the rule it must follow.

## Acceptance

- `tools/variant_census.py` shows no side mesh with 3+ installed candidate models drawing one model for more than 60% of its pieces, except where a rule names the reason.
- A fence of a hobbit farm, an elven garden, a ruined orc yard and a plain road differ by rule; the same room draws the same model after a rebake; a hand line wins.
- One table lists the side mesh families; adding a model touches that table only (a contract test forbids the old lists).

## Validation

python3 tools/variant_census.py (before and after, same world); a contract test that no mesh name is listed outside the one table; quick_gate; the landing's bake and a picture check by the verifier (not a worker bake).

Named checks: a new test: test_side_variant_table.py (to be written by the fix: no side mesh name is listed outside the one table, and no family with 3+ installed models draws one model for more than 60% of its pieces without a named rule).

## Decisions and evidence

Measured 2026-12-06 on the release bake: see `docs/tasks/backlog/fixes/FIX.964.md` for the unused models. Candidates for fence: rustic_fence_* (8 pieces, only the prop kind fence_run draws them), rustic_fence_broken, rustic_fence_picket_gate, dungeon_iron_fence_spiked_*, m1121l_*, next_post_rail_fence_run, EmaceArt EA03_Fence_* (released, no piece). The prop kind `fence_run` already follows ADR 0133 (any lists, culture and state tags); the sides do not. Do not widen MODEL_OF with more duplicates: that is a weighted default again.

## Re-check 2026-12-17 (old bugs batch 22): still real, not started

On origin/main c2edf61d5d, the game still chooses the variant: src/runtime/world/side_draw.gd `variant_from()` hashes the edge or the position over `MODEL_OF`, and fence is still 75% split rail and 25% wattle. side_pieces.bin has no variant column, and the mesh lists are still spread over several files.

Order of work (ADR 0331):
1. One table of the mesh families (a data file) that the bake, side_draw.gd and the censuses read, plus a contract test against the old lists.
2. A variant column in side_pieces.bin, written by the bake and read by the game; the game's hash goes.
3. The fence rule (course kind, culture, desolation state, a hand line wins).

Fewer dead models to choose from after FIX.964 step one: `python3 tools/variant_census.py` lists them by kit.

## Handoff / resume

Updated: 2026-12-17
Commit: fix/variants-1206
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: measurement only (tools/variant_census.py)
Validation: python3 tools/variant_census.py; tests.test_variant_census
Next action: step 1: one mesh family table with a contract test; then the column; then the fence rule
Blockers / unverified: needs a coordinator bake for the column

## Decision 2026-12-11: the carrier is a variant column in the bake (ADR 0331)

The user, 2026-12-11 (trackc-decide-1211), chose: the bake decides each side piece's variant and writes it as a column of `side_pieces.bin`; the game only draws it; one table of mesh families (not new mesh names per family). Fence is the first family. Next action: implement per the Goal and scope; needs a coordinator package's bake. The design blocker is lifted.
