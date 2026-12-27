---
id: "BAKE.228"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "af654083-97a6-5dbc-ba28-41be259894a9"
verification: {"measurement": "Goblin-town tiles CPU side by side with equal results"}
topic_plan: "self"
fast_check: "tests/test_cave_shell_blocks.py"
deep_check: "Every task of Moria and Goblin-town replayed old against new"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-228-1227@519b23528e"
worktree: "mume3d"
stage_note: "Review findings fixed; the tests catch the wrong bounds tried again by hand. 216 task results equal. Goblin-town tiles 21-23 % less CPU side by side; hidden ways on small storeys no longer clearly slower. Holds BAKE.226 and 227. Open: step 7k's time in a bake."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "af654083-97a6-5dbc-ba28-41be259894a9", "machine": "archalpha", "worktree": "mume3d", "branch": "perf/bake-228-1227@519b23528e", "started": "2026-12-27T04:27:28Z"}
---

# BAKE.228 — Step 7k reads every line and room of a storey for points that only a third of them can be nearest to
## Goal and scope

Request: "raw performance of the baking" and "send more tasks to antigravity" (the user, 2026-12-26).
`bake/cave_shell/field.py`: `nearest()` reads every row of its table (segments, rectangles, circles) for a block of
points and keeps the least; `in_blocks()` cuts a grid into runs of 512 points along its rows, so one block spans the
whole storey. On Goblin-town's largest storey only a third of the rows can be the nearest of a compact block.
Outcome, two parts, same bytes:
1. `nearest()` drops the rows that cannot be the least: with the block's middle c and half diagonal R, a row whose
   distance at c is more than the least distance at c plus 2 R (and a margin of 1e-6) is never the nearest, since all
   three readers change by at most the way moved. Few rows or few points: read all, as now.
2. `in_blocks()` reads a two-dimensional grid larger than a block in squares of about 22 x 22 points, and puts the
   numbers back in the grid's order. A point's numbers are the same in every block already (test_cave_shell_blocks.py).
Excluded: `melted()` rows (its rounding keeps every row part of the number), sums over the rooms, BAKE.212, BAKE.213.
Depends on: BAKE.227 (same file).
Fact and owner: none new.

## Acceptance

- Every task of Goblin-town and Moria gives the same result as before.
- Goblin-town's tiles take at least 12 % less CPU, old and new run side by side.

## Validation

tests/test_cave_shell_blocks.py with a direct comparison (points on, inside and far off the shapes, ties, one point,
empty tables, distances past FAR), tests/test_cave_shell.py, tests/test_cave_shell_ways.py.

## Decisions and evidence

Prototype storage/bake-review-1221/bake-226/cull.py: 129.3 s -> 113.2 s with part 1, 105.8 s with both, equal hash.

## Handoff / resume

Updated: 2026-12-27
Implemented: nothing in the repository
Next action: build on perf/bake-227-1227 once it is reviewed
Blockers / unverified: none

## Note 2026-12-27

perf/bake-228-1227 @ 96b1e451a1 (off 7e14542b9d): triangle-inequality culling in field.nearest() (all callers: segment_rows, rect_rows, ring_rows) and 2D square tiling (side = int(sqrt(BLOCK))) in field.in_blocks(). All 216/216 Goblin-town + Moria task hashes match frames_227_final.txt (frames_228.txt). Side-by-side Goblin-town tiles 0 CPU (sbs_228.txt): pair 1 122.99s -> 95.12s (-22.7%), pair 2 118.66s -> 94.04s (-20.7%). Rented landing gate on vast-9950x exit 0 (34/34 Godot, 118/118 Python, 0 failed).

## Review 2026-12-27

Hold at 96b1e451a1: numbers right, tests do not guard the bound, NaN hidden, small storeys 10-17 % slower without a size floor of 5,000 rows x points. Back with the Antigravity worker. Review: <storage>/bake-review-1221/review-228.md

## Note 2026-12-27

Review fixes on perf/bake-228-1227 @ 519b23528e: CULL_MIN=5000 (rows*points >= 5000), np.isfinite(least) guard, updated nearest()/in_blocks() docstrings, tight 2R diagonal bound tests for all 3 readers (verified 1R/1.5R/1.9R/x-only mutations fail, culling asserted active) + non-finite table tests. test_cave_shell_blocks/test_cave_shell/test_cave_shell_ways 162/162 OK; test_look_ahead + test_step_folders OK on arch; 216/216 task hashes match frames_227_final.txt (frames_228_final.txt); rented landing gate PASSED in 41s (34/34).

## Measured in the bake 2026-12-27

Measured in real bakes on arch, 2026-12-27, nb2 (02:48) against nb3 (15:06), both a full step: 7k 894 s to 358 s, processor time 5,698 s to 2,335 s (user and system). BAKE.226, 227 and 228 together; the map and other cave changes differ between the two bakes, so the output is not compared byte for byte here (that was shown on 216 tasks before).
