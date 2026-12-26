---
id: "PERF.223"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Laptop drawn walk, 20 steps, probe scopes: far_ways time per step down, and before.other split into before.flush and the rest"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/far_ways_smoke.gd: a rebuild with no changed way keeps the nodes and reads no room again"
deep_check: "Unchanged laptop tour walk leg before and after, not swapping"
---

# PERF.223 — An ordinary walking step holds the main thread over 100 ms on the laptop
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

## Note 2026-12-26

Child of PERF.50. From the laptop run of 2026-12-26 at 7f443584cd: all 20 walk steps held the main thread over 100 ms (median 156 ms); before.other 981 of 3455 ms is unattributed. Findings: <storage>/topics/performance-check-1226/walk-worker.md.
