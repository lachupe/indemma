---
id: "FIX.385"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a0d136938a9b 2026-12-04"
proven: "a0fb20a58b6f 2026-12-04 scripts_compile_smoke"
closed: "2026-12-04"
---

# FIX.385 — Tests: one compile pass first, and stop the run when it fails
## Goal and scope

42 tests only ever went red on a head whose scripts did not compile. Run scripts_compile_smoke first in tests/run_all.sh and quick_gate.sh; if it fails, stop and report only the compile errors.

Done when: A compile error produces one compile report, not dozens of reds.

## Decisions and evidence

Evidence: test audit 2026-11-07 (arch:~/mume/storage/test-audit-2026-11-07/REPORT.md and tests.csv; gate records 10-23..11-07, logs 10-31..11-07), following the 2026-11-03 audit (arch:~/mume/storage/test-audit-2026-11-03/PROPOSAL.md). AGENTS principle 2: tests guard rules, not map state.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/test-infra-wide
Implemented: tests/run_all.sh runs scripts_compile_smoke first and alone when it is among the tests; red, the other Godot tests are not run nor counted (OUT/not-compiled.txt) and only the compile errors are shown
Validation: test_quick_gate Runner.test_a_compile_error_is_one_report_and_the_other_godot_tests_do_not_run
Next action: land with fix/test-infra-wide
Blockers / unverified: none
