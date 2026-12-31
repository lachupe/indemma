---
id: "BAKE.118"
kind: "bake"
status: "done"
priority: "P2"
area: "perf"
renamed_from: ["PERF.151"]
owner: "unassigned"
verification: {}
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.118 — Study the bake's single-core steps: where a 12-core bake runs at one core or less, and how to run them in parallel or faster
## Goal and scope

Request: the user, 2026-12-18, on the release bake bake1217zk (started 2026-12-17 22:00, still running at 00:20): "Do I see that right -
one bake takes like 2 hours already?", then "Why does it take so long??", then "We need to study the algorithmics of both points you
mentioned - how can we run them in parallel, how can we speed them up.", then "I guess our slots systems started to work. And this
specific part probably still runs on one core and didn't lock others?", then "File a ticket - study bakes single core processes, name
the exact ones with timings, date and other observations."
Outcome: a study of every bake step that runs at one core or less on the test machine (12 cores): what each does, why it is serial,
and ranked proposals (run in parallel, vectorise, limit to where work is, finer reuse keys, early cut-off when a redone piece is
unchanged) with expected minutes saved, whether the bytes stay identical, and the size of each change. Proposals become their own
PERF tickets; this ticket changes no code.
Depends on: none. Related: BAKE.108 (planes follow the 8-cell tile decision, ADR 0261), FIX.1180 (piece keys hash inputs, not code).
Constraints: ADR 0140 (one builder, batched bakes; studies never bake); the bake's bytes do not depend on the number of processes
(planes_faces_stage.py, surface_blades.py); BAKE_JOBS / BAKE_WORKERS and slots are machine.conf keys.

Fact and owner: none (a study).

## Acceptance

- Every step below, and any other step of stages 3, 5 and 7 over 60 s at x1.0 or less, has: what it does, its cost on a named bake,
  why it is serial (dependency, ordered commit, one big call, Python loop), and at least one ranked proposal with expected gain.
- A recommended order across the proposals, and the PERF tickets filed for the chosen ones.

## Validation

Text only: the study file and the filed tickets; a fresh reviewer checks the study's claims against the step logs and the code.

## Decisions and evidence

Measured on the test machine, 2026-12-17/18, release bake package bake1217zk (FIX.974, FIX.962, FIX.976, FIX.977, PERF.146), started
22:00, stage logs <storage>/tmp/release-bake.n0jzdp/<stage>/step.log, package log <storage>/packages/bake1217zk/land.log. "xN" is CPU
seconds over wall seconds of that step (bake/shared/common.py). 12 cores; BAKE_JOBS and BAKE_WORKERS "all cores"; GODOT_SLOTS 6,
PACKAGE_RESERVE 1, PYTHON_JOBS 6; the bake reserves no cores and runs at nice 0 beside other sessions' gates (load average 13-16).

Stage totals: [3] edges 707.5 s; [5] land bake, stage 1, no ledges 2733.1 s; [7] world bake, stage 2, the ledges notched 1240.5 s;
[3r] room transform 100.7 s; [6w] land ways 171.7 s; [7s] side pieces 173.6 s; [7c] cover 75.4 s.

Stage 3, edges (bake.edges): "1 redone for code (files: bake/edges/per_room.py, transform_edges.py, bake/inputs/folk.py,
bake/layout_py/overlay_check.py)": the whole map is ONE call ("30057 rooms in, 1 calls every call (whole map)"), on 2 workers in
602.7 s (worker peak 2769 MB), 700.2 s in all, for 1421 changed outputs of 343212.

Stage 5, land bake (2733 s): clock of the bake's stages: fine_field 1249.3 s x1.1, story 89.8 s x0.4, solve 46.2 s x5.0, write_fine 34.0 s.
- Surface (891 of 891 tiles solved, 1041.2 s): unblade 810.3 s x0.7; "blades: 753 points let down over the whole land (rows, columns,
  diagonals; width 2, drop 4.0), 885 water fins, in 705.9s (10 bands computed, the rest read back as pieces)"
  (bake/surface/surface_blades.py unblade_all; a pool of 12 workers, the step at x0.7). borders 69.3 s x2.3, solve 42.7 s x6.1.
- Planes and faces 889.1 s x1.3: "196 of 196 tiles dirty (cold (bake/planes/footprint_levels.py, planes_context.py,
  planes_faces_stage.py, planes_keep.py) 196)": a change to any of four code files redoes every tile. Tiles in up to 12 processes,
  "most at once 12", solving 1267 s, committing 111 s, waiting 7 s. Per-tile steps summed over 196 tiles: window_ahead 733.1 s,
  faces 266.6 s, solve 119.4 s, keep 85.4 s, planes 30.3 s. Serial parts: room planes 181.8 s x0.3, join 259.3 s x1.0
  (side_land.apply 126.2 s x1.0), inputs/features fitted 57.7 s x0.2, side facts 37.1 s x0.7, contract 49.3 s.
  join.ways: 2637 pieces read back, 21889 redone for code.
- fine_field_stage: side_compose.extras 87.4 s x0.4; fit 64.1 s x0.7.

Stage 7, world bake (1240 s): planes_faces_stage 723.1 s x0.9; join 413.5 s x0.5 (mouth_land 132.8 s x0.3, side_land.apply 99.0 s
x0.6, pits.fill after the banks 73.8 s x0.2, decks_stage 51.3 s x0.5); contract 122.8 s x0.5; face kinds 42.4 s x0.5;
fine_field 400.1 s (land_extras, coarse_bodies 172.0 s x0.3; fine_stage 175.6 s x0.2; stamp key lookup 33.6 s x0.2);
surface read_back 107.8 s; window_built 91.0 s (tiles).

Observations:
- The bake starts 12 processes but averages 1.3 cores in planes and 0.7 in unblade: its own order, not the other sessions, holds it.
- Reuse keys are whole code files: a change to one planes file made all 196 tiles cold, a change to four edges files made the whole
  map one call; nothing tells whether a redone piece came out the same, so every later piece reruns too.
- Waiting landing jobs sleep and take no CPU; running gates of other sessions do (Godot smokes, Python suites, cave-shell test bakes).
- A study is under way (2026-12-18, one reader): <storage>/topics/bake-speed-1218/study.md.

## Handoff / resume

Updated: 2026-12-18 CET (Unfinished topics, handed over)
Commit: none (ticket landed 7f37da2157)
Implemented: the measurements and the study <storage>/topics/bake-speed-1218/study.md
Validation: one bake's logs (bake1217zk)
Next action: file the study's proposals as PERF tickets: B1 land_mask.write/settle single core (~11 min), P1 window_ahead copy (~1.5 min), P3 per-function cache keys instead of code-file keys (planes_faces cold on all 196 tiles, up to ~15 min)
Blockers / unverified: the per-step numbers are one bake on a loaded machine; a second bake's logs should confirm the ranking

## Refresh 2026-12-22

The proposals are filed: B1 is PERF.166 (masked land writes), and the study of 2026-12-21 added PERF.165 (bake pools) and PERF.170 (huge pages). P1 (the window copy, about 1.5 min) and P3 (cache keys per function, up to 15 min) have no ticket that names them. Next: file or drop those two, then close.

## Audit 2026-12-30

Done: the study is written; its proposals became BAKE.165, 166, 167. P1 now costs about 4 s wall and P3 about 80 s: both dropped. <storage>/bake-improve-1230/audit/D.md

## Closing reason 2026-12-31

The study is written; its follow-ups BAKE.165, 166 and 167 are done.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
