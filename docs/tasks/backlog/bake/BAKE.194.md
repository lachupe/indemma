---
id: "BAKE.194"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "d4384f18073a 2026-12-25"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Note 2026-12-25

Branch perf/bake-194-1225 @ cf8a7c3a485c32c5c218c650a9d39c4fea72baeb (on d4384f1807). Old->new check mapping tables (365/365 checks preserved 1:1) and 24/24 planted faults verified RED & restored: <storage>/bake-review-1221/bake-194-group1.md (129 checks, 9 faults), bake-194-group2.md (145 checks, 6 faults), bake-194-group3.md (91 checks, 9 faults). Reviewer 3x alone timings at d4384f1807 (load 3.6-7.4, <storage>/bake-review-1221/review-194.md): godot_slot 18.5/18.4/18.8, landing 13.4/11.8/13.0, land_package 11.2/10.1/10.2, quick_gate_gate 8.8/8.1/8.7, quick_gate_verifier 8.0/7.5/7.5, quick_gate_cache 6.1/6.1/5.9, jobs_wait 3.4/3.4/3.4, machine_lease 9.6 (~79 s total vs 510 s baseline, limit 130 s). Post-repair sequential timings on arch @ cf8a7c3a48: godot_slot 20.34s, jobs_wait 4.84s, machine_lease 14.47s, landing 19.66s, land_package 16.60s, quick_gate_gate 9.41s, quick_gate_cache 8.62s, quick_gate_verifier 9.73s (103.67s total under 0.4.0 load; F1 mem_ok fault 20/20 RED).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
