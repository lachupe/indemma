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
Decided 2026-12-17 (the Stabilize session, not the user): seen from outside, a passage into a house whose model the game puts
away on entering ends at the way's window. Implemented on fix/935-squashed-house-1217: model_door_check.gd asks MapRoof (turf
model, not keeps_inside, holds the room beyond and not this one) whether entering puts the model away, and passage_rays() then
stops at the window; rule tests in tests/model_door_passage_smoke.gd. Cause 2 fixed at its one place: LidPlacement.lid_transform()
leaves a lid whose cluster names a house model (MapRoof.named_model_of) unstretched, since SmialModel.named_area() already seats
the model on the drawn box; facts row house.model_seat, rule test tests/named_house_lid_smoke.gd.
Validation: model_door_check.gd --seat-only (no bake): walled 6 -> 3 of 39; the three Large_Tent ways and 2217 face a pass;
Roof_17700 and Roof_14432 now uniform (1.64, 1.83). tests/lid_height_map_smoke.gd 1048 lids, 0 floating.
Still walled: 1880 N (Roof_17700: the unsquashed Hobbit_Stone_Cottage, scaled by max(wide, long) to cover the drawn box, is
15.7 m deep on a box about 8 m deep; its front stands 0.41 m on 1880's side of the window); 2219 N (cause 3); 2224 S, now stopped
by a mesh of room 2223's view behind where the model stood (cause 5).
Question to the user 2026-12-17: "at room 1880 a hobbit stone cottage model is 15.7 m deep but its room's box is only about 8 m
deep, so after un-squashing it, the cottage's front pokes 0.4 m past the doorway into the room outside. How should such an oversized
house model fit its box?" Answer (the user): "Scale to fit box (Recommended)" -- "Scale the model evenly so its longer side fits the
box (min of width/depth): the cottage gets smaller but stays in proportion and inside its room. One rule for every named house."
ADR 0425. Implemented: SmialModel.named_fit() decides a named house model's one scale (min of across and deep over the model's size,
no taller than HOUSE_TALLEST); build_turf_model() uses it, and the bake reads its mirror bake/planes/building_size.named_fit()
(side_small.drawn_footprint, house_footprint.footprint), parity tests/test_named_fit_parity.py; facts row house.model_fit; rule
test: a named house model stays inside its drawn box at one uniform scale (tests/named_house_lid_smoke.gd, tests/test_house_pads.py).
Pool smials keep the cover fit. Review fix: the dead named-model clause in tests/lid_height_map_smoke.gd is dropped.
NEEDS BAKE: the house pads and side boxes the bake draws follow the new fit.
Review fix 2: the box is the drawn rooms, not grown by Smial.WALL_OUT (the user's "inside its room"; the way's window sits on the
drawn edge); the seat centre is unchanged. Rule test: a Large_Tent over the smoke's 1 x 0.5 room, door at the back and at the right,
keeps one scale and its turf_extent inside the drawn box (tests/named_house_lid_smoke.gd); it fails on the grown box and on the max fit.
Not stamped by tools/found_gd: the scale depends on which model side meets which box side, and when the house record has no front the
door's turn is guessed at draw time from the present cells (MapRoof.entrance(), FRONT_GUESSED); the bake's drawn_footprint does not
know the turn either. So the game computes it and tests/test_named_fit_parity.py keeps the bake's mirror in step.
Validation: model_door_check.gd --seat-only (no bake): walled 3 of 39; 1880 N passes. 14428 N: Roof_14432's Large_Tent (scale
0.71) stands inside the drawn room, its leaf 0.73 m wide and 0.22 m behind the window; the side rays (x +-0.6) and the top ray hit
the tent body around its narrow doorway (cause 1, the asset), the middle rays pass. Still walled: 2219 N (cause 3), 2224 S (cause 5).
Next action: causes 1 and 3-5 (part d).
Blockers / unverified: the full 330; pool smial models (no name) under a stretched lid; pictures of the tents and 1880 N from
outside, of 2217/2219 from both sides.
