---
id: "FIX.385"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.385 — Tests: one compile pass first, and stop the run when it fails
## Goal and scope

42 tests only ever went red on a head whose scripts did not compile. Run scripts_compile_smoke first in tests/run_all.sh and quick_gate.sh; if it fails, stop and report only the compile errors.

Done when: A compile error produces one compile report, not dozens of reds.

## Decisions and evidence

Evidence: test audit 2026-11-07 (arch:~/mume/storage/test-audit-2026-11-07/REPORT.md and tests.csv; gate records 10-23..11-07, logs 10-31..11-07), following the 2026-11-03 audit (arch:~/mume/storage/test-audit-2026-11-03/PROPOSAL.md). AGENTS principle 2: tests guard rules, not map state.

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none
Implemented: nothing
Validation: none
Next action: pick it up as part of a test-cleanup track
Blockers / unverified: none
