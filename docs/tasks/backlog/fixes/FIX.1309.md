---
id: "FIX.1309"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "The documentation-only fixture selects no tests and both citation audits pass"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_gate_lists tests.test_project_audit"
deep_check: "Landing gate and rerun wrapper proof"
---

# FIX.1309 — Repair stale gate fixture citations that block the project audit on main
## Goal and scope

User in Board and orga on 2026-12-20 requested updated skills, scripts and ticket handling. On main after FEAT.688, the project citation audit reports a fake document in the gate fixture and an unused exemption left by the gate rewrite. Keep ADR 0436 selection behavior. Citation ownership stays in tools/project_audit.py.

## Acceptance

- A real documentation path selects no Python or Godot tests in either gate mode.
- No missing citations or unused exemptions remain. Do not exempt the new fixture.

## Validation

Run tests/test_gate_lists.py and tests/test_project_audit.py and the landing gate.

## Handoff / resume

After landing rerun the wrapper ticket proof on main.
