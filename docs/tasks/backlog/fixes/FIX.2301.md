---
id: "FIX.2301"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
track: "House kit track"
verification: {"scenario": "Disjoint fractional rooms preserve the outer wall while genuine stacked rooms still suppress it"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_side_city_stacked tests.test_city_ring"
deep_check: "Landing gate and baked town ring census after integration"
stage: "in-progress"
branch: "fix/rv-stacked-town-30"
worktree: "mume3d-rv-stacked-town-30"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stacked-town-30", "branch": "fix/rv-stacked-town-30", "started": "2026-12-30T02:08:28Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
review: {"reviewer": "ringreview", "model": "gpt-6.3-astra", "day": "2026-12-30", "sha": "6d66be414f21", "verdict": "land", "check": ["test_side_city_stacked.py"], "source": "storage/topics/rv-outdoor-28/dec30/review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
---

# FIX.2301 — side_city stacked_town: integer cell check falsely suppresses outer edges on disjoint fractional rooms
## Goal and scope

Request: Filed from House Kit Proofreader Pass 3B (`HKP-P3B-3`) per House kit worker (`bc410bdf`, msg `d4dd72b9ba0c`): file as a `FIX` ticket; no code edits before this evening's bake.
Outcome: Replace the integer cell check in `bake/side_pieces/side_city.py:119-129` (`stacked_town()`) with actual XY rectangle overlap (matching `Settlement.town_stacked()` / `RectIndex.rects_overlap()`). Exclusions: no code edits before this evening's bake; runtime `Settlement.town_stacked()` is already clean (confirmed bake-only in Pass 3C).
Depends on: none
Constraints: Preserve existing stacked-town suppression for genuinely overlapping upper-storey rooms and neighbouring-across-side rooms.

Fact and owner: `world.rooms_moved` (owner `bake/edges/frames.py:world_moved`)

## Acceptance

- `side_city.stacked_town()` checks actual XY rectangle overlap instead of integer cell membership via `cells_of()`, so disjoint fractional-cell rooms sharing an integer cell (e.g. `3918` vs `17890` and `3932` vs `102589`) do not falsely suppress outer town edges.
- A half-cell room directly above a lower room in the same integer cell does not falsely report the lower room underneath as standing across `side` on the `probe` (`oz != z`) check.
- Regression tests added in `tests/test_side_city_stacked.py` cover both cases.
- `tests/test_side_city_stacked.py` and `tests/test_city_ring.py` pass.

## Validation

- Fast regression tests: `tests/test_side_city_stacked.py`, `tests/test_city_ring.py`.
- Bake-only discrepancy; runtime `tools/found_gd/rooms/settlement.gd:29-42` already matches exact XY overlap via `RectIndex.rects_overlap()`.

## Decisions and evidence

- Proofreader Pass 3B (`HKP-P3B-3`, `MEDIUM`, `NEW`, recorded in `storage/topics/house-kit-proofread-1229/findings.md`): `bake/side_pieces/side_city.py:119-129` checks `column.get(cell)` via `cells_of()` instead of XY rectangle overlap.
- Live pairs across `data/world/edges.json.gz`: `14` `CITY` pairs falsely trigger `oz > z` (`6` in `space:rivendell-2` with `town_edge: "low_wall"`, `6` in `space:fornost-erain`, `2` in `space:the-dwarven-halls-of-the-blue-mountains`), including `3918` (`[220.0, -6.5, 221.0, -5.5]`, `z=0`) vs `17890` (`[219.5, -6.5, 220.0, -5.5]`, `z=1`), and `3932` (`[217.5, -6.5, 218.0, -5.5]`, `z=0`) vs `102589` (`[218.0, -6.5, 218.5, -5.5]`, `z=1`).
- Confirmed **bake-only** in Proofreader Pass 3C: `tools/found_gd/rooms/settlement.gd:29-42` (`Settlement.town_stacked()`) calls `laid.taken_by()` (`src/shared/map/map_layout.gd:248-260`), which uses exact `RectIndex.rects_overlap()` (`src/shared/map/rect_index.gd:62-64`) with `probe` strictly outside `rect`.
- Present on both `origin/main` (`146bda4fbd`) and `origin/integration/house-kit-bake-1229a` (`7f15ec2fcd`).
- Deferred until after this evening's bake per `bc410bdf` (`d4dd72b9ba0c`).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: none (filed for post-bake fix)
Implemented: none
Validation: unverified (filed only; no code changes)
Next action: fix and gate after this evening's bake
Blockers / unverified: deferred until after evening bake per bc410bdf d4dd72b9ba0c

## Independent review 2026-12-30 · 6d66be414f21 · ringreview

- reviewer: ringreview
- model: gpt-6.3-astra
- day: 2026-12-30
- sha: 6d66be414f21
- verdict: land
- check: test_side_city_stacked.py
- source: storage/topics/rv-outdoor-28/dec30/review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
