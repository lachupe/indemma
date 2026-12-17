---
id: "FIX.935"
kind: "fix"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# FIX.935 — A space's rooms or shell stand across a way into it
## Goal and scope

Found in FIX.922 slice 5b (tools/model_door_check.gd on the 12-05 bake). Five leaf ways whose seat face a model holds are walled: rays through
the way's window at a body's height meet what the game draws of a space or a room, not a doorway. The user's words: "refactor, not per-case
fixes".

- 101674:north|101675:south: from 101675 the space entering-a-damp-chamber (its LocalSpaceRoot) stands across the window;
- 106446:north|106718:south: from 106718 the cave shell (Secret_0, Shell_0) stands across it;
- 15689:south|15690:north: from 15689 the space hidden-camp;
- 17235:south|114952:north: from 17235 the space rael-s-alcove;
- 2224:south|2227:north: from 2224 a mesh of room 2223's view.

The class to find: a space's drawn rooms or shell (or a neighbouring room's wall) placed across a way into that space, so the player walks
through geometry. Find the one placement rule that puts it there (LocalSpaceRoot placement, the shell's cut, the room view's sides) and fix it
there, with a rule test; no per-room moves.

Fact and owner: <to find: the owner of a space's drawn placement at its way in (`tools/facts.py who`)>

## Acceptance

- tools/model_door_check.gd reports the five "passage open" (and no way it passed before walled).
- A rule test on made rooms: a way into a space has its window clear of the space's drawn rooms and shell at a body's height.

## Validation

Godot: tools/model_door_check.gd --keys=<the five> on the baked world (one Godot); the smokes of the rule's owner.

Named checks: a new test: test_way_window_clear.py (to be written by the fix: a way into a space has its window clear of the space's drawn rooms and shell at a body's height).

## Decisions and evidence

- Evidence: <storage>/wide-1203/doorfit-r2b/seat.json and seat.log (FIX.922 slice 5b).
- These ways keep WayObject's leaf (the Coordinator, 2026-12-05); the leaf is not the problem, the geometry across it is.

## Handoff / resume

Updated: 2026-12-05
Commit: wide10/doorfit-r2
Implemented: nothing yet (the record).
Validation: none.
Next action: look at the five from both rooms (the check's JSON gives the window's place) and name the placement rule.
Blockers / unverified: whether 2224's hit is a wall of 2223 standing on the line or a stray mesh.

## Capture

Capture rooms: 101675, 106718, 15689, 17235
Look from the south at the way into the space.
