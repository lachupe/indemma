---
id: "FIX.384"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.384 — Tests: check worktree prerequisites once at the start of a run (native build, store pull, water bins) instead of 15 smokes going red
## Goal and scope

13 smokes (native_*, gag_*, grip_hold, crowd and others) go red in a fresh worktree because the GDExtension is not built, and water_flume_smoke / water_sheet_smoke because data/world/water.bin is missing. Check those prerequisites (native libraries built from their sources, store pulled, world present) once at the start of tests/run_all.sh and quick_gate.sh, and stop with one clear message (exit 75, not ready) instead of letting each test fail.

Done when: A worktree without native build or store gives one 'not ready' line and no test reds.

## Decisions and evidence

Evidence: test audit 2026-11-07 (arch:~/mume/storage/test-audit-2026-11-07/REPORT.md and tests.csv; gate records 10-23..11-07, logs 10-31..11-07), following the 2026-11-03 audit (arch:~/mume/storage/test-audit-2026-11-03/PROPOSAL.md). AGENTS principle 2: tests guard rules, not map state.

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none
Implemented: nothing
Validation: none
Next action: pick it up as part of a test-cleanup track
Blockers / unverified: none
