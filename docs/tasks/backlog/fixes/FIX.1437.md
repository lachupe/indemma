---
id: "FIX.1437"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The whole-map count of cave ways down hidden from some camera turn falls to 0, or each left is named with its reason"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell"
deep_check: "whole-map count before and after; a picture of one changed room after the bake"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1437 — 17 cave ways down (ladders, slopes, none a pit) hide their arrow behind the rock's height from some camera turns
## Goal and scope

Request: 17 cave ways down (ladders and slopes, none a pit) hide their arrow behind the rock's height from some camera turns (counted when the ticket was filed).
Outcome: Every cave way down shows its arrow from every camera turn, by a rule of the seat, not by room.
Depends on: none
Constraints: docs/contracts/bake-rules.md

Fact and owner: cave ways: seat of a way down (bake/cave_shell/ways.py)

## Acceptance

- The whole-map count of cave ways down hidden from some camera turn falls from 17 to 0, or each one left is named with its reason.
- No way that a hand edit or a room's words place is moved.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence 2026-12-22

Found with FIX.1381 by rays through the shipped cave shell at tilt 0.8, distances 18, 30 and 52: 17 of 325 ways down, for example 8144 (ladder, 3 of 24 turns) and 112166 (slope, 2). The rock's height blocks the view, not a lean. A sight-line rule would sit in seat() in bake/cave_shell/ways.py; it moves way columns and needs a bake. List: <storage>/topics/stabilize-1221/plans3/FIX.1381.md. No player has reported it.

## Note 2026-12-24

Count reproduced from the FIX.1381 table: 17 of 325 shown shell ways down are hidden from some turn at tilt 0.8: 2 at distance 18 (8144, 112166), 5 at 30, 17 at 52. seat() has only the hollow's depth, no rock height; a cure needs camera constants in the bake, would move up to 17 ways (15 linked columns, so both rooms' ends) and is not sure to work. Parked by the Bugfixing session: no player has reported it, none is a pit. Findings: storage topics/bugfixing-1223/b5-1437-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 17 of 325 ways down hide the arrow from some turns.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
