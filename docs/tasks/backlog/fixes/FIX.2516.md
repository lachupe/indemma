---
id: "FIX.2516"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2516 — A step up or down digs away another pair's walk beside the lower room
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

## Note 2027-01-01

A step between two storeys leaves the walks of other rooms alone where they pass beside its UPPER room (b4c4544380, 1 Jan 2027), but not where they pass beside its LOWER room. Eight steps take the land up to 8 units under both floors of a walk that only passes by: for example 16480>16503 (walk 16479-16480), 17398>17403, 7048>7047, 114172>114171. Left out of that mend on purpose: with both sides kept 13 steps change, not 5, and that wants a look first. The mend belongs in bake/planes/massifs.py passing_walks(), on the lower side too. Measure: <storage>/topics/bugfixing-1230/o18-walk/passing.py on the next land bake's kept land. It wakes the plane tiles, so it goes with the next land bake.
