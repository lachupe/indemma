# 0466 — Heights sit on a 1/1024 grid, every solve starts clean and stops by connected part
Status: accepted
Date: 2026-12-21   Decided by: the user (2026-12-05)
Tags: bake, heights, solver, store   Tickets: FEAT.518

Note: Accepted (restates one accepted decision as it stands after its own later items; no new rule).

## Evidence
2026-12-05 (0260):
- "We likely need a way to stop spread when changes drip below certain threshold"; "we expect the blast radius of changes to be rational and
  small"
- "I'd soften the rule to 'same holding given threshold and deviations margin'"
- "we always start clean, from clean inputs. Changes only manifest themself from the first and further steps, when they arise"

## Decision
Owner of the numbers: `bake/shared/solver.py`. (all from 0260)
1. `GRID` 1024, `THRESHOLD` 1/1024. Every room height, bed, reach water level, plane h and the blended land leaves its solve on the
   grid, after the first solve and at the solve stage's end, through `on_grid()`, the only function that rounds a height
   (`tests/test_height_grid.py`). Plane slopes on 1/8192 (`SLOPE_GRID`). The next stage reads the gridded number, also in the same process.
2. **Every bake starts clean**: no warm start, no stored previous solution, no local re-solve.
3. Each connected part (the river spread, the silent rooms' listen, the story's silent rooms, the rooms sharing a planes row) is solved by
   itself with its own stop (`gauss_seidel_parts()`, `parts()`), never one stop on a whole-map maximum. The cold whole-map first solve
   keeps its fixed count.
4. Equality is "same holding": the same rooms, and no height differs by more than `DEVIATION_MARGIN` 3/1024 (`same_holding()`, report
   `drift()`), no slope by more than `SLOPE_MARGIN` 8/8192 (`same_planes_holding()`). `same_heights()`: two heights pieces (heights,
   planes, reach levels; no other kind) are the same when no value moved by the threshold or more.
5. The river profile and the clamps are continuous, with no band: rounding keeps order, so the grid never makes a river rise. "If the room
   has to be lower to let the river flow, it has to be lower."
6. The kept-steps test is `STEP_TIE` 1e-6 with no band; the story's wake is 1e-4. Near ties (within `STEP_BAND` = `DEVIATION_MARGIN`)
   are listed in the story's report.

## Why
The grid turns the last-bit tail into nothing and a far change into a rare one-step flip, so the change log shows what changed.

## Consequences
- A yes/no test at a near tie can move a height by far more than a grid step.
- Open: `same_heights()` wired into the store's compare for all three kinds, then the older tolerance compares deleted; the first solve as
  a store piece instead of a snapshot.
- What a kept height window is keyed by: [0291](0291-a-height-window-s-key-holds-per-room-exactly-the-values-its-solve-take.md). The land and
  planes tiles: ADR 0467.

## Replaces
- 0260: carried in 1-6. Dropped: decision 2's local re-solve and decision 6's stored `solve.state` with its window (bakes start clean, its
  item 8); decision 7's band on kept steps, faces, canyon walls and hand drops, and its 1e-6 wake (item 8; the code's `stands()` has no
  band); decision 3's STOP number THRESHOLD/16, a rule of the deleted local window (the code passes its own tolerances).

## Sources
ADR 0260; `bake/shared/solver.py`; `tests/test_height_grid.py`.
