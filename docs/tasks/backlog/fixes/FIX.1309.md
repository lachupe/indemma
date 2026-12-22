---
id: "FIX.1309"
kind: "fix"
status: "done"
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
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "c463d22b6f90cbc19b909da28e4698925b3d135776ea4a115f0dbc319821b1d7", "topic": {}, "checks": {"ticket-1": ["pass", "tests/test_gate_lists.py uses tracked docs/agents/skills.md and asserts empty Python and Godot selections for both quick and land."], "ticket-2": ["pass", "tools/project_audit.py removes only the unused quick gate cache exemption. tests/test_project_audit.py checks zero stale references and zero unused exemptions including the changed fixture."], "fast_check": ["pass", "5d272b7b70d3 proof records passing test_gate_lists.py and test_project_audit.py."], "deep_check": ["pass", "Landing 5d272b7b70d3 also records the rerun of FEAT.688 wrapper proof including project audit."], "test": ["pass", "All four selection checks and both real repository citation checks are covered by the matching proof."], "regression": ["pass", "Compared the two-file change with ADR 0436. No gate lists, dispatch order or selector changes. Removing the obsolete exemption leaves new citations subject to the same audit."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · 1d9dd13f1b90 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · tests/test_gate_lists.py uses tracked docs/agents/skills.md and asserts empty Python and Godot selections for both quick and land.
- ticket-2 pass · tools/project_audit.py removes only the unused quick gate cache exemption. tests/test_project_audit.py checks zero stale references and zero unused exemptions including the changed fixture.
- fast_check pass · 5d272b7b70d3 proof records passing test_gate_lists.py and test_project_audit.py.
- deep_check pass · Landing 5d272b7b70d3 also records the rerun of FEAT.688 wrapper proof including project audit.
- test pass · All four selection checks and both real repository citation checks are covered by the matching proof.
- regression pass · Compared the two-file change with ADR 0436. No gate lists, dispatch order or selector changes. Removing the obsolete exemption leaves new citations subject to the same audit.
