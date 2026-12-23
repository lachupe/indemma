---
id: "FIX.1594"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "forest_filler_smoke is green on a quiet and on a busy machine, from a spent frame slice"}
topic_plan: "self"
fast_check: "forest_filler_smoke"
deep_check: "landing gate"
---

# FIX.1594 — forest_filler_smoke fails on a busy machine: its 1000 rounds run inside one shared frame budget
## Goal and scope

Request: found 2026-12-23: the smoke fails on a busy machine because its 1000 rounds run inside one shared frame budget.
Outcome: the smoke waits for finished work over frames. No game code changes.
Depends on: FIX.1582 (the same fault, one commit)
Constraints: the comparison of FIX.1582 stays as strict as it was.

Fact and owner: none changed

## Acceptance

- The smoke is green on a quiet and on a busy machine.
- It starts from a spent frame slice, so every run has to cross frames.

## Validation

Fast and deep: `forest_filler_smoke`.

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
