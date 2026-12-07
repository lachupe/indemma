---
id: "PERF.59"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.59 — Read-only map tests share one loaded world (a world product held for the process)
## Goal and scope

One loaded world per shared Godot for tests that only read it. A test header `# world: readonly` declares that it neither re-lays, commits an edit nor mutates the catalogue, overlay or layout; the process holds the LayoutResult of its first load read-only (the guard the parsed map already has) and the loader returns it to the next such test instead of running place..edges again. Owned paths: src/shared/map/layout_pipeline.gd (the held product), tests/test_support.gd, tests/shared_runner.gd, tests/tiers.txt.

Report: [map-tier memory and sharing](../../../perf/map-tier-memory-and-sharing-2026-12-06.md). Goal 4 (tests in a minute); the user, 2026-12-06: "a) godot reused during map tier tests b) find out why godot needs 11 Gb for godot tests during map tier tests".

Fact and owner: none new (when and where a test runs, not what a room is).

## Acceptance

- A second `world: readonly` test in one Godot shows no place..edges stage in its startup.jsonl and holds the first's LayoutResult object.
- A readonly test that mutates fails at once (SCRIPT ERROR), not the next test.
- Map tier summed Godot minutes fall by the loads not repeated (~28 of 136 estimated).

## Validation

A contract test with two readonly tests in one runner; a map tier run before and after; quick gate.

## Decisions and evidence

Depends on PERF.57 (its number first). The app tests' loader thread and the commit() step mutate the catalogue's layout, so only tests with no re-lay and no commit of their own qualify at first (the layout-only class, ~25-35 tests); the app class needs the explorer to take a held product, a larger change to price after the first.

## Handoff / resume

Updated: 2026-12-06
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: price after PERF.57 lands
Blockers / unverified: the coordinator's go on the price (PERF.57 first)
