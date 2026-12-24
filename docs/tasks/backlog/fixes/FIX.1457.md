---
id: "FIX.1457"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "both readers agree for every space of the map"}
topic_plan: "self"
fast_check: "a rule test of the ground room"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer ground room", "day": "2026-12-24", "sha": "f1efd0d7b0a6", "verdict": "land", "check": ["test_bake_spaces.py"], "source": "<storage>/topics/bugfixing-1223/review-1457.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1457"]
stage: "handed-over"
branch: "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318"
worktree: "mume3d-bf-1457"
stage_note: "In the joint branch for the next bake with 17 other Bugfixing tickets. Gate on this tip (gate-joint-e.log): 16 of 16 smokes passed; red only test_door_fit (Bree's gate, House kit) and test_gate_lists (red on main too). After the bake: storage/topics/bugfixing-1223/joint-bake-branch.md."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1457", "branch": "fix/bugfixing-bake-b-1224@47237ae19ac86e7861a5bc8a9f7107eeb5536318", "started": "2026-12-24T18:30:43Z"}
---

# FIX.1457 — Two readers pick a different ground room for a space with several portals (spaces.py first, the other last)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: One rule picks the ground room of a space with several portals, and both readers ask it.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Both readers give the same ground room for every space with several portals.
- The spaces whose ground room changes are listed with the choice and its reason.
- land_lay's footprint height (note of 2026-12-22) is settled or named as its own fault.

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

## Found 2026-12-22 (Big Stabilization)

ADVICE2.md on FIX.1349; also land_lay lays a footprint at the coarse height. Wakes 14 bake steps, so it rides with another land bake.

## Independent review 2026-12-24 · f1efd0d7b0a6 · fresh reviewer ground room

- reviewer: fresh reviewer ground room
- day: 2026-12-24
- sha: f1efd0d7b0a6
- verdict: land
- check: test_bake_spaces.py
- source: <storage>/topics/bugfixing-1223/review-1457.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

For the bake after nb1233, in the joint Bugfixing bake branch: fix/1457-one-ground-room-1224 @ f1efd0d7b0a64ae7bf84ade7d1fe45abbeb26ce6, review LAND. No space of today's map has two such portals, so no room changes. land_lay's coarse footprint height is by design (review, point 6).
