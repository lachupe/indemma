---
id: "FIX.2454"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2454 — Stored door answers on exits the map gives no door flag: each decided by the room words, or refused by the check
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

## Note 2026-12-31

Request: left over from FIX.1664. Counted 31 Dec 2026 on main 96c9af9449: 46 rows of data/door_reads.json say 'door' on an exit the map gives no door flag; 17 right by the words, 28 wrong, 1 an open doorway. No player sees any of them: without a door record bake/edges/doors.py look_facts() never reads the row. Table and words: storage/topics/bugfixing-1230/w11-doors46.md. Proposed rule for tools/readings_exits.py: on an exit without the flag keep 'door' only when its own quote names a door (keeps 13, refuses 33); not yet judged for the 38 gate, trapdoor and hatch answers. No bake for its own sake: goes in when door_reads.json is written again anyway.

## Note 2027-01-01

1 Jan: mended on fix/land-bake-d-0101 together with FIX.2315, reviewed (383); needs the next bake to show.
