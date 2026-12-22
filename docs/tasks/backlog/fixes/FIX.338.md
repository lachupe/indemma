---
id: "FIX.338"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.338 — The bridge at 104369's upper right is flaky: its ends do not sit on the new lower banks of the water work
## Goal and scope

The bridge at the upper right of 104369 (River Lhun) is flaky: its ends do not sit on the new, lower banks the water work
(release 2026-11-01b) made (the user's look, 2026-11-01). A bridge's ends stand on the banks it spans, whatever their height.

## Acceptance

- Every bridge's two ends meet the land at its banks (no gap, no end in the air or buried), checked over all bridges.
- 104369's bridge reads right by eye.

## Validation

A bridge-ends rule over the shipped pack (bridge_deck / ways_on_ground smokes or a new one); a look at 104369.

## Decisions and evidence

The user, 2026-11-01: "the flaky bridge at 104369's upper right". The water work lowered banks (closed_side_banks, the cut's fade).

## Handoff / resume

Updated: 2026-11-01 CET (integrator)
Commit: none
Implemented: nothing
Validation: none
Next action: measure the bridge's ends against the land at its banks on the 2026-11-01b pack.
Blockers / unverified: none

Audit 2026-12-17: still open: nothing implemented, Commit: none; no later ticket or commit names the bridge at 104369 (FIX.337 covered the trees only).

## Closed (2026-12-17)

Already done on main; the all-bridges part is FIX.798's.
- The bridge at 104369's upper right is the Iron Bridge 238 (902, A Trunk Bridge over the Tributary, beside it). Measured on
  main's shipped world with tools/bridge_ends_probe.gd (--rooms=238,902): 238's deck walks at 0.19 and the land at both ends
  is -0.03, +0.24 one unit past, +0.27 two and four past; 902's walks at 0.66 and the land at its ends is 0.40-0.59. Every end
  is within 0.3 of the walk (the probe's blocked step is 0.6); the river lies 3 under the middle. No end in the air or buried.
- Every bridge's ends: one rule, bridge.deck_end (bake/land/settle.py deck_ends(), FIX.798 step 5), brings each bank to a
  walkable step of its deck, and bake/verification/checks.py deck_end_faults() reads every pair back. On main's heights.json:
  125 pairs, 4 listed unmet, 112 held, 9 faults (118738, 119246, 12833 twice, 13669, 14893, 21924, 7014, 7176), none at 238
  or 902. Driving those to 0 and making `deck_ends` a rule check is FIX.798's next action, not a second record here.
