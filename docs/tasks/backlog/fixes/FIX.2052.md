---
id: "FIX.2052"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "whole-map prop list before and after, gains and losses named"}
topic_plan: "self"
fast_check: "rule test of the matching or counting"
deep_check: "landing gate"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "fix/prop-readings-1227"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/prop-readings-1227", "started": "2026-12-27T13:53:53Z"}
---

# FIX.2052 — Seven rooms draw furniture with the numbers of other items: reread answers are matched by list position
## Goal and scope

Request: found while fixing FIX.1919, 2026-12-27; filed by Bugfixing laptop.
Outcome: an answer from a rereading is applied only to the item it was asked about, for every rereading source.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- An answer is matched by what it was about (the item's quote), or refused when the reading has changed; never by list position alone.
- 11601: the desks, the shelf, the crates and the table each have their own number.
- Every room whose props change is counted over the whole map, gains and losses named separately.
- A rule test is red before and green after.
- Rooms whose readings are unchanged and correct keep their props.

## Validation

tests/test_reread_match.py

## Decisions and evidence

Whole map against base, both tickets: 82 pieces down (27 are FIX.2053), 54 up, 210 rooms differ; every room listed in storage/bugfix-1226/2052-findings.md. Named things that go because their answer was about other words: 16256, 95761, 14417, 105288, 120871, 13775, 106340, 120807, 11636, 106434, 97569. 11601: two desks, five crates, its own shelf.

## Handoff / resume

Updated: 2026-12-27 UTC
Commit: 65b4bb7d90938d46793d21cba8d96692afc7bb3a
Implemented: each reread answer carries what it was asked about; bake/props/reread_match.py gives it to the item its words fit best, else refuses it and the reading decides.
Validation: tests/test_reread_match.py red on the old code, green in gate at 65b4bb7d90 (rented; only red: architecture_smoke placement_y prop_anchor.gd:76, inherited). Frame time and the drawn rooms not checked (needs the `props` bake step).
Next action: lead lands it with the no-bake/props package.
Blockers / unverified: none beyond the above.

## Finding

2026-12-27, from FIX.1919. bake/props/decide.py:745 matches a reread answer (readings_rr7, p0, p1 ...) to a reading's props by list position, without checking what the answer was about. 11601: the desks' number goes to the shelf, the crates' to the table. At least mume:13315265, 2719631, 7975270, 11668488, 2401953, 3617596, mm:105919; 26 rooms have answers past the end of their list. Root cure: key the answer on the item's quote, or refuse an answer whose reading changed. Details storage/bugfix-1226/1919-findings.md.
