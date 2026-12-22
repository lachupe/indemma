---
id: "PERF.203"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke on the three renderers; tests/rock_floor_detail_smoke.gd"
deep_check: "weak-chip and RTX ns per pixel of the rock floor before and after (glbench, the audit's scripts); the 5615 picture pair for the user's look"
---

# PERF.203 — Rock floor plates: the 3x3 Voronoi search is the rock's next cost on weak chips; measure, then make it cheaper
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
