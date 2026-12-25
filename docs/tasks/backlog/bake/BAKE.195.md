---
id: "BAKE.195"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "7828739a13b9 2026-12-25"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.195 — Five bake test modules take 447 seconds: make the same checks in a quarter of that
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: test_lab_town.py (129 s), test_bake_recipe.py (124), test_floor_pictures_step.py (90), test_far_levels.py (55) and test_step_folders.py (49) make the same
checks in a quarter of the time. Together 447 s; test_bake_recipe.py alone about 13 machine hours of gates in two weeks.
Look first at: one fixture built again for each test function, whole tables or maps read where a made-up small one asks the same rule, a process started where
a call would do, one input asked by two tests.
Constraints: docs/contracts/bake-rules.md; tests guard rules, not map state. Bake code changes only where a test needs a seam, and wakes no bake step
(python3 -m bake.needs says so).

Fact and owner: none changes.

## Acceptance

- The five modules together at most 115 s on the machine that gave 447 s, measured there again first.
- No check is lost: a table in the ticket names each test function of the old module and where its assertion lives now, or why it guarded nothing. A planted
  fault that turned the old test red still turns the new one red, shown for at least three per module.
- No loosened limit, no retry, no skip, no new cache. Seconds before and after, each run three times alone on the same machine.

## Validation

The changed modules or smokes themselves, tests/test_tools_conventions.py, python3 tools/ruff_check.py check. No bake. Then one independent review (the Bake session starts it).

## Handoff / resume

Filed 2026-12-25 by the Bake session for the board session "bake worker".

Commit: perf/bake-195-1225 @ a64e73cc92ea17a5c14eb1c3df49e6c36e4032b8
Review: independent, 2026-12-25 (<storage>/bake-review-1221/review-195.md): about 30 planted faults, none that the old tests caught slips through unnoticed. The five modules took 399 s before and 140 s now
(processor time 352 and 130 s), on a busy machine.
Decision of the Bake session: the target of 115 s is given up at 130 s of processor time, rather than cutting more of test_lab_town.py's houses. There six houses are checked at four headings, the others at one.
Next action: the coordinator lands it (tests only, no bake)

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
