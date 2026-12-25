---
id: "FIX.887"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "mume-9f"]
landed: "17163155bc3c 2026-12-24"
landed_work: "17163155bc3c"
review: {"reviewer": "independent reviewer", "day": "2026-12-24", "sha": "17163155bc3c", "verdict": "land", "check": ["path_walk_smoke"], "remaining": "No 0.5 s delta test and no 10 repeated under_bridge runs: the test reads the whole walk line instead, which holds at every frame length. The new point was not seen on the real bridge 5012.", "source": "storage/topics/bugfixing-1223/review-887.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "17163155bc3c 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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
- A rule test (path_walk_smoke, check_deck_ends()) holds the whole walked line, on foot and mounted, at most 0.02 under the deck. The line is fixed at the walk's start, so a long frame only samples it; under_bridge_smoke unchanged.

## Validation

path_walk_smoke and under_bridge_smoke; quick_gate.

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


## State 2026-12-17 (old bugs batch 18): the dip is the bank's drawn ground at its seam with the deck's cell, a bake matter

Probe of today's main (a traced copy of under_bridge_smoke, not committed; log `<storage>/ticket-analysis-1216/oldbugs-18-fix887-probe.log`):
GroundField.stand_y() every 0.1 along five lines (z -1..+1) from the deck onto 5024. Deck 4.188, 5024's floor 4.061, river 0.83.
- x 3.0-7.9 from the bridge's centre: kind deck, 4.188. x 8.0 (the cell's seam): room 5024, shaped ground 3.978; it rises linearly to
  4.168 at x 9.0, then 4.12-4.17 on to 5024's spot. The same on every z: the bank's drawn relief falls 0.19 in its last unit before the
  seam, 0.21 under the deck and 0.08 under its own floor. The walk reads that drawn ground correctly (on_drawn_ground -> stand_y ->
  ShapedGround.surface_room, room 5024).
- Why the test was red 1 run in 4: the path from walk_through() always crosses that notch; walk_low() samples the figure once a frame and
  a headless walk is about 12 frames, so the lowest it sees lies anywhere between the notch's bottom and the bank's top. In bake1204's world
  the notch's bottom (3.37) lay under the check's floor (3.39); runs whose frames missed it passed. In today's world the bottom (3.978)
  is over the check's floor (min(4.188, 4.061) - 0.1 = 3.961), so the test is green whatever the frames: a run today saw 4.062.
- Not the walker: its height follows where it is. The walker's frame-independence holds (move_path tweens fixed points).
- The cause is the bank's relief edge towards a deck's cell: bake/layout_py/ground_edges.py cell_room() asks facing_in(layout, "", there)
  for the neighbour cell's ground, which in a bridge cell over water is the river ("On, the bridge's cell is the river's ground"), while the
  bank itself meets the deck (facing_in(layout, EAST, there) == BRIDGE). The baked record (GroundHeight "cr") then blends the bank's last
  unit towards that ground. bridge.deck_end (owner bake/land/settle.py:deck_ends, open) brings only the bank's FLOOR within a step of the
  deck, never its drawn seam.

Next action (a bake branch, its own worker): make the bank's drawn edge towards the cell of a deck it meets stand at the deck's end
(cell_room() / the relief edge, and the fact bridge.deck_end extended to the drawn seam), with a rule test over every bridge's banks:
the drawn ground within a unit of a deck's end is never under min(deck, bank floor) - clearance; and make under_bridge_smoke read the
ground along the walk's path (deterministic) instead of the frames it happens to sample. Needs a bake and a near picture of 5012's east end
on today's main (the step at the deck's end, from the road of 5024). Not a client-only fix.

## Note 2026-12-24

2026-12-24: cell_room() reading of 12-17 refuted (used for colour only). Lead: ShapedRooms.surface_room takes the first floor within 0.5 of the hint, not the nearest; candidate order changes while rooms build. Being proved on made-up rooms. Findings: storage topics/bugfixing-1223/b5-887-findings.md.

## Note 2026-12-24

Cause proved 2026-12-24 on the rented machine: Walker.ground_path() sampled the ground at 7 points at the walk's start; one fell into the bank's notch at the bridge's end (3.890 against the deck's 4.086), so the line ran up to 0.16 under the deck. A long frame only changed where the smoke sampled it. The notch itself (0.2) is bake work, not done: raise the bank's drawn relief edge to the deck's end level on the side facing a bridge.

## Independent review 2026-12-24 · 17163155bc3c · independent reviewer

- reviewer: independent reviewer
- day: 2026-12-24
- sha: 17163155bc3c
- verdict: land
- check: path_walk_smoke
- remaining: No 0.5 s delta test and no 10 repeated under_bridge runs: the test reads the whole walk line instead, which holds at every frame length. The new point was not seen on the real bridge 5012.
- source: storage/topics/bugfixing-1223/review-887.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
