---
id: "FIX.1940"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1940 — 8197's reading turns a wall going up (cutting off passage south) into a cliff down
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

## Found while doing FIX.1890, 2026-12-26

Room 8197, south: the stored reading (data/world/readings) has a cliff, way down, height 16, basis stated, quote 'cutting off passage to the south', from 'The flume through which the water flows here is cut deep into the mountains, cutting off passage to the south.' The words mean rock going up. It is a reading, not a word rule or a hand line. It did not make the dug ground of FIX.1939: word_cliffs skipped that side (a walk or water beyond). heights.json still carries side_facts s down and fact_words cliff for 8197. Count: 4 reading facts have 'cut deep into' or 'cut off passage' in their sentence; only this one says down.
