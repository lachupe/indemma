---
id: "FIX.1521"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "house_parts_smoke green in a landing gate, where other tests run beside it"}
topic_plan: "self"
fast_check: "tests/house_parts_smoke.gd"
deep_check: "the landing gate; a change of the test runner alone needs no more"
---

# FIX.1521 — house_parts_smoke fails in the gate when another test of the same process has loaded the house parts
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- house_parts_smoke is green in a gate, also after another test loaded the house parts: it runs in a process of its own.

## Validation

Test-only: `house_parts_smoke`.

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
