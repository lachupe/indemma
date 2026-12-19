---
id: "FIX.1279"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Corner-touching shell and kept rooms on one storey do not draw surround rock under the shell floor (sloping_runs_smoke unparked and green)"}
topic_plan: "self"
fast_check: "tests/test_shell_rock.py + tests/sloping_runs_smoke.gd"
deep_check: "quick_gate --landing + bake"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1279-shell-plane-corner-tie-1219@ac0b2dac52a9ed4c825a6ee4c1bf32dbffd6ee51"
stage_note: "NEEDS BAKE (7k, 7s); quick_gate --landing PASS, handover_check OK"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T04:56:11Z"}
---

# FIX.1279 — Shell-plane 2-unit tie on corner-touching rooms draws rock under shell floor (sloping_runs_smoke, 38115)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Corner-touching shell and kept rooms on one storey resolve 2-unit shell-plane ties without drawing surround rock under the shell floor (38115 side 1).
- `sloping_runs_smoke` passes after bake.

## Validation

- `tests/test_shell_rock.py`
- `tests/sloping_runs_smoke.gd`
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
