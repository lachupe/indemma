---
id: "FIX.1268"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Incoming and outgoing group tells appear in both the main log and communications group tab"}
topic_plan: "self"
fast_check: "Focused GDScript comms/group-tell routing smoke test"
deep_check: "quick_gate.sh"
---

# FIX.1268 — Group tells do not appear in log or communications group tab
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

## Player request
- Request `369f64885e955f6e9b420192bdb87190` (2026-12-18T21:44:01.093Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > group tell didnt show up in the log, my group tell
- Request `851f8fdb845ef97698936dbf56345700` (2026-12-18T21:51:59.121Z, install `2d367134`), rooms: White Timber House (117705)
  > group tells did not land in communications / group tab

## Request picture

- `<keep>/finds/request-pictures/369f64885e955f6e9b420192bdb87190.webp` (Lodging Foyer (117080))
- `<keep>/finds/request-pictures/851f8fdb845ef97698936dbf56345700.webp` (White Timber House (117705))
