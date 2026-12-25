---
id: "BAKE.202"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.202 — Step 8 searches the placement of found land on one core: 72 seconds of wall time, 7 and 6e are one-core steps too
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: step 8 (bake/layout/transform_layout.py) at most 30 s in place of 72 to 74 s; then, in the same way, step 7 (45 s) and step 6e (30 s), each to at most half.
How: profile first and write the function table into the ticket. Repeated work inside the step goes first (one value computed many times, whole tables decoded for one row), the pool of `bake/shared/piece_runner.py` second.
One commit a step, so that each can be judged alone. If a step's time is spread evenly over real work and its parts depend on each other, say so with the profile and leave it.
Build it on the branch of the ticket for 3l and props: both use the layout code.
Constraints: ADR 0314, ADR 0324, docs/contracts/bake-rules.md.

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
