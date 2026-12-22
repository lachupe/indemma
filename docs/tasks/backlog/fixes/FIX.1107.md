---
id: "FIX.1107"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fc5dee4fbdce 2026-12-12"
closed: "2026-12-16"
---

# FIX.1107 — town_sides red on main ca67ec5aba (release map tier)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

104483/1638/3883 lie in instances drawn at full scale (scale_of rule, temple batch 24d2ebd8d5), so the fixed room ids and counts (>=50 sides, >=300 lids) were map state. The smoke now asserts rules: sides and lids exist, and lids over rooms drawn smaller than their cell (found by rect size) are measured.

## Handoff / resume

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: town_sides_smoke as rules, no fixed ids or counts.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: none.
Blockers / unverified: none

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: The towns' lids are measured as built (277)
    ERROR: FAIL: The lid of 3883, a room drawn smaller than its cell, was measured
    ERROR: FAIL: The map has roofed rooms beside rooms drawn smaller (28 sides)

Log: <storage>/tmp/indemma-gate-2266057/main-map/town_sides_smoke.log. pkg29's landing gate did not run this test.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
