---
id: "PERF.57"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.57 — Map tier runs in pooled shared Godots (the fast tier's rule, with an own list for re-laying tests)
## Goal and scope

The map tier runs in the shared runner like the fast tier: `shared_of()` in tests/run_all.sh pools a map test unless its tiers.txt line says `own`, `serial`, `idle` or it is a variant. Groups are packed by median peak and seconds; test Godots get a fixed room-buffer ceiling (INDEMMA_ROOM_BUDGET_GB) instead of one sized from free RAM; the runner prints rss after each test and restarts its Godot past a cap; an `own` list is generated from the slot log's peaks. Owned paths: tests/run_all.sh, tests/shared_runner.gd, tests/shared_split.py, tests/tiers.txt, tools/pick_tests.py.

Report: [map-tier memory and sharing](../../../perf/map-tier-memory-and-sharing-2026-12-06.md). Goal 4 (tests in a minute); the user, 2026-12-06: "a) godot reused during map tier tests b) find out why godot needs 11 Gb for godot tests during map tier tests".

Fact and owner: none new (when and where a test runs, not what a room is).

## Acceptance

- A full map tier run pools every map test not `own`; its results lines and logs are as before.
- The same tier passes the same tests as unpooled (no new red, any pooled-only red is marked `own` with its cause ticketed).
- Peak of any group under its slot charge; the room buffer is the same on every run of a test.

## Validation

A map tier run before and after on arch (wall minutes, summed Godot minutes, engine starts), tests/test_shared_statics.py, shared_split tests, quick gate.

## Decisions and evidence

Trial 2026-12-06: four layout map tests in one runner passed, peak 3.9 GB; four app map tests passed, peak 6.8 GB (report). Estimate: 79 min to 55-60 min.

## Handoff / resume

Updated: 2026-12-06
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: price to the coordinator, then the pooling rule
Blockers / unverified: the coordinator's go on the price (PERF.57 first)
