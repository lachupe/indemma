---
id: "FIX.1269"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Log window renders without spurious white line artifact"}
topic_plan: "self"
fast_check: "Focused GDScript log window layout/style smoke test"
deep_check: "quick_gate.sh + visual check"
implementers: ["agy-ca702afd"]
stage: "fixing"
stage_note: "Wave 2 parallel stabilization batch (2026-12-19)"
---

# FIX.1269 — Unexpected white line in the log window
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Log window renders cleanly without any unexpected/spurious white line artifact.

## Validation

- `tests/game_log_smoke.gd` (or focused log window layout smoke test)
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `84acd5a16ca43c0d52222c41e66eb6a1` (2026-12-18T21:53:19.570Z, install `2d367134`), rooms: Mill Road (117615)
  > what is this white line in the log window?

## Request picture

- `<keep>/finds/request-pictures/84acd5a16ca43c0d52222c41e66eb6a1.webp` (Mill Road (117615))
