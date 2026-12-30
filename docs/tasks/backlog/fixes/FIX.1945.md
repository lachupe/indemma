---
id: "FIX.1945"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-30"
superseded_by: "FIX.2036"
---

# FIX.1945 — A timber gate over 2 m stands alone, taller than the low stone yard wall beside it (101803 east / 104517 west; 9 such gates)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Cause

way_records.keeps_leaves() lets a timber gate on a stone yard wall keep its full height leaves (exception of MAPEDIT.1385, so ask before changing it). 9 gates over 2 m beside such a wall, only this one looked at: storage/topics/bugfixing-1224b/t1894/pair3.jpg, second row. After FIX.1894's bake 113066 gets one too. Choice: a gate as high as the wall, or posts and lintel that carry a tall gate.

## Cause

28 Dec: the list is 15 rows, not 9 (drawn by the way object, open land on one face in a low course, a separately drawn space on the other): 104517 w, 119764 e, 104714 w, 108301 w, 110312 e, 113066 w, 113719 w, 114131 w, 118228 e (seen from 117032 west), 1485 n, 18826 s, 2125 n, 5490 n, 7325 s, 99028 w. Picture: storage/topics/bugfixing-1224b/2036-seat-before-after.png, 117032. Goal, acceptance and checks are written out in FIX.2142, folded in here; its height rule is a proposal and waits for the user's word on the exception of MAPEDIT.1385.

## Superseded 2026-12-30 by FIX.2036

The user, 2026-12-29 (ADR 0596): 'we need gate as tall as the fence', '1 All of them'. Landed with the bakes of 29 and 30 Dec. Read from data/world/ways.json.gz of 30 Dec 04:18: of the 15 listed gates, 13 have an open face in a course, field gates 1.4 to 2.0 high; 119764 e and 7325 s stand in no course any more. No picture was looked at here; FIX.2036 lists its pictures after the bake.
