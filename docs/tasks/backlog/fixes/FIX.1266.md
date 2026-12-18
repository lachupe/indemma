---
id: "FIX.1266"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Group panel parses and displays real member names and stats from MUME group output"}
topic_plan: "self"
fast_check: "Focused GDScript/C++ group manager smoke test"
deep_check: "quick_gate.sh"
---

# FIX.1266 — Group menu shows only 'someone' and no stats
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
- Request `5e74992b9127ce35fb842c7c30eeff9d` (2026-12-18T21:41:50.302Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > group shows ony "someone" ion the menu and no stats, check the logs

## Request picture

- `<keep>/finds/request-pictures/5e74992b9127ce35fb842c7c30eeff9d.webp` (Lodging Foyer (117080))
