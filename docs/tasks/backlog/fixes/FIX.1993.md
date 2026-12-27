---
id: "FIX.1993"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Compare the same figure against trees and a building at several camera distances from 9546. Check perspective and level transitions before changing scale."}
topic_plan: "self"
requests: ["006a69e25d35575d2cc3412e9ada583c"]
---

# FIX.1993 — Ingrove figures and scenery appear to scale differently at distance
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

## Request link 2026-12-27

## Covers rooms: Small Plantation (9546) · 006a69e25d35575d2cc3412e9ada583c > At this distance either char scales down faster or the house and the trees scale down too slow <keep>/finds/request-pictures/006a69e25d35575d2cc3412e9ada583c.webp ## Acceptance Compare the same figure against trees and a building at several camera distances from 9546. Check perspective and level transitions before changing scale.
