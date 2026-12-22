---
id: "BAKE.173"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.173 — A bake goes on past a red check and names every fault in one run: on 22 December one package stopped seven times in seven hours, each time for the next fault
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

## Goal and acceptance

Measured in bake1300 (<storage>/packages/bake1300/steps.log), 11:36 to 18:18, 402 minutes: six preflights about 189, seven bake attempts with their gate about 115, waiting for repairs and small things about 98. Seven red stops, five causes: checks of the data in 7y, 7s and 10; a crash in 8f; one unsteady Godot test, twice. The three checks were all in the map edits and code of the FIRST attempt, but the bake stops at the first red one, so each cost a round of its own. Outcome: a step whose output is whole but whose check is red marks the bake red and the bake goes on to its end; a crash stops only the steps that read its output. At the end the runner names all faults together, with the step and the rooms. Never placed, never published, never pushed while one is red. After the repair only the steps whose inputs moved run again (kept results, as today). The release gate and the final checks run too, for their faults, also on a red bake. Acceptance: a made-up recipe with red checks in two steps and a crash in a third reports all three in one run, places nothing, and after a repair of one reruns only what reads it; a red step's kept result is never taken as proven; docs/contracts/bake-rules.md states the rule. First a page of at most 40 lines: which checks may be passed over, and which reds make later steps meaningless.
