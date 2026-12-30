---
id: "FIX.2387"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "From 117943 and 120219 no wall under the tower's model is drawn; inside the tower its walls stand"}
worker_size: "small"
topic_plan: "self"
fast_check: "wall_holes_smoke"
deep_check: "space_shell_smoke"
---

# FIX.2387 — Room walls drawn again outside a tower that stands as one model (Decaying Tower, Bree gate tower)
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

## Cause and fix

Since c1ba56f609 an inside-only wall stands wherever no lid of its building draws it. WindowRoofs.undrawn() knew lids only, and a space under a shell model has no lids, so from outside the walls of its rooms were drawn again round the model: at the Decaying Tower (seen from 117943) a square of grey wall blocks round the foot and across the steps; also Bree's gate tower from 120219. undrawn() now asks LocalSpaces.under_shell(), the rule the room views follow, and walls_state() notices a model that arrives after the walls. No bake. Checks: space_shell_smoke, wall_holes_smoke (new case), see_through_smoke.
