---
id: "FIX.432"
kind: "fix"
status: "done"
priority: "P1"
area: "rooms/exits"
renamed_from: []
owner: "unassigned"
landed: "0cba3afbb6e2 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "f0f699cb14fa", "verdict": "land", "check": ["test_cave_shell.py", "door_leaf_fit_smoke"], "remaining": "after the bake pictures from both sides: 5532 east, 17783 west, 17874 west, 119205 west, 8599 west, 38094 south", "source": "storage/topics/bugfixing-1224b/review-independent-432b.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "0cba3afbb6e2 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-432"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.432 — The exit out of 5532 is unrecognisable: only some rock on the ground
## Goal and scope

The exit out of 5532 isn't recognisable: just some rock on the ground.

## Acceptance

- The way out of 5532 reads as a way (an opening, a path or a mouth per the edge record), not loose rock.

## Validation

a picture before/after; the smoke of whatever rule it turns out to be.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

## Handoff / resume

Updated: 2026-11-10 CET (re-check on main ea7b20319, branch fix/429-432-relook)
The drawers: inside, 5532:east is the bake's side (SideDraw: kit_a cave, doorway cavekit/gate-rock, leaf heap "looserocks"): a cave arch
with a heap of rock in it, opening to the field; it reads as a way (storage/captures/relook-1110/before/b432-east.png, storage/captures/relook-1110/before-open/b432-open-east.png).
Outside, 5533:west is the Portal's front (edge 5532:east|5533:west: kind drawn, way_kind portal, portal {face b, icon cave, look model,
natural, space space:shallow-cave-2}): PortalIcon -> CaveHole, a hole on flat ground in a boulder ring, under the hidden door's cover
(doors["5533:west"]: leaf heap, cover rocks, found_leaf boulder). That is the "rock on the ground" (storage/captures/relook-1110/before/b432-5533-west.png;
opened, storage/captures/relook-1110/before-open/b432-open-5533-west.png, identical: the cover does not part in the capture).
For P2.2: the words of 5533 ("A high cliff wall blocks the way to the west") and 5532 ("stones fell on top of the cave mouth to the
east") put the mouth in a cliff face; CaveHole stands where no face stands behind the way (CaveMouth.natural()/ModelFooting.inset()).
The fix is the land's: a face (cliff/bank) on 5533's west for the mouth to be set in (bake relief/cliff for the words' cliff wall), or
the portal's look a mouth in its own rock (portal look/model of space:shallow-cave-2), with the rock heap in the mouth, not a hole in
the field. No client change made.
Next action: P2.2 / bake.

(Older handoff below, history.)


Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find which drawer owns that side first
Blockers / unverified: none

Capture rooms: 5532

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Inside 5532 the east exit is only a 'looserocks' label over a thin dark slot in the cave rim; no cave arch or rock heap that reads as a way. The outside side (5533 west, the hole in a boulder ring) was not captured.

Look at: 5532 east from inside at ground level, and 5533 west outside: a cave mouth set in the cliff with the rock heap in it

Pictures:

## State (2026-12-17, old bugs batch 6)

Outside, solved another way: on main 1a36bd05f7 (release bake 2026-12-17) data/world/mouth_seats.json has 5533:west `drawn` pocket,
land `raised` round it and frame p1_natural_rock_arch: FIX.1173 (landed 8cfaff737d44) sets a cave mouth on flat land into a hill
where the cell beyond is free, which is the "face for the mouth to be set in" this ticket asked. The hole in a boulder ring on flat
ground is gone. Inside: the edge record of 5532:east is a heap leaf "in the cave's own arch", label looserocks; the 12-01 verifier saw
"a thin dark slot in the cave rim". Not confirmable without a picture (no captures in this pass). Next: the picture verifier with
FIX.1173's shots: 5532 east from inside at ground level, 5533 west from the road.

Capture rooms: 5532, 5533

## State (2026-12-19, Laptop stabilization round 2): outside solved, inside is the cave shell's; handed back

Pictures on the test machine (main 4171ecc092 + FIX.1000 only, which does not touch this):
<storage>/ticket-shots/fix1000-432-1219/FIX_432__5533-side-west.png, -overview (outside), FIX_432__5532-top.png and
FIX_432__5532-eyes-0/90/180/270.png (inside).

- Outside, 5533 west from the road: a dark round-arched cave mouth set in a rock cliff face. It reads as a way
  (FIX.1173's pocket and p1_natural_rock_arch). No rock heap shows in it.
- Inside, 5532: the cave shell is a small closed round bowl. No eye view (0, 90, 180, 270) shows any opening, and the
  top view puts the "looserocks" label at the room's east edge, outside the bowl. No neck, arch or heap reaches the
  window. The way out has no mouth at all from inside.
- Owner: bake/cave_shell (facts `shell.side_end`, owner bake/cave_shell/rooms.py:end_of; `frame.way_out`,
  bake/side_pieces/frame_land.py:frame_ways_out). The edge 5532:east|5533:west is kind drawn, passage into-space, a
  hidden door (looserocks, leaf heap in climb_doorway cavekit/gate-rock), so it is a framed window
  (way_records.framed_windows()) and field.necks() should close the rock round that window with the arch filling it.
  The bowl stops well short of the room's east side, so either the way is not among the shell's ways out or the neck
  never reaches the side. Not traced further.
- Why handed back: a cave-shell change only shows after a bake, and workers do not bake (ADR 0140). Next: in the bake,
  check whether (5532, east) is in shell_rock.frame_ways_out() and framed_windows() for shallow-cave-2's place, and what
  necks() returns for it (bake/tools/cave_shell_census.py way_out_rock); then the rule test in tests/test_cave_shell.py:
  a framed way out of a one-room cave instance reaches the room's side through the shell.

## Note 2026-12-25

In work since 2026-12-25 04:40: branch fix/432-cave-way-out-1225, a worker of the Bugfixing session (the way out seen from inside 5532).

## Note 2026-12-25

2026-12-25 (Bugfixing), main 2b2f4c53c2: from inside 5532 the east side shows a door-shaped opening in the rock, filled with the loose rocks, labelled 'Plains beside the Road' (storage/rented/results/fix-432-cave-way-out-1225-1225-043852-3993115/pics/r5532-unfound-eyes-e.png). From inside the exit is a plain door (secret only from 5533), so it always shows. No code change. Left: the stones read as a smooth slab rather than a heap; the user judges the look.

## Independent review 2026-12-25 · 0cba3afbb6 · reviewer-432-25ff32f0

- reviewer: reviewer-432-25ff32f0
- model: Gemini
- day: 2026-12-25
- sha: 0cba3afbb6
- verdict: land
- check: test_cave_shell.py, door_leaf_fit_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.432.md
- recorded_by: unregistered

## Independent review 2026-12-26 · 0cba3afbb6e2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0cba3afbb6e2
- verdict: hold
- check: test_cave_shell.py, door_leaf_fit_smoke
- remaining: Saved test runs, pictures before and after, count of the rubble doors that change, the bake hand-over.
- source: storage/topics/bugfixing-1224b/review-independent-432.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 0cba3afbb6e2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 0cba3afbb6e2
- verdict: hold
- check: test_cave_shell.py, door_leaf_fit_smoke
- remaining: On main ca7a9daceb the leaf's height can become the cave's ceiling; measure at the side point and assert it.
- source: storage/topics/bugfixing-1224b/review-independent-432.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · f0f699cb14fa · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: f0f699cb14fa
- verdict: land
- check: test_cave_shell.py, door_leaf_fit_smoke
- remaining: after the bake pictures from both sides: 5532 east, 17783 west, 17874 west, 119205 west, 8599 west, 38094 south
- source: storage/topics/bugfixing-1224b/review-independent-432b.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
