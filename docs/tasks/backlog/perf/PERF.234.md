---
id: "PERF.234"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Reduce traversal CPU while preserving probe order. Record loop visits, probes, query time and walking frame tails."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "exit_lines_smoke and a reference square traversal comparing actual room lists for radius zero, negative positions, overlaps, empty cells and clipped windows."
deep_check: "ordered near and far queries on the full map, including local frames, changed cells and truncated windows during walking."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "433b1448-0a78-46f6-8f12-cf87da295a9b", "Performance neighbours"]
stage: "in-progress"
branch: "perf/234-walk-1227"
worktree: "mume3d-perf234-1227"
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf234-1227", "branch": "perf/234-walk-1227", "started": "2026-12-26T23:49:00Z"}
---

# PERF.234 — Visit only the perimeter of each RectIndex.near_point ring
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

RectIndex.near_point rejects interiors after walking every square. At radius 15 it visits 6,545 coordinate pairs per storey for 1,089 probes. Try the centre once, then the top row, left and right ends of intermediate rows, then the bottom row. A reusable offset sequence is an alternative. Keep existing cell spans and exact intersection checks.

## Acceptance

- Return identical ordered, deduplicated room IDs across frames, levels and stacked cells. MapWindow limits select the same prefix and ExitLines samples remain identical. No per-room radius tables.
- Reduce traversal CPU while preserving probe order. Record loop visits, probes, query time and walking frame tails.

## Validation

- Fast check with exit_lines_smoke and a reference square traversal comparing actual room lists for radius zero, negative positions, overlaps, empty cells and clipped windows.
- Deeper check with ordered near and far queries on the full map, including local frames, changed cells and truncated windows during walking.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Measured, 2026-12-26

Measured before building, as asked. Trial perf/near-perimeter-1226 @ 1f53e689bf (perimeter loop in near_point plus tools/near_probe.gd), rented 9950X, 1,037 rooms of which 306 in local frames, median of 3 passes. Microseconds per near_point query, square walk then perimeter: radius 0.14 (ExitLines) 15.3 / 15.4; 5: 157.7 / 157.8; 8 (window radius) 299.5 / 279.7; 12 (far cells, normal) 546.3 / 460.9; 15 (far cells, far) 778.9 / 687.5; 30 (a large local space) 2,670 / 1,545. Loop visits 10, 455, 1,330, 3,654, 6,545, 43,680; probes 9, 169, 361, 729, 1,089, 3,969. Ordered lists identical in every case over three storeys. The cost is probes and rectangle tests, not the skipped cells: at the radii the game uses the gain is at most about 0.1 ms per query per level. Not built into a landing: no smoke test, no gate, walking frame tails not measured. The branch stays as the trial.

## Trial code, 2026-12-26

The trial branch perf/near-perimeter-1226 @ 1f53e689bf was removed on the user's clean-up request. Its commits are in <storage>/topics/performance-check-1226/trials/perf-near-perimeter-1226.bundle on the edit machine (git fetch FILE).

## Note 2026-12-27

User on 2026-12-27: “Also check how often the perimeter search is called while walking.” Measure per caller, step and idle on a real offline walk before deciding whether to pursue the loop change.

## Walking frequency, 2026-12-27

Offline full-map probe perf/234-walk-1227 @ 79130369ff on 7f21d64c93. Count only. HeadlessWorld.boot with OfflineLink, verified body moved to each target. Blue Mountains Trader’s Way (39), 20 completed moves, 44 near_point calls (22 window_rooms radius 8, 20 look_far radius 12, 2 near radius 3). Bree South Mason Road (117635), 20 moves, 46 calls (21 window_rooms radius 8–20, 20 look_far radius 12, 5 near radius 3). Of 40 moves, 34 had 2 calls, 4 had 3 and 2 had 5. Zero while settling after each step or for 120 stationary frames per route. No ExitLines calls. Halls revisited rooms, no online updates simulated. No timings claimed. After WALK_OK steps=40 a WorkerThreadPool group allocator error at exit, process code 0. Evidence on Arch storage/topics/performance-laptop-1226/spatial/build/{walk234.MEaAhY/walk.log,count_moves.py,count234-result.txt,reviewwalk.md}. Defer changing the perimeter loop pending heavier measured costs. Do not land the probe.
