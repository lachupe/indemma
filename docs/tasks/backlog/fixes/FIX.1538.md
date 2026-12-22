---
id: "FIX.1538"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["8aa8578ebc64da950c73547ec7ddc2be"]
---

# FIX.1538 — Harry's Manor: the foot of the front wall flickers as the camera moves (117691)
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

## Request

The user in play, 2026-12-22, version 0.3.0, at Harry's Manor (117691), verbatim: "The place where the wall contacts the ground (front wall) flickers when i move the camera around" | Request | Room | Words | Picture | | --- | --- | --- | --- | | 8aa8578ebc64da950c73547ec7ddc2be | 117691 | The place where the wall contacts the ground (front wall) flickers when i move the camera around | <keep>/finds/request-pictures/8aa8578ebc64da950c73547ec7ddc2be.webp | Capture rooms: 117691 Done when: the wall foot stays steady while the camera moves.
