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

## Decisions and evidence

- Evidence: <storage>/wide-1203/doorfit-r2b/seat.json and seat.log (FIX.922 slice 5b).
- These ways keep WayObject's leaf (the Coordinator, 2026-12-05); the leaf is not the problem, the geometry across it is.

## Handoff / resume

Updated: 2026-12-17
Commit: fix/935-way-clear-1217 (2c55ce4d25 and after)
Implemented: tools/model_door_check.gd measured every passage with full-size rays (0.4/1.1/1.8 m up, 1.5 m reach) and an unscaled
window, so in a miniature space the house model, drawn at the miniature's scale with a door sized for its figures, walled the tall ray
over its door; nothing stood across those ways. passage_rays() is now the one place the passage is made: its heights, reach and
across-limit (FIGURE_HEIGHTS, FIGURE_WALK_HEIGHTS, FIGURE_REACH, FIGURE_ACROSS_MOST, in figure units) are scaled by
PlayScale.figure() of the room, the window's width and depth by the view's drawn scale. Facts row figure.room_scale (owner
PlayScale.figure); rule test tests/model_door_passage_smoke.gd on made-up frames.
Validation: model_door_check.gd --seat-only on main's world (no bake; tool only): walled 18 -> 6 of 39; the count of ways WayObject
draws in a model's wall unchanged (26). The full 330 was not run.
Acceptance: partly met. "The five passage open" is not: 2224:south|2227:north is still walled from face a (face b is now clear); the
other four of the five were not in this seat-only run. The rule test covers the passage measure at a figure's size, not yet a space's
drawn rooms and shell standing clear of a way into it.
Still walled (seat-only), each stopped by:
- 113198:north|113201:south: from 113198, the space broken-hilltop;
- 13787:west|13788:east: from 13788, the space a-space-in-dunland-3;
- 14428:north|14432:south: from 14428, the space between-the-gates;
- 1880:north|17700:south: from 1880, Roof_17700 (the neighbouring building's roof);
- 2217:south|2219:north: from 2217, Roof_2219, and from 2219, Roof_2217 (each the other's roof);
- 2224:south|2227:north: from 2224, the space a-ruined-cottage (its TurfModel under Roof_2227).
Next action: a fresh worker probes each blocker (node path and AABB of the stopping mesh, as owner_of() prints with the path added) and
finds what places it across the way, then fixes that placement rule at its source.
Blockers / unverified: whether the six share one placement rule; the full 330.
