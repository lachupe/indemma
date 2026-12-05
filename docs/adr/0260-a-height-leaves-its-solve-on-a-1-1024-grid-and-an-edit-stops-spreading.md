# 0260 — A height leaves its solve on a 1/1024 grid, and an edit stops spreading where its change falls under that threshold
Status: accepted
Date: 2026-12-05   Decided by: the user via the coordinator
Tags: bake, heights, solver, store, architecture   Tickets: FEAT.518

## The user's words
> We likely need a way to stop spread when changes drip below certain threshold

> we expect the blast radius of changes to be rational and small

> Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will show what changes.

On the four options put to them (1 re-solve locally from the stored heights in a growing area until updates fall below the
threshold; 2 stop early once heights settle instead of 120 fixed passes; 3 a fixed height grid at the solver's output as a rule of
the world; 4 a tolerance when comparing pieces):

> I mean, literally all 4

On the safety net:

> I'd soften the rule to 'same holding given threshold and deviations margin'

## Context
A one-room edit (a hand lift, a terrain change) moved 1185-1971 of 27579 room heights by some bits, the farthest 45-56 cells away
(worker B1's probe on the kept qHxj snapshot): the prior's pull halves a change every cell until it falls under the float's last bit.
Every moved bit wakes a piece downstream. Fable's review (the bake-model notes, "the ripple and the stop") recommended the grid alone
and warned that a warm or local start makes the result depend on the history of edits, so an incremental bake is no longer bit-equal
to a cold one; the user took all four options and softened the equality.

## Decision
One owner, `bake/solver.py`, holds the threshold, the margin and the four mechanisms:
1. **The grid (option 3).** `GRID = 1024`; `THRESHOLD = 1/GRID`. A room height leaves the first solve and the solve stage on it
   (`on_grid()`, the only function that rounds a height; tests/test_height_grid.py forbids another): room_heights after the first
   solve, world_bake at the solve stage's end (the heights, the land's copy, the beds). A room plane's h on 1/1024 and its slopes on
   1/8192 (`SLOPE_GRID`); a reach's water level on 1/1024. The next stage reads the gridded number, also in the same process.
2. **The local re-solve (option 1).** `local_solve()`: from the stored first solve (the last bake's, a piece of the bake store:
   `bake/solve_pieces.py`, read only in the trial mode `world_bake --solve-states`; a release starts every solve clean, the user 2026-12-05: "we always start clean, from clean inputs"; the room planes' solve state the same) only a window round the changed rooms is relaxed, the rest held; the window grows round
   each rim room that moved by the threshold or more, until none does. Changed rooms: those named, the new ones, and those whose own
   update from the stored heights is the threshold or more. A cold bake stays the whole solve from the prior, 120 fixed sweeps.
3. **The stop (option 2).** Sweeps stop when no node moves by `STOP` (THRESHOLD/16, so the error left is under a quarter of a grid
   step) inside a local window, and each connected part of the river spread, the silent rooms' listen and the story's silent rooms is
   solved by itself with its own stop (`gauss_seidel_parts()`, `parts()`); never one stop on a whole-map maximum, which would carry an
   edit to every part. The cold whole-map first solve keeps its fixed count.
4. **The tolerance compare (option 4).** `same_heights()`: two heights pieces (heights, planes, reach levels; no other kind) are the
   same when no value moved by the threshold or more.
5. **The safety net: "same holding given threshold and deviations margin".** An incremental result holds as the cold one when both
   hold the same rooms and no height differs by more than `DEVIATION_MARGIN` (`same_holding()`; `drift()` is the report: largest
   difference, how many differ, at the threshold, over the margin). The margin is 3/1024 (three grid steps), measured on the first
   solve: fifteen one-room edits differ from their cold solves by at most three steps, ten edits in a row by at most two (FEAT.518).

6. **The room planes (the same four).** tools/room_planes.py `pcg()`: each connected part of the rooms (rooms sharing a row) is
   solved by itself with its own stop; with a stored `solve.state` (the columns, the solve's own unrounded solution and its added
   rows) each round is solved in a window round the columns whose own update is over their threshold (h 1/1024, slopes 1/8192),
   grown round each rim room that moved, the rest held; the planes leave on their grids; `same_planes_holding()` is the safety net,
   h within DEVIATION_MARGIN and each slope within `SLOPE_MARGIN` (8/8192, measured on the planes workers' one-room edit). The
   stored state is unrounded: on the grid the slopes' rows leave a residue over their threshold in every room.

7. **Ties (the user: the river profile "If the room has to be lower to let the river flow, it has to be lower"; step limits and
   the story: "go with bands").** The river profile and the clamps are continuous (no band; rounding keeps order, so the grid never
   makes a river rise). A yes/no test of a step against its limit has a dead band, `STEP_BAND` (= DEVIATION_MARGIN): a step within it
   of its limit is on the limit and kept, the same in every run, and is listed as a near tie in the story's report; a face, a canyon
   wall or a hand drop within it under its need stands (`stands()`, the rows the story's solve holds). The story's sweeps
   wake a room that moved more than `STORY_WAKE` (1e-6; at 1e-4 they stalled where the wake stopped and a one-step input moved a
   statement's rooms by 0.5).

8. **Release bakes start clean (the user: "we always start clean, from clean inputs. Changes only manifest themself from the first
   and further steps, when they arise").** The bands (`STEP_BAND` in the kept steps and the face, canyon and drop rows) and the
   story's fine wake (`STORY_WAKE`) only protect the stored-state trial mode (`world_bake --solve-states`, `solver.TRIAL`);
   a release keeps the old tests (STEP_TIE 1e-6, no band, wake 1e-4). The grid, the per-part stops, the near-tie report and the
   planes per part hold in both. An incremental trial is compared with a cold run in the same mode.

## Why
The user's: the spread should stop "when changes drip below certain threshold" and the blast radius be "rational and small", so
the change log shows what changed. The grid turns the last-bit tail into nothing and a far change into a rare one-step flip; the
local solve and the per-part stops keep the work and the waking near the edit.

## Consequences
- Incremental is no longer bit-equal to cold: equality is "same holding" under the threshold and the margin, checked by
  `same_holding()` and reported by `drift()`.
- The first landing is a new baseline. Not only half a grid step: on the kept snapshot the grid alone (release mode, gridded vs not)
  moves 4070 of 27579 final heights by more than half a step, up to 1.27, where a later yes/no test (a face, a kept step) sits at a
  near tie.
- Still to do in the final merge with the piece-store workers: wire `same_heights()` into the store's compare of the heights,
  planes and levels pieces, then delete touched.py's TOLERANCE and PLANE_TOLERANCE compares and the heights-sha seal
  (bake/tile_keep.py); the stored first solve as a store piece instead of a snapshot.

## Alternatives considered
Fable: the grid alone, every solve whole and cold (cold == incremental by construction); not chosen, the user took all four.

## Sources
FEAT.518; bake/solver.py; tests/test_height_grid.py; the bake-model notes (FABLE-RIPPLE, PC-B1 section 4, PC-GRID) in the storage folder.
