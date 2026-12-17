---
id: "FIX.964"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-06
Commit: fix/variants-1206
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: measurement only (tools/variant_census.py)
Validation: python3 tools/variant_census.py; tests.test_variant_census
Next action: first, move CATALOGUE_ONLY into asset_list.py so `unused` and the census agree; then a per-kit decision list for the user
Blockers / unverified: the user's nod on the design (needs a bake; workers do not bake)
