---
id: "PERF.130"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "One tour on the test machine shows both values on the start and Bree legs"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "test_perf_tour.py parses walls_first_s and walls_clear_s from a sample TOUR line"
deep_check: "One tour on the test machine shows both values for the start and the Bree leg"
---

# PERF.130 — First wall and walls clear times on each leg of the perf tour
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md).
Outcome: each leg's line of `tools/perf_tour.gd` carries `walls_first_s` (the first real side wall near the body) and
`walls_clear_s` (the last side stand-in near the body gone), from the study's `<storage>/loading-1216/walls.gd`;
`tools/perf_tour.py` reads them into its table.
Depends on: none.
Constraints: ADR 0021 (a timing is measured and warns, never a test failure).

Fact and owner: none decided; a measurement only.

## Acceptance

- The TOUR line of each leg has both values; the table shows them.
- A leg with no wall in range says so instead of a number.

## Validation

- Fast: `test_perf_tour.py` parses both fields from a sample line.
- Deep: one tour on the test machine shows both values for the start and the Bree leg.

## Decisions and evidence

- The study's probe and runs: `<storage>/loading-1216/walls.gd`, `walls-cold/`, `walls-warm/`.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: port walls.gd into perf_tour.gd
Blockers / unverified: none
