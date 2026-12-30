---
id: "FIX.964"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "No released file is unused: the census no longer takes a list of all models as a use"}
topic_plan: "self"
fast_check: "tests/test_asset_list.py tests/test_asset_census.py tests/test_release_closure.py"
deep_check: "landing gate"
landed: "df6e65653bcb 2026-12-30"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)"]
review: {"reviewer": "Opus reviewer a97998145d632aa84 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "db4221e26af2", "verdict": "land", "check": ["test_asset_census.py"], "source": "storage/topics/bugfixing-1230/review-312.md", "landed": "df6e65653bcb 2026-12-30", "held_by": ["Opus reviewer a97998145d632aa84 (independent, read only)"], "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: a review of what landed (it judged db4221e26af2, the work is df6e65653bcb) \u00b7 planned: scenario \u00b7 No released file is unused: the census no longer takes a list of all models as a use"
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

## Decision 2026-12-30 (the user), and the numbers corrected

The user, 2026-12-30, about the unused models: 'How comes that we have 87 murals we dont use? IS this todays numbers?' and 'Do we push them into the runtime? It'd take them out into assets.' So: a piece nothing draws leaves the release set and stays in the library (tools/assets.py retire; reversible), as ADR 0457 point 5 and ADR 0254 already say. Numbers, read without a run: the asset list (release 7faf72b0cd, 29 Dec 05:31, before the two bakes after it) says 205 unused, but 86 of its 87 murals hang in rooms: data/props/murals.json names a wall's picture, and asset_list.py looks only for the piece's name (mural_...). Only other-tall-manwe is named by no row. Of the 135 other pieces it lists (unused or rule-only) 115 ship: 79 carry 'FEAT.507 list a ... out of the release on the user's word' (381 files, 40 MB), 30 'list c, made for us and not wired: the user binds or drops it' (90 files, 33 MB), 6 other (4 with no mark, FEAT.683, FEAT.612). asset_census.py calls them all used, because data/render/model_stand_ins.json, a list of every model, names them and a bake tool names that list. To do: (1) asset_list.py counts a mural by its picture; (2) asset_census.py takes the catalogue-only lists as no use, as asset_list.py does; (3) count again on the present world; (4) retire what is still unused of lists a and c, the reserved uses FEAT.612 and FEAT.683 stay; (5) the game starts and no piece is asked for that is gone. Scripts: storage/topics/bugfixing-1230/murals_used.py, unused_shipped.py.

## Independent review 2026-12-30 · fb886824cfb1 · Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)

- reviewer: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: fb886824cfb1
- verdict: hold
- check: test_asset_census.py
- remaining: a drawn door's low variant is taken out of the release; untrue marks; split from FIX.2208
- source: storage/topics/bugfixing-1230/review-304.md
- holders: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · df6e65653bcb · Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)

- reviewer: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: df6e65653bcb
- verdict: land
- check: test_asset_census.py, test_asset_list.py
- remaining: 176 files nothing draws are still in the release: the user decides retire or bind
- source: storage/topics/bugfixing-1230/review-304.md
- held_by: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- answers: the hold at fb886824cf: the drawn door's two files are back and the census follows such a door by rule; the marks are true; split from FIX.2208
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-30

The user, 2026-12-30, asked what should happen to the 176 files nothing draws that still ship (recommended: take out of release, they stay in the library): 'Take out of release'. To do: retire them from the release set, no bake.

## Independent review 2026-12-30 · 9a6adf943978 · Opus reviewer a97998145d632aa84 (independent, read only)

- reviewer: Opus reviewer a97998145d632aa84 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 9a6adf943978
- verdict: hold
- remaining: seven retired models are used (hand items, light_of); the asset list must read both
- source: storage/topics/bugfixing-1230/review-309.md
- holders: Opus reviewer a97998145d632aa84 (independent, read only)
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · db4221e26af2 · Opus reviewer a97998145d632aa84 (independent, read only)

- reviewer: Opus reviewer a97998145d632aa84 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: db4221e26af2
- verdict: land
- check: test_asset_census.py
- source: storage/topics/bugfixing-1230/review-312.md
- held_by: Opus reviewer a97998145d632aa84 (independent, read only)
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
