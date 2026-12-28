---
id: "FIX.1724"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "115782 and 121126: a cave room's slope rises towards the room it leads to"}
topic_plan: "self"
fast_check: "the cave slope tests"
deep_check: "landing gate and the picture or count named in the verification"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
landed_work: "d67747a9cbe6"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1724 — A slope moved to another corner of a cave room can rise away from the room it leads to (115782 to 115783; after the next bake 109516 to 109517)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 115782 and 121126: a cave room's slope rises towards the room it leads to.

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

## Origin, 2026-12-25

Review of FIX.1707: arrange() takes a slot's own facing and never applies shell_placed()'s turn towards the far room again (bake/ways/shell_ways.py 149-152). The climber comes out facing away from where the way went. 115782 to 115783 is baked so today. 115753 to 115782 also rises away, but arrange() did not move it: another cause. Needs a bake. Source: storage/topics/bugfixing-1224b/review-independent-1707.md

## Independent review 2026-12-25 · 4692b33a64b5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4692b33a64b5
- verdict: land
- check: test_way_placement.py
- remaining: eight slopes whose far room lies beyond SHELL_REACH still rise away
- source: storage/topics/bugfixing-1224b/review-independent-1724.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Capture

Capture rooms: 115782, 121126

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024332-727952/pics): 115782: the stair rises to the east, where 115783's rubble shows. 121126's stair rises to the east; where its far room lies was not checked.

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-164928-549136/pics/h115782.png h121126.png: both slopes stand at the room's edge and rise outwards; no fault seen.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
