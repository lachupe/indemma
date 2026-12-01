---
id: "FIX.367"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.367 — A neighbouring room's side door shows in view, and the ground audit class g went green through an unexplained probe change
## Goal and scope

While the player stands in 111710 Blackened Outpost, the side door of a neighbouring instance
(SideDoor_space_emyn-nu-fuin_111718_2, built by rooms/entrance_models.gd) is drawn in view. The user's decision on
feat/fixture-props-v2: "let it show, we will fix it later"; the branch landed as is. Second problem: tests/ground_audit_smoke
class g fails on this door at d7d29c84e and passes at 3b541f4f5 only after tools/terrain_faults_probe.gd had its scan moved
into a helper foreign_frames() (plus a wait of up to 10 s until another frame's views and roots are hidden). Nobody can explain
why that made it pass, so class g may no longer catch the door (or a class of such leaks).

## Acceptance

- SideDoor_ pieces of an adjacent instance are not drawn while the player is in another room's frame.
- ground_audit_smoke class g catches a neighbour's visible piece again (shown by it failing with the door visible).

## Validation

tests/run_all.sh --no-cache ground_audit_smoke; stand in 111710 and look at the door.

## Decisions and evidence

Decision of the user at the landing of feat/fixture-props-v2 (3b541f4f5, 2026-11-04): land as is, fix later. Probe change:
d7d29c84e to 3b541f4f5, tools/terrain_faults_probe.gd (foreign_frames()).

## Handoff / resume

Updated: 2026-11-04
Commit: feat/fixture-props-v2 at landing
Implemented: ticket only
Validation: none; class g green at 3b541f4f5, red at d7d29c84e
Next action: ask why rooms/entrance_models.gd SideDoor_ pieces of an adjacent instance stay visible, and restore the probe's catch
Blockers / unverified: why the probe refactor turned class g green is unknown
