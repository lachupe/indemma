---
id: "FIX.1591"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1591 — The Old East Road stops in the grass before Bree's miniature (117097 east): a road that leads into a town runs up to its gate, as the most used track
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

## Order, the user 2026-12-23

The user, on the street ground picture of 117097 (storage/topics/bree-finish/1223/shots/ground-pairs/117097.png), to the Graphics session: 'The road in front of bree should not cut like that, it goes INTO the city. There will be the most used track of it'. Seen: the two ruts of the road narrow and end at a point in the grass at the east side of 117097, about a room's length before the hedge of Bree's miniature. Map: 117097 Old East Road, ROAD, 'wide and frequently travelled by wagons, horses and feet', exit east (ROAD) to 117096 Under a Large Hedge, which lies in Bree's own space, then 117095 and the West Gate 117094. The same view shows it on main 4b883223d7, so FEAT.716 did not cause it. Class: every road that leads into a town drawn as a miniature; look at 117063 (Bree's other side) too. Beside FEAT.691 (House Kit: miniatures meet their entrances) and feat/bree-outer-line-1223 (hedge and west gate).
