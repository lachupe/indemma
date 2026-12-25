---
id: "BAKE.204"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.204 — Eight more slow Python test modules: 534 seconds of a gate
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: test_family_parts.py (119 s), test_floor_tiles.py (73), test_readings_shipped_plain_run.py (65), test_map_rekey.py (60), test_task_index.py (59), test_house_framing.py (58), test_lab_town.py's
neighbours test_bree_crowns.py (52) and test_bake_manifest.py (48) make the same checks in at most a quarter of the time. Together 534 s by the machine's own record of durations.
Look first at: one fixture built again for each test, whole tables or maps read where a small made-up one asks the same rule, a process started where a call would do, one input asked by two tests.
A test that guards nothing any more or repeats another is deleted, not repaired; the table says which and why. Leave test_planes_tiles.py alone (BAKE.199 changes it).
Constraints: tests guard rules, not map state; production code changes only where a test needs a seam, and wake no bake step (`python3 -m bake.needs` says so).

Fact and owner: none changes.

## Acceptance

- The eight modules together at most 134 s on the machine that gave 534 s, measured there again first, each three times alone.
- No check is lost: a table names each test function of the old module and where its assertion lives now, or why it guarded nothing. At least three planted faults a module, red before and after.
- No loosened limit, no retry, no skip, no new cache.

## Validation

The changed modules themselves, tests/test_tools_conventions.py, `python3 tools/ruff_check.py check`. No bake. Then one independent review (the Bake session starts it).

## Decisions and evidence

Seconds from the machine's record of module durations, 2026-12-25.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: the board session "Bake worker" builds it
Blockers / unverified: none
