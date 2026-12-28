---
id: "FIX.2130"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A made-up map with a two-target exit gives a readable edge table"}
topic_plan: "self"
fast_check: "a BakedFixture smoke case with a two-target exit"
deep_check: "none; test helper only unless the reader is at fault"
---

# FIX.2130 — Test maps with a two-target exit fail with an unreadable edge table
## Goal and scope

Found by the PERF.235 worker, 2026-12-28, while building a test map: an exit leading to two rooms made the fixture answer "the made-up map's edge table cannot be read". The case was then built differently.
Outcome: find out whether the test helper or the reader of baked edges is at fault, and fix that one. No change to how the game draws exits unless the reader is wrong.

The message comes from `tools/lib/baked_fixture.gd` (`_ways`), so the helper is the first suspect. Not confirmed. `tests/minimap_source_smoke.gd` has a working two-target exit (room 5 west to 4 and 6); compare with a map where it fails.

## Acceptance

- A made-up map with an exit to two rooms gives a readable edge table, or the helper names the unsupported input.
- The cause is written down here, and says whether real maps can be affected.

## Validation

- Fast check: a fixture case with a two-target exit in a smoke that uses `BakedFixture`.

## Decisions and evidence

storage/topics/room-data-1227/235.md and review-235.md (finding 3).

## Handoff / resume

Not started. Next action: reproduce with the smallest two-target map.
