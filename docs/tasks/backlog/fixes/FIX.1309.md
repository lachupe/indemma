---
id: "FIX.1309"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "The documentation-only fixture selects no tests and both citation audits pass"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_gate_lists tests.test_project_audit"
deep_check: "Landing gate and rerun wrapper proof"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "1d9dd13f1b90 2026-12-20"
proven: "5d272b7b70d3 2026-12-20 test_gate_lists.py,test_project_audit.py"
proof_landing: "1d9dd13f1b90 2026-12-20"
stage: "live"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1309"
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
