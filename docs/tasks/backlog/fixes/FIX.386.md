---
id: "FIX.386"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.386 — Tests: fix or delete the cases that are always skipped or cannot fail (quick_gate strace cases, surface_native, water_flume/water_sheet SKIP passes, side_land, separator_audit)
## Goal and scope

Cases that never fail: test_quick_gate.py has 6 cases skipped in all 462 runs (no strace); test_surface_native.py 1 case skipped in all 238 runs; test_side_land.py and test_separator_audit.py skip when their data is missing; water_flume_smoke and water_sheet_smoke pass with check(true, "SKIP...") when water_sheet.bin is absent. Make each run (provide the data or fixture, or make the prerequisite a failure, see FIX.384) or delete it. Also read fall_rule_smoke and protocol_frames_contract_smoke (1-2 checks, never red) and keep them only if they guard a real rule.

Done when: No case skips in every run; no smoke passes by SKIP.

## Decisions and evidence

Evidence: test audit 2026-11-07 (arch:~/mume/storage/test-audit-2026-11-07/REPORT.md and tests.csv; gate records 10-23..11-07, logs 10-31..11-07), following the 2026-11-03 audit (arch:~/mume/storage/test-audit-2026-11-03/PROPOSAL.md). AGENTS principle 2: tests guard rules, not map state.

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none
Implemented: nothing
Validation: none
Next action: pick it up as part of a test-cleanup track
Blockers / unverified: none

## Validation

Named checks: tests/test_quick_gate_gate.py, tests/test_surface_native.py, tests/test_side_land.py, tests/test_separator_audit.py, water_flume_smoke and water_sheet_smoke: no case skips in every run.
