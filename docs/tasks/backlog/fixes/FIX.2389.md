---
id: "FIX.2389"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2389 — A found hidden door in a tower wall stays covered by the tower's stone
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

## Note 2026-12-30

Read from code and data, not yet seen in a picture. tools/house_lab/tower_bodies.py doors_of leaves hidden ways out, so the tower's wall is laid whole over a hidden door, and no client code cuts a tower row once the way is found. Example: 5581 south / 5588 north (Last Bridge fortress), the same on main before MAPEDIT.1642: the gate frame sticks out about 0.4 m into the court, the leaf sits inside the wall, and from 5588 the wall covers it. 25 hidden side faces of tower rooms fall under this rule; each wall is still to be checked. Wanted: once found, the wall is open at the door from both sides; before that it stays whole and gives nothing away. First step: a picture of 5581 south and 5588 north, found and unfound.
