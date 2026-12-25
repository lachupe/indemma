---
id: "BAKE.197"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.197 — warm_kinds_smoke takes 80 seconds and ran 868 times in two weeks, more machine time than any other test
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: warm_kinds_smoke makes its checks in at most 20 s, or is asked only by a change that can move its answer.
Measured: 80 s in .git/test-durations and 868 gate runs in two weeks, about 19 machine hours, more than any other test; red nine times.
It makes the census of every figure, catalogue and owner anew and compares it with data/render/warm_kinds.json. Look first at where the 80 s go (a time per part of
tools/warm_kinds_census.gd), then at which changes pick it (tools/gate_lists.py ASSETS_RE, tools/pick_tests.py).
Constraints: a wrong or stale warm_kinds.json must still be red before it lands: a missed kind is a hitch in the game. A narrower choice of changes needs the
nine reds of the last two weeks as proof: each would still have been asked.

Fact and owner: none changes.

## Acceptance

- Seconds by part before and after, three runs each; the hours it would have cost over the same 868 runs.
- The nine red runs named, and each still caught.
- No check of the test is lost.

## Validation

The changed modules or smokes themselves, tests/test_tools_conventions.py, python3 tools/ruff_check.py check. No bake. Then one independent review (the Bake session starts it).

## Handoff / resume

Filed 2026-12-25 by the Bake session for the board session "bake worker".
