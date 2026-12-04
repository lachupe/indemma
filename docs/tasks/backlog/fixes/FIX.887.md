---
id: "FIX.887"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.887 — A walking figure dips 0.11 under a bridge deck at a long frame (under_bridge_smoke red 1 run in 4, bake1204)
## Goal and scope

bake1204's gate on its baked world (2026-12-04) failed tests/under_bridge_smoke.gd once: "Walked onto the bridge from 5024, the figure
stays on the deck in its cell: lowest 3.38, deck 3.49" (5012 Bridge over the Nen-i-Sul). The same code against the same world passed it
three times of four (Blue Mountains' bisect: storage/houses-sides-1202/lane7/ub-*.log); no branch of the package moves anything the walk
touches there (FloorClear lifts nothing in 5012 or its sides; the bridge is a span). The gate's log shows a 499 ms frame before the check.
So the walker sinks a step at the deck's edge when a long frame falls on the step: the figure is drawn 0.11 under the deck for a frame.

The check takes the figure's lowest y over 600 frames (walk_low()), so a load spike makes it flaky. The fix makes the walker
frame-independent at a deck's edge (the height it stands at follows where it is, never how far one frame carried it), not the test looser
(the Coordinator, 2026-12-04).

Fact and owner: <tools/facts.py who: the walker's height on a deck (Navigator / GroundField.stand_y)>

## Acceptance

- Stepping onto a bridge deck at any frame length, the figure never stands under the deck's walk by more than the walk's clearance.
- A rule test that walks the step at a forced long frame (a delta of 0.5 s) as well as at the normal one; under_bridge_smoke unchanged.

## Validation

under_bridge_smoke repeated (10 runs green); the new long-frame check; quick_gate.

## Decisions and evidence

- Found and bisected by the Blue Mountains session, 2026-12-04; ticket at the Coordinator's word.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: red 1 run in 4 (bake1204 attempt 5 world)
Next action: find where the walker's y follows the ground on a deck's edge and how it steps per frame
Blockers / unverified: whether the dip is the walker's or the ground sample's at the edge

Reading 2026-12-04 (wide2/blue-mountains, the Blue Mountains session): the walker is frame-independent already. EntityView.move_path()
tweens between the path's points and _travel() stands the figure at ground_under(point), the ground under that very position (read from
the point's own height): its height is a function of where it is, not of how far a frame carried it. So the 0.11 dip is most likely a
narrow strip at the deck's edge where ground_under() answers under the deck; whether a run's frames land in it is chance (1 run in 4),
the long frame only one way of landing there. Correct the goal: the ground read under a walking figure at a deck's edge never falls under
the deck's walk (the owner of what a figure stands on: GroundField.stand_y(), fact ground.under_point); the test's sampled lowest is then
steady. Next action: probe ground_under() along the path from 5024 onto 5012 every 0.05 units, both ways, and find the strip.

