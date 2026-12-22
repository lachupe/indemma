# 0021 — Tests guard rules, not map state
Status: superseded by 0518
Date: 2026-10-21; extended 2026-11-07   Decided by: the user
Tags: tests, process

## The user's words
> If its about invariants on the map, or locked down states - better remove.

> We gonna edit geometry a lot.

On load checks: "keep, but make it a warning, sort of load test"; shader warm-up: "a warning to watch out for big drops".

## Context
After the height-field overhaul about four of five red tests were stale snapshots (recorded goldens, exact counts, pinned
room ids, kinds, heights, Pandora tables); about 10% of a weekly budget went on them. Real bugs came from rule-style checks.

## Decision
A test asserts what any correct map satisfies (footing, nothing sunk, ways climb their storey), never today's bake
numbers, room lists or goldens. A red snapshot is removed, not re-recorded. Timing and load checks warn. No test that a
script or shader contains some text; a check that FORBIDS an old way across the tree stays.

## Why
Geometry is edited constantly; snapshot tests break on intended changes and guard nothing.

## Consequences
Removed then: world_surface_smoke, exit_directions_smoke, pandora_areas_smoke. Extended by [0037](0037-remove-outdated-tests.md);
AGENTS.md principle 2.

## Sources
The coordinator's notes, 2026-10-21; AGENTS.md "Principles" (the 2026-11-07 landing that failed on a sentence in land.sh).
