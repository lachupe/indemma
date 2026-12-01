---
id: "FIX.332"
kind: "fix"
status: "open"
priority: "P2"
area: "props/tests"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "likely-fixed sweep 2026-11-27 (medium): handoff says landed/fixed and names main commit 50010e35f"
---

# FIX.332 — props_smoke counts shelves and benches the reread no longer places (1765, 38115)
## Goal and scope

props_smoke fails on main: 1765 shelf 3<4, 38115 bench 2<3. It broke between cee34f7f4 and 50010e35f, that is, at
fff34be11 (readings_sides rebuilt on the shipped land) or the merge c27b43344 (mume-95's bisect, 2026-11-01).

## Acceptance

- props_smoke asserts rules (a prop stands on its floor, inside its room, nothing overlaps), not per-room counts of a kind.
- If the reread places fewer shelves or benches than before, that is the reread's decision (FEAT.126), not a defect.

## Validation

props_smoke on main's map tier.

## Decisions and evidence

Bisect by mume-95 on arch, 2026-11-01 (reported to mume-7f); filed by mume-7f.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce on main's map tier, then fix at the source
Blockers / unverified: none

Capture rooms: 1765, 38115
