---
id: "FEAT.315"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.315 — Parallel Python test jobs set per machine (PYTHON_JOBS in machine.conf)
## Goal and scope

Laptop handover 2026-11-18, gate note: under the ThinkPad's 13 W cap, tests/test_bake_stale.py (132 s alone) and
tests/test_quick_gate.py (211 s alone) pass but exceed py_tests.sh's 300 s per-module limit when six run at once, so the
gate reads red for code it never touched. `PYTHON_JOBS=2 tools/quick_gate.sh` passed. Make PYTHON_JOBS a machine.conf key
(2 on the ThinkPad), or scale the per-module limit by the jobs.

## Acceptance

- quick_gate on the ThinkPad passes without a hand-set environment variable.

## Handoff / resume

Updated: 2026-11-18 CET
Next action: none yet.

## Refresh 2026-12-22

Built: `PYTHON_JOBS` is a key of machine.conf (tools/lib/machine.sh, 6 where it is not set). Open: one gate on the ThinkPad without a hand-set variable, as the acceptance asks.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
