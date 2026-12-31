---
id: "FEAT.518"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# FEAT.518 — Heights on a 1/1024 grid, local re-solve, per-part stops and a tolerance compare: the spread of a height edit stops under a threshold
## Goal and scope

The user: "We likely need a way to stop spread when changes drip below certain threshold"; "we expect the blast radius of changes
to be rational and small"; on the four options: "I mean, literally all 4"; on the safety net: "I'd soften the rule to 'same holding
given threshold and deviations margin'". ADR 0260.

Owned paths: bake/solver.py (GRID, THRESHOLD, SLOPE_GRID, DEVIATION_MARGIN, SLOPE_MARGIN, STOP; same_planes_holding, on_grid, same_heights, drift, same_holding, parts,
gauss_seidel_parts, local_solve), bake/room_heights.py (first solve cold or local, gridded; river_spread and listen per part),
bake/story.py (silent rooms per part), tools/world_bake.py (stage-end grid, --heights-incremental), bake/snapshots.py
(stored_first_solve), tools/room_planes.py (planes on their grids), bake/water_verdict.py (reach levels on the grid),
tests/test_height_grid.py.

Fact and owner: no row yet (the heights' grid is a number format, not a fact the player sees); the one-owner rule is held by
tests/test_height_grid.py OneOwner.

## Acceptance

- Every room height, plane and reach level leaves its solve on its grid; nothing else rounds a height.
- A cold bake is deterministic (twice, equal).
- An incremental first solve holds as the cold one: no height differs by more than DEVIATION_MARGIN (same_holding()).
- No connected part's stop depends on another part.

## Validation

tests/test_height_grid.py and tests/test_solver.py; the solve-only probe (P1-P5) in the bake-model storage notes (PC-GRID).
The landing is a new baseline (floors move at most 0.5 mm once).

## Decisions and evidence

ADR 0260. Fable's review (FABLE-RIPPLE) argued for the grid alone; the user chose all four. Probe numbers: PC-GRID notes.

## Handoff / resume

Updated: 2026-12-05 (CET)
Commit: feat/pc-grid
Implemented: the four mechanisms and the safety net for the room heights and the room planes (room_planes.pcg per part / local
from solve.state); probe P1-P5 and the planes proof on the planes workers' edit.
Validation: tests/test_height_grid.py (11) + 185 related tests pass. Probe (PC-GRID notes): cold deterministic; a one-room edit
changes 45-455 gridded room heights within 10-35 cells (raw 369-2286 within 26-60); incremental first solve within 3/1024 of cold
in 25 cases; final heights after the later stages up to 0.5 off near bank edits (discrete flips inside the edit's radius);
planes: 25 of 21068 change within 7 cells (was 17863), incremental holds within the margins.
Next action: final merge with the piece-store workers (B1/B2): same_heights() as the heights/planes/levels pieces' compare, then
delete touched.py TOLERANCE/PLANE_TOLERANCE compares and the heights-sha seal; the stored first solve as a store piece.
Blockers / unverified: the final heights do not hold the margin inside a bank edit's radius (river/clamp/story choices near a
tie flip on a one-step difference of the first solve); mountain edits reach 34-35 cells (over the 32-cell margin); the stored first
solve and planes state live in a snapshot / solve.state, not yet store pieces. The stages after the solve (land, fine field, planes, surface) on gridded heights are judged in the combined
proof bake.

## Closing reason 2026-12-31

The grid and the stops per part are on main; ADR 0466 drops the local re-solve.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
