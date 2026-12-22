---
id: "FIX.1106"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fc5dee4fbdce 2026-12-12"
closed: "2026-12-16"
---

# FIX.1106 — placement_contract red on main ca67ec5aba (release map tier)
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

The foot that failed is a water cave mouth (space:a-deep-valley, knob_water/bank_deep): ModelFooting seats a CaveMouth.WATER mouth at the waterline with no foot of rock by design. placement_contract_smoke's foot clause now skips water mouths as it skips building fronts.

## Handoff / resume

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: placement_contract_smoke skips CaveMouth.WATER.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: none.
Blockers / unverified: none

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: Every placed thing is within 0.05 of at() or its footing's rule: 1 off, ["space:a-deep-valley icon INTO_FACE: -0.81 over the lowest ground -8.07 and no foot down to it (foot inf)"]

Log: <storage>/tmp/indemma-gate-2266057/main-map/placement_contract_smoke.log. pkg29's landing gate did not run this test.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
