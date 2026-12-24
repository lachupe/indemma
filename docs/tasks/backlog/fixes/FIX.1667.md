---
id: "FIX.1667"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1667 — Dark strip on the floor along a wall in roofed rooms: the sun seems to shine through the ceiling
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

## Seen and first lead, 2026-12-24

House kit saw it in the pictures of FEAT.748 (elven hall, views e1n, e1s, e1top, e1top2, e1low): a dark strip about 2 m wide on the floor along one wall, with a straight edge parallel to it; it keeps its place when the camera moves. Unproven lead: the ceiling casts no shadow (room_ceiling.gd build() calls DrawReach.none) while the walls do, so the sun lights the floor of a roofed room and the wall's shadow is the strip. Test: one picture with the sun off, one with the ceiling casting shadows only. The cure reaches every roofed room, so it needs its own look and cost measure.
