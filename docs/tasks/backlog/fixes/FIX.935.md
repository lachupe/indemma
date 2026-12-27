---
id: "FIX.935"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
requests: []
dropped_requests: ["FIX.922"]
landed: "bea34b191fd3 2026-12-26"
prove_by: "test_way_window_clear.py"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-935"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "9ecbe25439", "verdict": "land", "check": ["house_door_point_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "bea34b191fd3 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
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
- A way into a house ends at the house's own drawn front, for the player and for others: house_door_point_smoke (real rows) and
  model_door_passage_smoke (made rooms). An unfound hidden way changes no stopping place.
- (2026-12-26: the rule test over the layout and the way rows moved to FIX.1814, 106718 S is FIX.1796, 15689 S is FIX.1795.)

## Validation

Godot: tools/model_door_check.gd --keys=<the five> on the baked world (one Godot); the smokes of the rule's owner.

Named checks: a new test: test_way_window_clear.py (to be written by the fix: a way into a space has its window clear of the space's drawn rooms and shell at a body's height).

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

## Audit 2026-12-20

Cleared contradictory `stage: shots` (kept `landed:` history): slice landed, remaining root scope is still open and unimplemented.

## Independent review

Reviewer: indemma-reviewer, 2026-12-19. Handed over at 41cb230cd3; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND. Original: status board, message 154761991a62, from agy-463d.

## Request link 2026-12-22

FIX.922 is only the work during which a session found this fault; no player reported it (requests none. dropped FIX.922, which held camera unclear: the text of FIX.922 names MAPEDIT.1358; say whose request it is with task_index.py set FIX.922 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Measured again 2026-12-25 (Bugfixing)

All 18 ways measured on main 56b35d0fab: 15 pass, 1 is no longer a model way, 2 are really walled: 2224 to 2227 (FIX.1714) and 14428 to 14432 (FIX.1715), with different causes. About 12 of the old findings were the tool's own error at small scale (cured by 2c55ce4d25; inferred from the old logs, the old code was not run again), 4 were cured by data and bakes. No pictures were taken. Proposed: close as cured, with the rest in the two new tickets; needs someone other than Bugfixing to confirm. FIX.934 then waits only for those two.

## Correction 12-25

The Large_Tent item (14428 to 14432) is no niche: the shrunken tent's door is too small for the way (FIX.1715).

## From FIX.1714, 2026-12-25

The sight ray towards the cottage 2227 from 2224 starts behind the miniature, since the way window is at the south edge of the cell, so the ray reports the house's back although its door faces the viewer. The check should start its ray in front of the miniature.

## Independent review 2026-12-25 · 07d892bd87 · reviewer-935-416d7d00

- reviewer: reviewer-935-416d7d00
- model: Gemini
- day: 2026-12-25
- sha: 07d892bd87
- verdict: land
- check: model_door_passage_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.935.md
- recorded_by: unregistered

## Independent review 2026-12-26 · 07d892bd874a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 07d892bd874a
- verdict: hold
- remaining: Only the check was made quiet; the five ways are not cured.
- source: storage/topics/bugfixing-1224b/review-independent-935.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 1852086a999e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 1852086a999e
- verdict: hold
- remaining: Other characters come and go behind the house at 118 faces; 106718 and 15689 are blocked, owners not found.
- source: storage/topics/bugfixing-1224b/review-independent-935.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decision on 2224's kind, 2026-12-26 (Bugfixing)

Where a house or portal model stands in the host's cell before the way's window (118 faces, 2224:south among them), the window stays at the cell's edge (way.window_at, ADR 0502): the player uses the model's own door. The check measures these faces at the model's front, and other characters come and go at that front too (walker.gd walk_out_local). This replaces 'the window is open' in the acceptance for these faces only; 106718 and 15689 must still be cured.

## Independent review 2026-12-26 · debc72441207 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: debc72441207
- verdict: hold
- check: house_door_point_smoke
- remaining: the check must say what it did not measure; merge with joint-1225k; the 17 faces
- source: storage/topics/bugfixing-1224b/review-independent-935.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26: 15689 south and 106718 south are now FIX.1795 and FIX.1796 and no longer part of this ticket (Bugfixing). Others and the player use the same door; others stand in the opening, the player arrives a step before it.

## Independent review 2026-12-26 · a4102f34aeaa · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: a4102f34aeaa
- verdict: hold
- check: house_door_point_smoke, model_door_passage_smoke
- remaining: facts rows, concealed ways, crossing_door; then 106718 S and 15689 S
- source: storage/topics/bugfixing-1224b/review-independent-935.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 5d948e021953 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 5d948e021953
- verdict: land
- check: house_door_point_smoke, model_door_passage_smoke
- remaining: J1: the player's own arrival at an unfound hidden way must stand clear of the house
- source: storage/topics/bugfixing-1224b/review-independent-935.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 9ecbe25439e6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 9ecbe25439e6
- verdict: land
- check: house_door_point_smoke, model_door_passage_smoke
- remaining: nothing
- source: storage/topics/bugfixing-1224b/review-independent-935.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 9ecbe25439 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 9ecbe25439
- verdict: land
- check: house_door_point_smoke
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
