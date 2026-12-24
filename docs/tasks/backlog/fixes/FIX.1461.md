---
id: "FIX.1461"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the tests name every table of every row"}
topic_plan: "self"
fast_check: "tests/test_landing_kind.py"
deep_check: "the gate of the next landing"
landed: "150da9fbcbd2 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "Sonnet, then Opus worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "bd5239482593", "verdict": "land", "check": ["test_landing_kind.py"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "150da9fbcbd2 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1461 — The landing tool calls a table that wakes bake steps runtime code, and may answer from a list that other code made
## Goal and scope

Request: found by the review of the bake branch on 2026-12-22 (Bake session). It belongs to the user's word of 2026-12-21: "Change detection - does it work?"
Outcome: the tools that sort a branch before the gate and the landing know every committed file that can wake a bake step, and they know it from the tree they judge.

What is wrong today, both older than FIX.1419 (which repaired the same fault for shaders):

- `bake_inputs.trigger_paths()` starts from `INPUTS`, a second list kept by hand. Of the tables that stand in the steps' rows (`data=` and `files=` in `bake/recipe.py`) it takes only those of the row `props`.
  So `kind_of_path()` answers "not" and `tools/landing_kind.py` "runtime code only" for `data/props/ways.json` (it wakes 7 steps), `data/world/rule_settings.json` (8 steps), `data/door_models.json`,
  `data/door_reads.json`, `tests/way_plate_ratchet.json`, `tests/leaf_seat_ratchet.json`, `data/verify_bands.json`, `data/world/mouths_hand.json`, about 33 house models, `run.sh`, `tools/store.sh`, `tools/store_check.py`
  and the two ground pictures of `8f`. NEEDS BAKE still sees such a change after the gate, because it compares each step's own record.
- `tools/landing_kind.py` `bake_kinds()` keeps that list under the SHA of HEAD for all checkouts, but makes it from the files that lie there: an edited tree, or the old code in the memory of the status service.
  It has happened: the list kept for d845080fd1 holds 215 paths, that commit's own code gives 186.
- The rule "a perf branch of the bake" looks at the branch's name (`perf/`). Tickets of the bake are now called BAKE.

Constraints: ADR 0019 (one list), rule 4.4 of `docs/contracts/bake-rules.md`.

Fact and owner: "whether a change of a file can change what a bake makes" in `docs/contracts/facts.json`, owner `bake/bake_inputs.py`.

## Acceptance

- `trigger_paths()` holds the `data` and `files` of every row of `RELEASE_STEPS`; a test asks for them row by row and goes red when a row's table is missing.
- `bake_kinds()` keeps and reads a list only for a clean tree, and the test of the landing kind does not read a kept list.
- The rule for speed branches of the bake asks what the branch changes, not what it is called.

## Validation

Fast: `tests/test_landing_kind.py`, `tests/test_godot_reach.py`, `tests/test_bake_inputs_contract.py`. Deeper: the gate of the next landing.

## Decisions and evidence

- `<storage>/bake-review-1221/checks/review/REVIEW-FOUR.md`, findings F1 and F3 (run on 2026-12-22).

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker; small job
Blockers / unverified: none

## Independent review 2026-12-23 · dc593b10c6b4 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: dc593b10c6b4
- verdict: land
- check: test_landing_kind.py
- source: <storage>/topics/bugfixing-1223/review-land2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-23 · 7f587d4a7503 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 7f587d4a7503
- verdict: land
- check: test_landing_kind.py
- source: <storage>/topics/bugfixing-1223/review-land2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · bd5239482593 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: bd5239482593
- verdict: land
- check: test_landing_kind.py
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
