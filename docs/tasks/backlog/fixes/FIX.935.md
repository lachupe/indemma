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
Commit: fix/935-way-clear-1217 (2c55ce4d25 and after); fix/935-blockers-1217 (state note)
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
Probed 2026-12-17 (fix/935-blockers-1217; node path, mesh, scale chain, leaf and every ray's hit point; no code changed). Every stopper
is a TurfModel, the house model MapRoof.build_turf_model() stands for the house the way enters, seen from the room outside it; from
inside, the model is put away and the passage is clear 9/9. None is a third building's roof across the way. The six do not share one
placement rule; five causes:
1. Large_Tent (113198 N, 13788 E, 14428 N; every tent way of the 39, none passes): the tent's body stands about 0.6 model units
   behind its door leaf (data/model_doors.json: opening depth 0.08), a niche, not a doorway through. Each ray passes the leaf and
   stops 0.37-0.6 m behind it. A fact of the asset, not of placement.
2. A lid stretched to a room drawn smaller than its cell squashes a named house model: LidPlacement.lid_transform() scales the
   roof (stretch.x, tall, stretch.y), meant for kit roofs (MAPEDIT.14), and build_turf_model() seats the model under it. Roof_17700
   (1, 0.71, 0.5): the Hobbit_Stone_Cottage half as deep as wide, its leaf 0.69 m out past 1880's window and its body 0.21 m out
   past it. Roof_14432 (1, 0.71, 0.5) the same with the tent.
3. A named model over a house with another way out: build_turf() stands it even when turf_open is not empty. Roof_2217's model
   covers its whole cell (z 840.1-855.9), its back wall across 2219 N (no house record fronts 2217 on this way).
4. One way, two windows: 2217 S at x 1724, 2219 N at x 1728; Roof_2219's door leaf spans x 1726.1-1729.7, so from 2217 the
   passage runs into the wall beside the door.
5. A miniature's house off its way: 2224 S, the space a-ruined-cottage (x0.44) stands Roof_2227's Ruined_Stone_Cottage with its
   leaf at z 882.6, 5.4 m short of face a's window (z 888); face b's window is at z 881. Face a is walled by the small house's
   back, inside 2224's own cell.
Evidence: <storage>/ticket-analysis-1216/fix-935b.md, b20/f935b-probe1..3.log.
Next action: the coordinator splits this: (1) is a model fact (the bake's model door table should know a doorway that is no
opening, or the tent is not a house a way enters); (2) a named model seats on the room's drawn box, not on a stretched lid;
(3)-(4) a house's model and its way's two windows agree on the one door; (5) a space's frame puts its way's window where the
room outside has it. A decision first: whether the passage on the outside face may run past the window into a house whose
model the game puts away on entering (tents and 14428 clear then; 1880 and 2224 do not).
Blockers / unverified: the full 330; pictures of 2217/2219 from both sides and of 1880 N.
