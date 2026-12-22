---
id: "FIX.1497"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1497 — reach_preload_smoke is red on main: plans, frame switch, rooms built in steps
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

## Evidence 2026-12-22

Found by PERF.206. One run of tests/reach_preload_smoke.gd with the runtime code of main 4d94045b67 is red on: (1) a room is built in a step's frame (33 in 40 steps, 26 in 62); (2) the walk goes into another frame (0 switches); (3) rooms laid from the worker's plans (2, over 100 wanted); (4) a room built in steps equals the room built at once (9 of 160 differ: 2480, 2481, 2423, 2426, 2424, 2425 among them); (5) rooms with bands among them (0); (6) four rooms waiting for their plans, not reached in 60 s, which fails the test. Not among them: 'every room behind a door within 12 steps' (63 of 90), whose rule PERF.206 changes. Causes not looked for. Log: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/tests-3/base-preload.log
