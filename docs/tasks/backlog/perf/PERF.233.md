---
id: "PERF.233"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Ground data (Performance)"
verification: {"measurement": "Reduce loading work with unchanged results. Report load.layout separately from load.ground, row inflations, decoded and packed bytes, resident memory and time to Play."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "ground_build_smoke and test_layout_ground.py plus packed comparisons for coincident and fractional rooms, empty levels and concealed roads."
deep_check: "full-map parity by storey, discovery and edit replay, then cold and warm starts with the same profile."
implementers: ["6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "Ground data (Performance)"]
stage: "in-progress"
branch: "perf/ground-pack-trial-1226"
worktree: "perf-near-terrain-1226-c3a5f5"
stage_note: "Measure and compare; trial branch, must not land"
assignment: {"session": "6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "name": "Ground data (Performance)", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-near-terrain-1226-c3a5f5", "branch": "perf/ground-pack-trial-1226", "started": "2026-12-26T20:20:52Z"}
---

# PERF.233 — Read packed ground columns and ordered storey ranges directly at load
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

RoomRowsFile.open inflates a local 30,432 room, foot and path rows before GroundTable and GroundInput walk them again. Have bake/layout/room_rows.py serve common rank, kind and tint columns, listed rectangles and ordered storey ranges through the typed reader (ADR 0464). Keep road widths, offsets and sensitive snapshots sparse. Coordinate with PERF.84 on lazy MapLayout reads. Reuse existing cell spans and avoid a second dictionary.

## Acceptance

- Every listed and unlisted room retains its ground facts and order. Recompute sensitive offsets on secret changes and keep discovery and settled terrain effects live. No whole-table decode for common fields.
- Reduce loading work with unchanged results. Report load.layout separately from load.ground, row inflations, decoded and packed bytes, resident memory and time to Play.

## Validation

- Fast check with ground_build_smoke and test_layout_ground.py plus packed comparisons for coincident and fractional rooms, empty levels and concealed roads.
- Deeper check with full-map parity by storey, discovery and edit replay, then cold and warm starts with the same profile.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Measured 2026-12-26 (ground data worker)

Trial branch perf/ground-pack-trial-1226 (eacedd2a46, on d399e77698; tools/perf233; MUST NOT LAND). RECOMMENDATION: do not build it. Time to Play would not change in most of the laptop's starts, and the loader itself would gain about 0.4-0.6 s at best. Measured, existing laptop logs (no new run; 18 starts since 2026-12-23): - load.layout median 1.66 s (1.20-4.68); load.ground median 0.35 s (0.20-0.70). Both run on the loader thread, before the view. - Play opens at `settled` (the later of the shader warm-up and the room tiles). 16 of the 18 starts finished. - 6 cold starts (view held behind the warm-up, view ends 226-480 s): the loader is done at about 20-55 s and then waits. Saving in layout/ground: 0 on Play. - 10 warm starts: 8 end with the shader warm-up, after the tiles (which start after the view): 0 on Play. 2 end with the tiles 3 s and 59 s later than the warm-up: there a saving counts, about 0.5 s of 333 s and 643 s. - Warm starts would show the view sooner by the loader saving. Measured, arch (headless, load 6-8, 7 repeats, medians; current bake, 30,432 rows). The d399e77698 base refuses the installed layout ("run the bake", as PERF.232 recorded), so the probe ran on origin/main 7f21d64c93; its ground files are unchanged by the PERF.232 branch. | | current | packed columns + dictionaries | all rows as one blob | | open rows | 126 ms | 31 ms | 46 ms | | GroundTable | 154 ms | 14 ms | 154 ms (same) | | GroundInput | 31 ms | 7 ms | 31 ms (same) | | sum | 311 ms | 52 ms (-259) | 231 ms (-80) | | file | 798 KB | 615 KB | 397 KB | | inflations | 30,432 | 1 | 1 | | retained static memory (rows+table+input) | 44.1 MB | 28.0 MB (-16) | as current (inferred) | Of the current open, decoding the rows alone is 107 ms. Full load on arch: layout 765 ms, ground 170 ms, total 2,017 ms. Identity: all 30,057 rooms (tint, kind, widths, secret mask, rank, storey, rect, behind), every GroundTable array and level order, rank_of, road offsets, cells and sensitive snapshots equal; the one-blob state equals. 0 mismatches. Inferred: the laptop is about 2.0-2.2 times arch on these two stages (1.66/0.765, 0.35/0.17; different commits), so packed columns would save about 0.5 s of loader time (0.36-0.67 s from the spread of laptop ground times) and the one blob about 0.17 s. Not tested: discovery and edit replay in the running game, peak memory, a laptop run of the prototype.
