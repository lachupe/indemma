---
id: "FIX.333"
kind: "fix"
status: "open"
priority: "P2"
area: "ground/ceilings"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 3d4fe24f5 (2026-11-02) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.333 — ceilings_smoke: room 63's side wall is 0.00 under the 8.33 ceiling since the landform audit
## Goal and scope

ceilings_smoke fails on main: room 63, side 3, wall 0.00 under a ceiling of 8.33. It broke at cee34f7f4 (landform
audit C1+F2), by mume-95's bisect, 2026-11-01.

## Acceptance

- Find whether the landform change leaves room 63's side with no wall where the ceiling needs one (a real defect: fix the
  cause for every room of its kind), or whether the smoke's rule is wrong for an open side.
- No per-room exception.

## Validation

ceilings_smoke on main's map tier; a trial bake if the land changes.

## Decisions and evidence

Bisect by mume-95 on arch, 2026-11-01 (reported to mume-7f); filed by mume-7f.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: Done. Cause: after the landform audit room 63's west side reads "rock" in a city room with no cave kit, so build_side left it to the open-country boulder band (no wall) while the ceiling plan treats any styled side as WALL. Fix: an indoor closed rock side no cave kit claims is walled in the room's masonry (room_sides.gd). ceilings_smoke green; the release bake shows the look.
Validation: none
Next action: reproduce on main's map tier, then fix at the source
Blockers / unverified: none
