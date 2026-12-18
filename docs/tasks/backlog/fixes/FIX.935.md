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
## State 2026-12-17 (old bugs batch 20)

Still real and wider than the five of 2026-12-05. On main 708a8646f0 (one headless Godot each; logs in
`<storage>/ticket-analysis-1216/b20/`):
- `tools/model_door_check.gd --seat-only` (mdc-seat.log): 39 ways a model's own leaf draws, 21 pass, 18 walled, every leaf moving.
  15 are stopped, from face a's room, by that room's own space as the game draws it (`stopped by space space:<id>`), and 3 by a
  neighbour's roof: 105508 W, 110560 N, 110561 N, 113198 N, 117865 E, 118073 W, 118082 W, 118133 N, 118134 N, 118163 N, 13787 W,
  14428 N, 17287 S, 17289 W, 1880 N (Roof_17700), 2217 S (Roof_2219), 2224 S (Roof_2217), 3175 W.
- Without --seat-only (mdc-all.log; stopped by the 900 s run limit after 24 of 330 model-drawn ways): 16 of the 24 walled, most by the
  space's icon model at the way in (`stopped by model space:<id> house|hut|tower|chapel|cave`) or its shell (Shell_0, Shell_2), several
  with no leaf the door state moves (those are FIX.934's tool reach, not this class).
- Of the five first ways: 2224:south|2227:north is now drawn by the cottage model (ADR 0259) and still walled (Roof_2217); 15689|15690 now
  `land` / kit with WayObject's leaf; 101674 kit on both faces; 106446 and 17235 keep a model face. No rule found yet: the next worker
  starts from the window ray of one `stopped by space` way (e.g. 118073:west|118154:east, a field space and a world house) and names the
  placement (LocalSpaceRoot's drawn bounds at a way out of the space).
- Size: one fresh worker for the placement rule plus a rule test; needs a bake and pictures of two of the ways after.
