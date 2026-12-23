---
id: "FIX.1212"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"test": "tests/test_land_package.py passes, with the clean-merge case red before the fix"}
topic_plan: "self"
fast_check: "tests/test_land_package.py: a clean merge with stale lists is regenerated, a resume merges main first"
deep_check: "The next multi-branch package lands without a merge-artifact red"
landed: "3b1afde87d6d 2026-12-22"
proven: "58274cf776d8 2026-12-22 test_fact_owners.py,test_land_package.py,test_tiers_declared.py"
proof_landing: "3b1afde87d6d 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_land_package.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "3b1afde87d6d 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1212 — A bake package merge regenerates the shared generated lists, and a resume merges origin/main first
## Goal and scope

Request: the user on 2026-12-16/17 asked "Why does it take so long? You are on this since like 5-6 hours" and "Let fable review the situation and advice."; Fable's advice storage/advice-2026-12-17/landing-and-spool-race.md; the Coordinator agreed in principle and asked for tickets (board dd1063201d6b, 2026-12-17).
Outcome: After merging a package's branches, land_package.sh rewrites the generated shared lists (tools/tiers.py --write, tools/facts.py table --write, and any other generated index a merge can break) and commits them on the package branch; a --resume first merges origin/main so the package carries main's newest code. Out of scope: hand-written files.
Depends on: none
Constraints: ADR 0140 (the coordinator bakes), ADR 0378 and 0409 (gates); never hide a real conflict in a hand-written file.

Fact and owner: the landing package's merge (tools/land_package.sh); no facts row.

## Acceptance

- A package of two branches that each append a line to tests/tiers.txt and each change the facts table lands without test_tiers_declared or test_fact_owners failing on the merge.
- A resumed package merges origin/main before it continues; a resume on a main that moved does not fail preflight for missing main code.
- A real conflict in a hand-written file still stops the package.
- A landing through tools/land.sh regenerates the shared lists after its merge of main and before its gate, so the pushed commit is the gated one; a landing with nothing stale makes no extra commit, and a generator failure stops it before any push.

## Validation

Fast: a Python test of the package merge step on a scratch repository (two branches, both lists). Deep: the next real multi-branch package lands with no merge-artifact red.

Named checks: tests/test_land_package.py asserts that a package merge regenerates the shared lists, so tests/test_tiers_declared.py and tests/test_fact_owners.py pass on the merge, and a resume merges origin/main first.

## Decisions and evidence

Night 2026-12-16/17: 3 of 12 failed package tries were merge artifacts or a stale resume (bake1217f: facts table, tiers.txt dropped FIX.793's line, resume without bake1217h's code), each fixed forward by hand.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/landing-tools-1217)
Implemented: nothing yet
Validation: none
Next action: an owner implements it (coordinator's tools)
Blockers / unverified: none

## Note 2026-12-21

2026-12-21: branch fix/1212-package-merge-1221 @ 93cb019bee pushed. land_package.sh: merge_one, regenerate_lists (tiers --write, facts table --write), resume merges origin/main first, --bake-manual refused when main brings commits. Ran tests.test_land_package (22 OK; the clean-merge facts test red on the old script), test_tiers_declared, test_fact_owners, test_tools_conventions, test_gate_syntax, test_file_sizes, test_write_guard, test_adr_index: OK. No Godot needed. Waits: the next real multi-branch package.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_land_package.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
