---
id: "FIX.1344"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"test": "A made-up NO_EXIT row gets no way record and the three kinds are hard rules"}
topic_plan: "self"
fast_check: "test_way_rules.py"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "ba6102c9cbf3", "verdict": "land", "check": ["test_way_records_contract.py"], "source": "<storage>/topics/bugfixing-1223/review-1344.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5"
worktree: "mume3d-bf-1344"
stage_note: "In the Bugfixing group for the next bake, handed to Bake. Reviewed LAND."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1344", "branch": "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5", "started": "2026-12-23T23:56:43Z"}
---

# FIX.1344 — Ways up and down recorded where the map holds no exit, two lids off the land, six return ways of another kind
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... find uncovered places (check bugreports from before)". Found by the new check of the way records (bake/verification/way_rules.py) on the shipped world; today they are notes of step 10, not failures.
Outcome: the three lists below are empty and the three notes become hard rules in `data/verify_bands.json`.

1. Thirteen way records for ways the map marks NO_EXIT: 117098 Old East Road Meets Greenway down; 119700 Grave down; 119884 up, 119885 down, 119886 up and down, 119887 down, 119888 up and down (An Open Cavern); 120220 down; 122946 Slate Tunnel down; 8806 Bend in the Old Forest Road down; 95081 Whirlpool down. `bake/ways/way_refusals.py` refused() asks only whether the direction is among the exits, and rows marked NO_EXIT are. Whether the game draws any of them is not proven: look first.
2. Two lids off the land: 120220 (no name) down, lid 12.64, land 23.28; 8099 Circle of Stones down, 0.03.
3. Six ways whose way back is of another kind than their edge: 4014 By the Stinking Pool up; 17926 In the Attic down; 37312 Small Plaza down; 37597 An Empty Passage up; 99003 A Cold Crypt up; 109014 Eerie Forest down. The two faces name different doors and each end reads its own.

Depends on: branch tools/test-review-1221
Constraints: ADR 0149 (a rule check fails on the first item), ADR 0421 (rides with a bake package)

Fact and owner: the way records, `bake/ways/`; ask `tools/facts.py who bake/ways/way_refusals.py`

## Acceptance

- Step 10 lists none of the three kinds, and each is a hard rule.
- A made-up NO_EXIT row gets no way record.
- The six pairs: the words of both rooms decide one kind, or the record says why the two faces differ.

## Validation

tests/test_way_supports.py, tests/test_way_records_contract.py; the next bake's step 10; a picture of 120220 and 8806.

## Decisions and evidence

Lists: storage/test-review-1221/work/bake-checks.md.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: the notes only
Validation: read on the shipped world, no bake
Next action: a fixer
Blockers / unverified: none

## Note 2026-12-23

Review of 8ca5fd1204: NO_EXIT and kinds cleared as hard rules, the lid check held. Decided: lid_faults judges only lids made from the land and stays a note for one bake; make it hard after a clean bake (step 8y). Owed after that bake: the pictures of 120220 and 8806.

## Independent review 2026-12-23 · ba6102c9cbf3 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: ba6102c9cbf3
- verdict: land
- check: test_way_records_contract.py
- source: <storage>/topics/bugfixing-1223/review-1344.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-23

Follow-up, before the lid check is made hard again: add layout.var to the way_records row of SHIPPED in bake/verification/checks.py, so a missing file reads as not checked, and give surfaced_rooms() a test. The check runs at step 8y, not 10.
