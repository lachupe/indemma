---
id: "FIX.1783"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.1783 — Lorien 21821 north: the city's white bridge is drawn 8 m east of the road and the gap in the hedge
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

## Decisions and evidence

2026-12-26, found under FIX.1748: MAPEDIT.1526 centres the city on the fosse (x 440.5), the road room stands at x 440. Either the city model moves or the gap and the road follow the hand's front (bake). A hand's placement: ask the user before moving it. Pictures: storage/rented/results/fix-1748-house-front-walk-1225-1226-041552-1860983/pics. Seen by the worker, not by me.

## Decisions and evidence

2026-12-26, review of FIX.1748: the hedge gap of 21821 leads to open water, the gate lane lies 8 m east. MAPEDIT.1526 records that the white bridge itself is not drawn.

## Note 2026-12-30

The user, 2026-12-30: "Yes, bend the road, leave the city in place". The road and the hedge gap move to the bridge; Caras Galadhon is not moved.
