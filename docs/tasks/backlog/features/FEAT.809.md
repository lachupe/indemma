---
id: "FEAT.809"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Remove the house door markers now. Keep movement rules intact. Record the larger rideable opening as a follow-up design, separate from the immediate removal. Reconcile FEAT.11."}
topic_plan: "self"
requests: ["8eb27987ec76f50be3adc5beb8f140d9"]
---

# FEAT.809 — Remove no-ride signs from house doors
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

## Covers rooms: Inside the Settlement Walls (9548) · 8eb27987ec76f50be3adc5beb8f140d9 > Lets NOT put the no-ride sign in front of every house that is noride. Lets better keep the doors normal sized and for RIDEABLE doors, make them obviously bigger. For now, just remove no-rides away from infront of every house <keep>/finds/request-pictures/8eb27987ec76f50be3adc5beb8f140d9.webp ## Acceptance Remove the house door markers now. Keep movement rules intact. Record the larger rideable opening as a follow-up design, separate from the immediate removal. Reconcile FEAT.11.
