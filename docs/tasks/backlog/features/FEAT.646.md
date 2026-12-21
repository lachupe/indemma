---
id: "FEAT.646"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.646 — Issues reach the user only when the coordinator raises them
## Goal and scope

Request: The user, 2026-12-16: "Right now the board seems to be a collection of less important issues, which should be resolved by coordinator, not me. Only if coordinator figures there is a real issue, he should put it up on the issues board." and "And I click and click on the same kind of issues, like Acknowledge - what for, if I can do nothing?"
Outcome: reconciliation findings (check assignment, branch merged without a completion marker, handover hold, cleanup) go to the coordinator, not to the user's Issues list. The user's Issues list holds only what the coordinator raises as a real issue, each with something the user can decide or do; no Acknowledge button on items the user cannot act on.
Depends on: none
Constraints: ADR 0398, 0366, 0368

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

## Refresh 2026-12-22

Met in effect on 2026-12-21: 9533d08f8d switched the automatic reconciliation off and 29db18eb3d lists under "waits on you" only tickets with a question for the user. The acceptance above is still the empty template. Open: those two lines of acceptance and an independent review.
