---
id: "FIX.2198"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Check the target label and action recipient after right-clicking either carp in 84, including two identical names."}
requests: ["89d36e00b0d7d42bbfeeac566b3a147e"]
track: "UX & UI track"
---

# FIX.2198 — Right-click on a carp highlights it but leaves the player with No target at A Big Pond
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

## Covers

Blue Mountains, 2026-12-28. Reporter 86c4c606. | Room | Request | Picture | | --- | --- | --- | | A Big Pond (84) | right mouse button does not set target | <keep>/finds/request-pictures/89d36e00b0d7d42bbfeeac566b3a147e.webp | The first of two carp has a yellow ring and the HUD says target Carp. Chat has two No target messages. Reproduce in isolation and check world and text clicks against FEAT.797 before changing behavior. The still cannot establish the order of the clicks.
