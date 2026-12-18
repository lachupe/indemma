---
id: "FIX.964"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/964-catalogue-only-unused-1217"
assignment: {"session": "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e", "machine": "archalpha", "started": "2026-12-17T14:53:36Z"}
---

# FIX.964 — 186 installed models are drawn by nothing (the asset list counts them as named): place, mark superseded or reject, by kit
## Goal and scope

186 of 950 installed pieces are drawn by nothing, but `tools/asset_list.py unused` reports 1 because a piece named only by the catalogue listing `model_doors:models` counts as `named`. Largest kits: rustic-timber-stone 32, arcane-workshop 20, forgotten-temple 17, demon-dungeon-wall 15, stone-towers-garden 15, outpost-forge-watchtower 8. Two things to fix: the asset list counts a catalogue listing as a user (so the unused number lies), and each dead kit needs a decision per piece (skill indemma-place-assets: place, mark superseded or reject; ask the user before retiring).

Fact and owner: new: `side.variant` (which model a side piece draws), today decided in the game by `SideDraw.variant_from()` from a list in `SideDraw.MODEL_OF`; ADR 0133 is the rule it must follow.

## Acceptance

- `asset_list.py unused` includes pieces named only by catalogue listings (one shared list with `tools/variant_census.py`, not two).
- Each kit above has its pieces placed by a rule or hand line, marked superseded, or rejected with the user's word.
- model-requests.md and room-kinds.md C.2 match.

## Validation

python3 tools/variant_census.py; python3 tools/asset_list.py unused; tests.test_asset_list; quick_gate.

Named checks: tests/test_asset_list.py asserts that `asset_list.py unused` counts pieces named only by catalogue listings, with one list shared with variant_census.py.

## Decisions and evidence

Measured 2026-12-06 with tools/variant_census.py against the asset list built from the main checkout's world. Per-kit lists: run the tool. Pieces of the prop-kind `any` lists count as `may` (413) even where the game's hash may never pick them; a per-model pick count needs `tools/model_usage.gd` (25 min) or a Python port of PropLooks.any_piece: not done.

2026-12-17 (old bugs batch 22): step one done. `tools/asset_list.py` owns `CATALOGUE_ONLY`, and `status_of` ignores those labels, so a piece named only by a catalogue listing is `unused`. `tools/variant_census.py` reads the same list. A second catalogue had joined since 2026-12-06: `model_stand_ins:models` (data/render/model_stand_ins.json, written by tools/model_stand_ins.gd for every model file, places nothing) named 378 pieces and hid 168 of the dead ones; it is in the list. Measured against the list of release 51001e5a69: 172 of 972 installed pieces are drawn by nothing (rustic-timber-stone 30, arcane-workshop 19, stone-towers-garden 15, demon-dungeon-wall 14, forgotten-temple 13, outpost-forge-watchtower 7, then kits of 5 or fewer). `asset_list.py unused` shows the new count once land.sh rebuilds the list.

2026-12-17 (review rework): the catalogues had also hidden pieces the game draws without naming them: 9 stair and slope pieces it picks by their `way` row (NatureKit.way_pieces(), RoomWaysBuilder.pick_model()). `asset_list.picked_by()` is now the one place that knows the attribute pickers: `way` rows (not hand_only; stairs only with a slope) and `entrance.looks` (model_pool.pieces_of()); a piece one of them may return is `named` by "picker way KIND" / "picker entrance LOOK". Checked, not pickers: `gem` (hand lines name the piece), `tree`, `hangs`, `folk`, `gain` (facts of a piece already chosen), murals (by name from the art's picture). The census's fallback for lists built before this fix is gone. Against release 51001e5a69: 163 of 972 pieces unused.

## Handoff / resume

Updated: 2026-12-17
Commit: fix/964-catalogue-only-unused-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: measurement (tools/variant_census.py); one CATALOGUE_ONLY list in tools/asset_list.py, used by `status_of` and the census; attribute pickers through `asset_list.picked_by()`
Validation: python3 tools/variant_census.py; tests.test_asset_list (a made-up row picked by attribute is never unused); tests.test_variant_census
Next action: a per-kit decision list for the user (place by a rule or hand line, mark superseded, or reject), kit by kit from `python3 tools/variant_census.py`
Blockers / unverified: the user's nod on the design (needs a bake; workers do not bake)
