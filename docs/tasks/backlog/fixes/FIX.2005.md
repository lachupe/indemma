---
id: "FIX.2005"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2005 — Two rooms across one side: a raised room's side is measured to the first in cell order, not the one its exit leads to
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

## Finding

bake/layout_py/map_elevation.py:48 across() asks bake/land/land_read.py:95 facing_in(), which falls back to there[0]: where two rooms lie across one side of a long room, the first in cell order decides rise, face and joined, not the one the exit leads to. Found by the second review of MAPEDIT.1538 (Moria corridor 37922 east, 37920 west: there the order happens to be right). No wrong place is known yet: first count the rooms where the exit's room is not the one taken. Also to add: face_opening_smoke checks only the entered room's own face, not the faces of a room crossing over the way (37921, 37922), which was the real fault of MAPEDIT.1538. Report: storage/topics/mapedits-1226/review-1538-1557-second.md
