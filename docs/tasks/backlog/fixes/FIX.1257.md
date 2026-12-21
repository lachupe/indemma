---
id: "FIX.1257"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "test_bake_recipe and test_bake_import_contracts each finish well inside 300 s in quick_gate.sh --landing with PYTHON_JOBS=6 under load; both pass with every assertion kept"}
topic_plan: "self"
fast_check: "time each module alone"
deep_check: "quick_gate.sh --landing beside another gate"
implementers: ["59a4b931-998e-4aad-9d0d-2ffae72e1762"]
landed: "4636baf6eae1 2026-12-20"
stage: "live"
branch: "fix/1257-1219"
stage_note: "Coordinator \u00b7 measurement \u00b7 test_bake_recipe and test_bake_import_contracts each finish well inside 300 s in quick_gate.sh --landing with PYTHON_JOBS=6 under load; both pass with every assertion kept"
---

# FIX.1257 — test_bake_recipe and test_bake_import_contracts pass 300 s when the gate runs Python tests in parallel under load
## Goal and scope

Request: the coordinator's handover of 2026-12-18 (02:43 UTC): "Ticket the two slow bake tests (root cause, not limit)". On
2026-12-17/18 three landing gates failed on the same two Python modules: `land-fix875` (41c87e6751), `land-perf148` and the
first `gate-feat648b`. Each time `test_bake_recipe.py` and `test_bake_import_contracts.py` reached py_tests.sh's 300 s limit
with PYTHON_JOBS=6 while the test machine's load was about 17. Rerun alone, the gates pass (gate-feat648b passed at 455 s).
Outcome: find what in these two modules costs minutes (a real bake step, a Godot start, a wait on a slot or a lock held by
another job) and change the tests so they check the same rules within the limit under a loaded machine. Exclusions: raising
the 300 s limit, retrying, or skipping the modules under load.
Depends on: none
Constraints: AGENTS.md "No quick fixes"; principle 2 (tests guard rules); ADR 0140 (workers do not bake).

Fact and owner: none (a test-suite cost, not a world fact).

## Acceptance

- Both modules finish well inside 300 s in `tools/quick_gate.sh --landing` with PYTHON_JOBS=6 on the test machine while
  another gate runs beside it.
- They still fail on the rule breaks they guard today (no assertion removed without its rule moving elsewhere).

## Validation

Python tests: tests/test_bake_recipe.py, tests/test_bake_import_contracts.py; time each alone and under a parallel gate,
record both timings here.

## Decisions and evidence

Gate logs: `<storage>/jobs/land-fix875.log` (FAILED in 627 s, failed checks: python; test_godot_slot also failed once and
passed alone). Decided by the coordinator, 2026-12-18: the fix belongs in the tests, not in a higher limit.

## Handoff / resume

Updated: 2026-12-18 UTC
Commit: none
Implemented: nothing yet
Validation: none
Next action: profile both modules alone and beside a gate
Blockers / unverified: whether test_godot_slot's one failure shares the cause

## Independent review

Reviewer: indemma-reviewer, 2026-12-19. Judged SHA: 4636baf6ea. That is the landed commit. Verdict: PASS. Original: status board, message 96897a4245d4, from Coordinator 3ac391c7f578.
