---
id: "FIX.383"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.383 — Tests: rewrite the remaining map-pinning tests as rules (room_mobs, redhorn_pass, notables, stairs/height_invariants pins, place_reading list, ways_ends)
## Goal and scope

Rewrite each remaining test that pins today's map (a fixed room, a named mob, an exact count, a hand-kept list) as a rule any correct map satisfies, or delete it. Named by the audit as self-breaking: redhorn_pass_smoke (one room's boulder), room_mobs_smoke (one fixed room's shop counter), notables_smoke (named mobs), stairs_smoke and height_invariants_smoke (pinned rooms), test_place_reading.py (hand-edited STALE_READINGS list), ways_ends_smoke (stale expectations). The five pinned tests rewritten after 11-03 went from red in about half their runs to about 1 in 7-22, which shows it works. wall_foot_courses_smoke was rewritten on 11-07 (fix/wall-foot-courses-by-rule).

Done when: Each named test rewritten as a rule or deleted; a red on a geometry edit means a real defect.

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

Named checks: redhorn_pass_smoke and room_mobs_smoke are rewritten as rules or deleted; each keeps passing on any correct map.
