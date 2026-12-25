---
id: "BAKE.194"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.194 — Tests of the landing tools spend their time waiting: eight Python modules take 510 seconds of every full run
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: test_godot_slot.py (157 s), test_landing.py (74), test_land_package.py (62), test_quick_gate_gate.py (51), test_machine_lease.py (50),
test_quick_gate_cache.py (48), test_quick_gate_verifier.py (38) and test_jobs_wait.py (30) make the same checks in a quarter of the time. Together 510 s of run
time; in the gates of the last two weeks about 50 machine hours (runs counted in .git/gate-results, times from .git/python-durations).
Look first at: real sleeps and polling steps in the scripts under test (tests/test_godot_slot.py has 190 lines naming sleep, wait or timeout), a new scratch
repository made for every test function, the same script started many times for one answer each.
Constraints: the scripts' behaviour for people and landings does not change; a waiting time a test shortens is a setting the script already reads, or becomes one.
Excluded: tests/part_cache.py's own files on tools/bake-171-switch-on-1225, which waits for its landing.

Fact and owner: none changes.

## Acceptance

- The eight modules together at most 130 s on the machine that gave 510 s, measured there again first.
- No check is lost: a table in the ticket names each test function of the old module and where its assertion lives now, or why it guarded nothing. A planted
  fault that turned the old test red still turns the new one red, shown for at least three per module.
- No loosened limit, no retry, no skip, no new cache. Seconds before and after, each run three times alone on the same machine.

## Validation

The changed modules or smokes themselves, tests/test_tools_conventions.py, python3 tools/ruff_check.py check. No bake. Then one independent review (the Bake session starts it).

## Handoff / resume

Filed 2026-12-25 by the Bake session for the board session "bake worker".
