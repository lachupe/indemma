---
id: "FIX.1264"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Clicking a mob opens one examine window with properly wrapped text and no vertical distortion"}
topic_plan: "self"
fast_check: "Focused GDScript examine window smoke test"
deep_check: "quick_gate.sh + visual check"
---

# FIX.1264 — Clicking a mob opens two examine windows and big window distorts right-side text vertically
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
- Request `128622edb3f87a4529ffeada2b119900` (2026-12-18T21:39:37.245Z, install `2d367134`), rooms: The Prancing Pony Lounge (117610)
  > Clicking on a mob opened two examine windows at the same time. Small one and a bit one. Big one also has distorted right side, where some text is presented vertically

## Request picture

- `<keep>/finds/request-pictures/128622edb3f87a4529ffeada2b119900.webp` (The Prancing Pony Lounge (117610))
