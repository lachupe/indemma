---
id: "BAKE.203"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.203 — The verify steps of the land and the pieces take 41 and 28 seconds, mostly on one core
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: 7y (`bake.tools.verify --stage=land`) at most 20 s and 8y (`--stage=pieces`) at most 14 s. Every check stays and says the same words.
How: time each check of `bake/verification/checks.py` and write the table into the ticket. Then files read or unpacked by several checks are read once, slow loops over points become array work, and only
then independent checks run side by side, their lines printed in today's order.
Not here: which checks exist, their limits, the bake's stop at a red check (BAKE.173), the order of the steps (BAKE.200, being built).
Acceptance beside the lines below: a planted fault for each check that was rewritten, red before and after.
Constraints: docs/contracts/bake-rules.md, ADR 0324.

Fact and owner: none changes.

## Acceptance

- The step's output is byte for byte the same with 1, 4 and 12 workers, and the same as before the change: every piece and file it writes, compared over the whole map.
- Seconds before and after: wall and processor time, each three times on the same machine, the before figure measured there first.
- No new cache, no recording layer, no comment in code; memory only through `bake/shared/pool_size.py`.

## Validation

Fast: the step's own test modules, tests/test_piece_runner.py, tests/test_bake_recipe.py, tests/test_file_sizes.py, `python3 tools/ruff_check.py check`.
Deeper: the whole step run alone before and after on a copy of the piece store (`MUME_BAKE_STORE` names the copy; never write into the real store). No release bake. Then one independent review (the Bake session starts it).

## Decisions and evidence

Seconds from the step logs and landing logs of the bakes of 2026-12-24 and 2026-12-25.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: the board session "Bake worker" builds it
Blockers / unverified: none
