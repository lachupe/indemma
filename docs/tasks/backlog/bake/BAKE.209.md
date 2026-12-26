---
id: "BAKE.209"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Performance height reduction"
verification: {"measurement": "Less time preparing the same near inputs with identical packed terrain bytes and stable ties"}
topic_plan: "docs/plan/bake-track.md"
fast_check: "tests/test_cover_field.py and tests/test_far_levels.py across natural, crop, mixed, tie and empty cases"
deep_check: "Compare all shared cover and far-view output bytes on the same inputs. Report step 8f preparation wall time separately from drawing and compression."
review: {"reviewer": "reviewfinal", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "859e050d671a", "verdict": "land", "check": ["test_cover_field.py", "test_far_levels.py", "test_land_drawn.py"], "measured": "Matched 8f wall 658 to 290 s over 1092 tiles at 410ad502d0. Four identical outputs. Separate new preparation wall time unavailable due to overlap.", "source": "<storage>/topics/performance-laptop-1226/next/review-final.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Bake", "Performance height reduction", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/209-recovery-1226@859e050d67"
worktree: "mume3d-perf209-recovery"
stage_note: "Final combined tip reviewed and gate passed (41 Python, 5 Godot), pushed. With coordinator for package bake. Replaces separate Bake requests."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance height reduction", "machine": "archalpha", "worktree": "mume3d-perf209-recovery", "branch": "perf/209-recovery-1226@859e050d67", "started": "2026-12-26T08:40:23Z"}
---

# BAKE.209 — Far terrain input preparation: compute each sample once and preserve stable cover selection
## Goal and scope

Request in Performance, 2026-12-26: “Look for similar application in the slowest bake steps”.
Finding from that audit, pending implementation. On package nb2256, attempt 4, step 8f took 566 s.
The log records 424.5 s preparing 414 inputs, 21.2 s drawing 1,092 tiles, 47.1 s compressing.
The 424.5 s includes more than the call measured below. BAKE.168 parallelized a different pass and stays closed.

Owner: bake/surface/cover_field.py block_at, kept and pack. Retain the single cover.edge_pull rule.
bake/far/far_levels.py given calls the shared sampler. Preserve step 7c and 8f byte equality, stable ties,
empty blocks and point order. No shader change.

## Acceptance

- Partition points by the existing crop mask. Evaluate just the applicable branch for each point and pack into original order.
- Separately compare the stable sort of 128 weights with selecting the first maximum repeatedly for three or four winners. Retain the simpler sort if the full workload does not justify a change.
- Show identical output bytes on real and synthetic inputs, including ties, mixed crops and no cover.
- Measure wall time and peak memory on matching input batches and report the change to the whole stage.

## Validation

Use tests/test_cover_field.py and tests/test_far_levels.py. Compare all affected cover fields and packed tiles on a matching bake.

## Decisions and evidence

Scratch experiments only, on d8e79d7a0e. In 24 contiguous 2,048-point blocks sampled from occupied grid cells,
median ms per block was 11.816 current, 10.490 split, 11.535 selection only, 9.830 both.
For 24 blocks centred on crops the figures were 11.294, 2.860, 10.951 and 2.702.
All bytes matched at 98,304 points. The crop sample is deliberately enriched, not representative of the whole map.
See <storage>/topics/performance-laptop-1226/cover-blocks.py and cover-blocks.txt, and
<storage>/bake-logs/20261226-004948-world/step8f.log lines 300–302.

## Handoff / resume

Next action: measure representative whole inputs and establish the safe split with byte parity tests.

## Built 2026-12-26

Branch perf/209-far-inputs-1226 @ 69ca5ce9e8, in review. Sampler: crop and wild points each through their own rule, smaller tables, about half the CPU per tile. Inputs are now prepared in rounds beside the drawing; the old look-ahead of 8 left most rounds at 4 tiles on 4 workers. All 1,092 real inputs and the far_levels files are byte equal. Step 8f on the whole map, all tiles redone: 332 s on a loaded machine, 564 s in the night bake.

## Measured 2026-12-26, matched pair

Tip 410ad502d0. Same input folder and store copy, all 1,092 tiles redone, one run each, no package beside it. Step 8f: old code 658 s wall, 2,730 s user; new code 290 s wall, 1,456 s user. Preparing the 414 near inputs: old 513.9 s wall; new 1,108 worker seconds beside the drawing. Peak of a worker 145 MB old, 167 MB new; an earlier run of the branch showed 320 MB. All four far_levels files equal by sha256. The old code started at load 5, the new at 2. Stable sort against repeated maximum on 4 real tiles: 10.5/11.3/8.1 s against 10.9/9.1/7.2 s, so the sort stays. Reviewed twice; the last finding (Ctrl-C lost drawn tiles) is fixed with a test in 410ad502d0 and was checked by the builder only.

## Recovery and ground field check, 2026-12-26

Bake agreed on the board (843dd2c98adf) to Performance handling cancellation atop combined BAKE.209 and BAKE.210. In perf/209-recovery-1226 at 693bd7ccc1 the worker keeps published bytes intact until acceptance. Killing the worker inside compression reproduced a redraw before the fix. Afterward restart skipped the recovered tile and matched the cold output. Parent recovery is timed separately. Up to nine published drawings may retain their bytes. Focused Python suites test_far_levels, test_land_drawn and test_cover_field passed 112 tests with SQLite resource warnings. Independently checked the shared sampler on all 245 shipped step 7c tile inputs against ground_field.bin, identical 35,052,555 bytes. See ~/mume/storage/topics/performance-laptop-1226/next/ on Arch for all7c.py, all7c.txt and repair.md. No package bake or new speed measurement.

## Independent review 2026-12-26 · 859e050d671a · reviewfinal

- reviewer: reviewfinal
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: 859e050d671a
- verdict: land
- check: test_cover_field.py, test_far_levels.py, test_land_drawn.py
- measured: Matched 8f wall 658 to 290 s over 1092 tiles at 410ad502d0. Four identical outputs. Separate new preparation wall time unavailable due to overlap.
- source: <storage>/topics/performance-laptop-1226/next/review-final.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
