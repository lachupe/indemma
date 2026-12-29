---
id: "FIX.2232"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2232 — The chains in the troll cave 118890 hang half a metre inside the rock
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

## Evidence

props_smoke is red on main 53af619a02 and on 73a015a387 (FIX.2182, the dwarven pier rule): shackles of 118890 hang at -0.48 and -0.59 off the rock. On its parent 08830d8261 these two pass, but the lamp of 784 (Glittering Caves) fails at -0.31. So the seat of hung things in shell caves shifts with the slot order; look at HungOnRock and the slot chosen, not at the piers (the cave has none). Runs: storage/rented/results/probe-hk-props-*.

## Validation

props_smoke checks the seat of shackles in 118890 and the lamp of 784 within the existing wall clearances.
