---
id: "FIX.2111"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "both smokes green on main"}
topic_plan: "self"
fast_check: "tests/room_moves_smoke.gd"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "Bugfixing Ten 1227", "Sonnet worker fix-2111", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "17654f9257f6 2026-12-28"
landed_work: "c8ca8ebea32e"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2111 — room_moves_smoke red and found_equivalence_smoke over its time on main after the second bake
## Goal and scope

Request: seen by the session Bugfixing on plain main e741f3eda2 (storage/rented/results/probe-bf-main-reds-1227-1227-192240-1600568).
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- room_moves_smoke is green on main: "The west end's way east out of its miniature is wide" and "Through the eyes rooms are built 5 rooms out" hold, or the test says why the expected value changed.
- found_equivalence_smoke ends within its time limit on the rented machine, or the test runner gives it the time it needs; what made it slower is named.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-28 14:05 (CET), handed to the session Bugfixing
Commit: on main: 404e258cad and 4dc091e529
Implemented: room_moves_smoke bakes its made-up map and checks where the clamped street rooms stand; the smoke of the drawn groups is held to its stretch limit.
Validation: independent review of 4dc091e529 below; both are in main.
Next action: see both smokes green on main after the bake nb5, then close.
Blockers / unverified: found_equivalence_smoke's time on the rented machine since then

## Independent review 2026-12-28 · 4dc091e529c6 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 4dc091e529c6
- verdict: land
- check: room_moves_smoke
- remaining: found_equivalence_smoke still over its time limit; the smoke has not run yet
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: room_moves_smoke
- remaining: found_equivalence_smoke still over its time limit
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Note 2026-12-28

The room_moves_smoke half is in fix/bugfixing-ten-joint-1228 @ d0814097f3 (sent for landing 2026-12-28, passes). Still open: found_equivalence_smoke runs over its 600 s limit; measure it with INDEMMA_MEM_LEDGER=1 TEST_TIMEOUT=1800, then give it a timeout in tests/tiers.txt or fewer layout loads.

## Decisions and evidence

28 Dec on main with nb5 (1b3a1ecfb6, rented run probe-look-nb5-1228-1228-153739-1360753): room_moves_smoke is green (33 checks). Left: found_equivalence_smoke still ends at its 600 s limit; its log shows only map loads and no check, so whether it hangs or is slow is not known.

## Independent review 2026-12-28 · 17654f9257f6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 17654f9257f6
- verdict: land
- check: found_equivalence_smoke
- source: storage/topics/bugfixing-1224b/review-independent-118.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
