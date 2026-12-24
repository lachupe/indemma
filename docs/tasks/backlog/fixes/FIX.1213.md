---
id: "FIX.1213"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A resumed package keeps every branch"}
topic_plan: "self"
fast_check: "test_land_package.py"
deep_check: "tools/quick_gate.sh --landing"
landed: "7f587d4a7503 2026-12-24"
landed_work: "adc28c747837"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet, then Opus worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "bd5239482593", "verdict": "land", "check": ["test_land_package.py"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7f587d4a7503 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1213 — land_package --resume can drop a branch, and a failed bake step names its culprit from the wake reasons
## Goal and scope

Request: the user on 2026-12-16/17 asked "Why does it take so long? You are on this since like 5-6 hours" and "Let fable review the situation and advice."; Fable's advice storage/advice-2026-12-17/landing-and-spool-race.md; the Coordinator agreed in principle and asked for tickets (board dd1063201d6b, 2026-12-17).
Outcome: land_package.sh --resume NAME --drop=BRANCH resumes a failed package without one branch (today only gate reds can drop, so a bake-step red forces a fresh package); when a bake step fails, the package names the branches whose changes woke that step, from bake/needs.py's wake reasons, so the culprit is the first suspect. Out of scope: automatic dropping without the coordinator.
Depends on: none
Constraints: ADR 0140, ADR 0273 (bake-input changes ride packages, confirmed by the user 2026-12-17).

Fact and owner: the landing package's merge (tools/land_package.sh); no facts row.

## Acceptance

- A package that fails at a bake step resumes with --drop=BRANCH from the kept run and lands the remaining branches without a fresh package.
- The failure note names each branch whose files woke the failed step (from bake/needs.py), and none that did not.
- Dropping a branch whose changes the kept steps already used reruns those steps from their inputs.

## Validation

Fast: Python tests of the resume-drop path and the culprit naming on a scratch package. Deep: the next bake-step failure is resumed with --drop.

Named checks: tests/test_land_package.py asserts that --resume with --drop=BRANCH lands the remaining branches and the failure note names each branch whose files woke the failed step.

## Decisions and evidence

Night 2026-12-16/17: six fresh packages were restarts because a merged branch could not be dropped on resume; one bake red was blamed on PERF.2 instead of FIX.1173 and cost a second 33-minute cycle.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/landing-tools-1217)
Implemented: nothing yet
Validation: none
Next action: an owner implements it (coordinator's tools)
Blockers / unverified: none

## Independent review 2026-12-23 · 7f587d4a7503 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 7f587d4a7503
- verdict: land
- check: test_land_package.py
- source: <storage>/topics/bugfixing-1223/review-land2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · bd5239482593 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: bd5239482593
- verdict: land
- check: test_land_package.py
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
