---
id: "FIX.1167"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "677e43bdc576 2026-12-15"
proven: "19827fe5294c 2026-12-15 test_gate_syntax.py,test_py_tests.py,test_status_board.py,test_status_messages.py,test_status_store.py"
closed: "2026-12-15"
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
The integration gate at `19827fe5294c` passed 238 Python modules and 12 Godot tests.
The last simulated alert came from the old run at 11:36 UTC. None appeared during the corrected
landing fixture tests. The combined landing included player code, so the landing stage check
was applied to the runner change from `96afe0c1e8` through the same gate to record its proof.
