---
id: "FIX.1167"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "677e43bdc576 2026-12-15"
stage: "shots"
branch: "land/runtime-b815e2df90e3"
stage_note: "landed 2026-12-15; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# FIX.1167 — Keep simulated main failures in gate tests off the live coordinator board
## Goal and scope

During the first FEAT.620 service run on 2026-12-15, the live coordinator received false main
failure alerts from synthetic gate repositories. Isolate test subprocesses from the caller's board
and session identity. Preserve real project notifications under ADR 0366 and ADR 0368.

The gate and landing fixtures construct their subprocess environments in `tests/quick_gate_support.py`
and `tests/test_landing.py`.
`status_store.append` owns board events and `gate_results.py` reports main failures.

## Acceptance

- A simulated failing main check still updates the fixture's result store.
- With a parent board configured, the simulation leaves the parent's events and coordinator triggers unchanged.
- A genuine project failure still notifies the intended board once until green.

## Validation

Run `tests/test_py_tests.py`, `tests/test_status_messages.py`, `tests/test_status_store.py`,
`tests/test_status_board.py` and `tests/test_gate_syntax.py` under the inherited service environment.

## Decisions and evidence

Board messages `31acccc53664` and `e7460ddd8f4a` reported `gamma_smoke` on `fd631bf1c` and
`0db54d367`. Neither commit exists in this project. The fixture creates the test and the commit
subjects in both alerts. It inherits `INDEMMA_STATUS_REPO`, which selects the caller's event store
and makes `status_store.live` true even for the synthetic repository. Alert `3dea8f3c36df` also reported
`a_smoke` on the synthetic landing repository commit `ad115d8c5`.

## Handoff / resume

2026-12-15. Reproduced during the runtime integration gate on base `610a88209c`.
The original gate failed four modules when the service identity overrode simulated actors.
Commit `c339b4e98a` isolates the board and identities in the Python runner. The parent job retains its
identity. All four modules and the runner regression passed in `proof-fixture-b815e2df90e3`.
Verify the full integration gate and check the board for synthetic notifications.
