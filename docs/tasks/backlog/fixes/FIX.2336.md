---
id: "FIX.2336"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "With the secret found, a figure crossing the cut in 5400 and 109557 stands on the ramp; unfound it stands on the whole floor"}
topic_plan: "self"
fast_check: "a smoke for DrawnGround.in_room over a known cut"
deep_check: "pictures of a figure on the open cut in 5400 and 109557 after the bake with MAPEDIT.1578"
requests: ["MAPEDIT.1578"]
---

# FIX.2336 — Figures crossing a found secret's floor cut hover at the closed floor's height
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With the way found, every figure and the player's free steps over the cut in 5400 and 109557 stand on the ramp.
- With the way not found, the standing height is that of the whole floor, so nothing gives the secret away.
- Standing heights in all other rooms stay as they are.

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
