---
id: "FIX.1279"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Corner-touching shell and kept rooms on one storey do not draw surround rock under the shell floor (sloping_runs_smoke unparked and green)"}
topic_plan: "self"
fast_check: "tests/test_shell_rock.py + tests/sloping_runs_smoke.gd"
deep_check: "quick_gate --landing + bake"
implementers: ["agy-ca702afd"]
landed: "ac0b2dac52a9 2026-12-19"
stage: "live"
branch: "fix/1279-shell-plane-corner-tie-1219@ac0b2dac52a9ed4c825a6ee4c1bf32dbffd6ee51"
stage_note: "Coordinator \u00b7 test-only proof unavailable, check scope and named tests in Validation"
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

## Refresh 2026-12-22

`sloping_runs_smoke`, named in the title, is still marked "parked" in tests/tiers.txt, so no gate runs it: the landing ac0b2dac52 is unproven until it runs by name on the current bake. FIX.974 (the shell plane is blind to storeys) needs the same run.
