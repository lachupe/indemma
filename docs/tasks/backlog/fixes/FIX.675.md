---
id: "FIX.675"
kind: "fix"
status: "done"
priority: "P1"
area: "map/hand-layers"
renamed_from: []
owner: "unassigned"
proven: "fa085d1ebd31 2026-12-02 hand_edits_hold_smoke"
stage: "user"
stage_note: "proven 2026-12-02: hand_edits_hold_smoke pass on origin/main fa085d1ebd31"
---

# FIX.675 — hand_edits_hold_smoke red on main: bottom-of-the-well anchor 2122 vs 2123, 15 shipped hand positions lost

Area: map/hand-layers
Depends on: none
Owner: unassigned

## Goal and scope

`tests/hand_edits_hold_smoke.gd` fails on main c756b8052 (found by the FEAT.364 session while gating, 2026-11-27;
the coordinator asked for this ticket). Log: arch `~/mume/storage/jobs/feat364-main-hold.log`. Two checks fail:

1. `space:bottom-of-the-well-17874`: the hand anchored it at Forgotten Trail (2122), the layout has 2123.
2. "no hand position of the shipped layers is newly lost": 15 lost. Each says "the base of the room moved ... the
   hand's position still applies", for example:
   - Top of Lighthouse (1781) in `space:lighthouse-2`: (24, -84, 0) to (23, -84, 1);
   - Hidden Perch (8193) in the world: (434, -54, 0) to (440, -65, 0);
   - Moria (`space:moria`): Vestibule 38074, Mithril Storage 38075, Narrow Accessway 38112 and 38114, Large Cavern
     38151 and 38152, A Gigantic Cavern 38155 and 38157, ... (bases at z -2 now at z 0, shifted 2-10 cells).
   The full list is on line 6 of the log.

Find which landing moved these bases (a layout or readings change after the hand positions were written; the Moria
set moved together by about a storey) and fix the mechanism, not the 15 rows one by one (AGENTS.md principle 1): either
the layout should keep honouring the hand positions, or the hand layer must follow the change through
`tools/hand_merge.py` / the shipped hand layer's own tool. Decide which by reading the landing that moved them.

## Acceptance

- `hand_edits_hold_smoke` passes on main with the map.
- The bottom-of-the-well space anchors where the hand put it, or the hand layer names the new anchor with a reason.

## Validation

`hand_edits_hold_smoke` on arch with the map; `tools/quick_gate.sh`. A bake if the fix changes layout data.

## Decisions and evidence

Pre-existing: fails the same on main c756b8052 and on FEAT.371's branch (FEAT.364 Handoff). Not a client-language change.

## Handoff / resume

Updated: 2026-11-27 (ticket written)
Commit: none
Implemented: nothing yet
Validation: none
Next action: find the landing that moved the Moria/lighthouse/well bases
Blockers / unverified: none
