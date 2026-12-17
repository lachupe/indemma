---
id: "FIX.338"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
