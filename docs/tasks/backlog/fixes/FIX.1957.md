---
id: "FIX.1957"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "every found way is drawn in its room, counted over all concealing faces"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures"
landed: "7641b08e185b 2026-12-28"
landed_work: "d67747a9cbe6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "57462a6cf268", "verdict": "land", "check": ["hidden_way_other_room_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-105.md", "landed": "7641b08e185b 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1957 — Three found ways are drawn by neither room: 11312 east, 11319 north, 2237 south
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 11312 east, 11319 north and 2237 south show their way once found, from both rooms; nothing shows before.
- Every found way is counted: none is drawn by nobody.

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

## Origin, 2026-12-26

Found while counting for FIX.1936 (1936-findings.md): of 1688 concealing faces 147 draw nothing new in their own room once found; 41 of them are drawn by the neighbour, 103 have no showing face opposite (not measured), these 3 by nobody. Owner: the model drawer.

## Finding 2026-12-27

The three named ways (11312 east, 11319 north, 2237 south) are drawn by the house's own door leaf: no fault. Of 67 flagged found ways, 62 are shown. Left: 11594 south, 14103 south, 17932 east and 648 south, where the leaf is drawn only in the room across, which does not stand beside this one, so the player sees nothing change; 4771 north to be settled. Source: storage/topics/bugfixing-1224b (1957 notes of the worker).

## Decisions and evidence

2026-12-27, Bugfixing: 7e4541d6b7 not accepted. The found door stands free before the building at 17932 east and 648 south, a heap of poles round the tower at 14103 south (storage/topics/bugfixing-1224b/seen-1957-sheet.png). Split: this ticket keeps the faces whose own edge has a wall to hold the door; the faces before a model get their own ticket, the door goes on the model's wall.

## Independent review 2026-12-27 · 536359ad8b25 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 536359ad8b25
- verdict: land
- check: hidden_way_other_room_smoke
- remaining: the third batch's gate and landing
- source: storage/topics/bugfixing-1224b/review-independent-64.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: holds. Found: 11312 east and 11319 north show the tree house their way leads to, 2237 south the barn (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/1957_*.png).

## Independent review 2026-12-28 · 57462a6cf268 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 57462a6cf268
- verdict: land
- check: hidden_way_other_room_smoke
- source: storage/topics/bugfixing-1224b/review-independent-105.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
