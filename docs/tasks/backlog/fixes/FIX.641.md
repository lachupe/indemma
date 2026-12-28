---
id: "FIX.641"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "c3415e17a2b6", "verdict": "land", "check": ["test_shell_rock.py"], "remaining": "pictures of the freed storeys after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-1741.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.641 — Built rooms beside cave 5114 (weathertop-2) read as flat floating slabs
## Goal and scope

Seen in the Cave session's FIX.626 captures on c8a67a35f (storage/tmp/cave-all/fix626b/sheet-other.png): the built rooms next to cave 5114 in weathertop-2 still draw as flat floating slabs.

## Acceptance

- The rooms beside 5114 stand on their land or in their building, not floating.
- 5114 itself unchanged.

## Validation

Off-screen capture of the room; quick gate.

## Decisions and evidence

Not yet traced to code.

## Handoff / resume

Updated: 2026-11-24 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: reproduce with a capture
Blockers / unverified: none

### State 2026-11-25 (WIP on fix/640-shell-surround, not for landing)
- Cause (FIX.640 and FIX.641 alike): InstanceSurround.follow() hid the whole surround in every cave-shell frame, its way-out land past a
  mouth and the ground round built rooms too; and the frame's baked land (FrameLand, bake/frame_land.py) spread its open rooms' land over the
  whole frame, which the surround's rock had covered round the caves.
- WIP: SurroundField leaves bare the points nearer a shell room than any other (`shells`, as a look-out's opening); the surround stays shown;
  frame_land.py makes the points nearer a shell room than any other ROCK (shelled(), the same partition; 58 frames change, only shell frames).
- Seen (storage/tmp/cave-all/fix640c/sheet.png, the new frame_land.bin dropped into the worktree, no bake): the pale sheet round deep caves
  is gone (9447, 112300); 8438's mouth still shows no land outside it, and 5114's built neighbours still read as slabs over pale terraces.
- Next: why the way-out strip (InstanceSurround.way_out()) draws nothing past 8438's mouth (a frame with a land takes ground from FrameLand
  only: the strip's ground is not laid there); 5114: what the slabs are (built rooms with no surround rock: check their sky and holes).
- 2026-11-25 later: 8438 is Goblin-town's front room (south to the mountainside 8437). The frame's land made every point nearer a shell
  room rock, the strip past the mouth too, so nothing stood outside it. frame_land.outside()/mouths_of(): a cell's depth past each way
  out to another space stays land. Preview: storage/tmp/cave-all/fix640d. Open: frame_land.shelled() judges rooms with no kit, the shell
  with their kit (ABR's orc rule on feat/abr-caves): align them once that lands.
- 2026-11-25 fixed (storage/tmp/cave-all/fix640e/sheet.png): in a frame the cave shell draws, the frame's land is only round its rooms
  under the open sky (as far as they spread) and a cell past each mouth; the rest is rock. Goblin-town's one open field (9340) had spread
  land under all 280 rooms, and weathertop-2's roofed tombs and laboratories stood on pale terraces. The land reads the shell's own owner
  rule (rooms.frame_rooms(): kits, the orc rule), and the surround gives way only round shell rooms. 8438 sits in Misty Mountains rock
  with ground past its mouth; 5114's terraces are gone; 9447 and 112300 unchanged.

Capture rooms: 5114

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the shots of 5114 are dark top-down views; the built rooms beside the cave show as open stone-floored boxes set in a flat dark plane with no visible surround rock, so whether they still read as floating slabs cannot be told.

Look at: room 5114 and its built neighbours in weathertop-2 from a low side angle with more light: do they stand in rock or as slabs over terraces

Pictures:

## State 2026-12-17 (old-bugs batch 10): the fix is on main, needs the low lit picture

The cause and its fix landed with FIX.640 (done; the 2026-11-25 state above, branch fix/640-shell-surround): in a frame the cave shell
draws, the frame's land lies only round its rooms under the open sky and a cell past each mouth, the rest is rock
(bake/side_pieces/frame_land.py shelled()/shell_plane(); bake/cave_shell/rooms.py frame_rooms()). The 2026-12-01 verification was
UNSURE only because its shots were dark top-down views.

Wanted: today's main, hour 12.0, room 5114 Limestone Cave and its built neighbours in weathertop-2 (5113 and the roofed tombs and
laboratories round it), a low side view with light: do they stand in rock, with no pale terrace or floating slab under them?

## Look 2026-12-25

Not decided by the pictures of the 10:15 bake: see storage/topics/bugfixing-1224b/look-findings.md for what is still to be looked at.

## Independent review 2026-12-25 · b2b6441f6299 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b2b6441f6299
- verdict: hold
- check: test_shell_rock.py
- remaining: facts.json row and frame_land.py text; bake 7k 7s; pictures of several of the 128 storeys
- source: storage/topics/bugfixing-1224b/review-independent-1741.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · c3415e17a2b6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: c3415e17a2b6
- verdict: land
- check: test_shell_rock.py
- remaining: pictures of the freed storeys after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1741.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-161929-4133904/pics/a*.png (4020 5114 987 99390 113342 113714 115474 115894 115919 119131). The rooms stand between their walls with rock or earth beside them; none reads as a floating slab in the ones opened full size (987, 113714, 115474). Left: flat black angular faces beside 987 and 115474. 5113 still to be looked at.

## Seen in the new world

5113 looked at (storage/rented/results/tmp-bf-nobake-on-main-1226-1226-164928-549136/pics/h5113.png): it lies in its rock, not floating. Left: along its north wall jagged pieces of the floor stick out over the rock's edge.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
