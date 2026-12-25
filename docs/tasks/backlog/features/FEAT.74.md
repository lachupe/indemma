---
id: "FEAT.74"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/height-field"
legacy_id: "FEAT.74"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.74 — Up/down between neighbours: a real step in the land (a higher upper room, a cut face between them)

Request: the user, 2026-10-21, at 7038 Small Footpath / 7040 Small Rise and at 101482 A Field of Mixed Flowers: "you want a bit
more extra height and you want a much more radical drop. To justify the up / down exits".

Why it read soft (main 1e1ef118c, release bake 968d9904):
- tools/room_planes.py held the upper floor only `step_of()` over the lower: STEP_DEFAULT 2.0 (slope 1.5, hills 2.0, rocks 2.5,
  cliffs 3.0), on 16-unit rooms. Round 7038 the rises were 1.7-3.1.
- No face was made: under FACE_DROP 2.4 the side is a "slope", and over it a soft face band the membrane rounds.
- The old solve drew such a pair as a cut (surface_bake.room_cuts(): "an up/down pair across a side is a cliff the map says"), but
  the stage clears every cut; the massifs (FEAT.71) even counted up/down between touching rooms as a walk and kept that side soft.
- 968d9904: 497 up/down pairs of rooms that touch (575 across a side, 32 at a corner, less 26 walked by a compass exit too, 67 with
  water, 17 drawn on a lift); 402 rise less than the new table's step, 4 have a cut, 401 both.

## Design (as built)

1. **The neighbour step table** (planes_faces.STEP_WORDS_NEIGHBOUR, step_of(..., neighbour=True)): for up/down between two rooms
   whose rects touch (a side or a corner) and whose side no compass exit walks: cliffs/scarps/escarpments/precipices/sheer 8,
   ledges/rocks/boulders 6, hills/ridges 5, slopes 3, else 5. A number in the words between the two (a `rise` or `drop_across`
   relation, "rises ten feet") caps the step, so "N feet" words stay as they were. Ways up or down between rooms farther apart, and a
   pair a compass exit walks as well (7041 east/up 7073: a steep walk, not a face), keep the old table. The lower room keeps its
   floor (W_STEP_STAY 4 toward the story's floor): the step goes into the upper room's height ("a bit more extra height").
   Why 6 for rocks and the stay (the proxy: room_planes alone, its walked steps over 6.9 and dips, which match the bake's within 1):
   old table 72 / 30; rocks 8 101 / 69 (the first release bake: "rocks" is in a quarter of the pairs' words, median rise 8);
   rocks 6 92 / 58; rocks 6 and the stay 95 / 43 (chosen); default 4 95 / 40 (too little for the user's "more extra height").
2. **A cut face on their side** (tools/massifs.py, prepare_steps()/lay_step()/apply_steps(), run by planes_faces_stage.py after the
   tiles and before the massifs): the line is the upper room's side wandering STEP_WOBBLE 2.5 units over STEP_WOBBLE_SCALE 18 (7
   made tongues of the top a point or two wide: blades) with the room's own noise; the half of the upper room toward the side is
   its plane (clamped to its rect) up to the line, the half of the lower room its plane from it, eased out over STEP_BAND 5 points
   past them and over STEP_END 3 points past the side's shared stretch; the land jumps in one point (cuts.bin bits 0/1, the
   crossing in bits 2-7, as the massifs'). The massifs' rules: no cut on a side a compass exit walks (CLIMB is no walk), none with
   water across, none over water or a walk's tube outside the two rooms (inside them a walk runs on the room's plane), the stand
   areas and 2 units along the rooms' other walked sides kept as solved (eased over 2 points); a 3 x 3 median over the points laid
   at part weight (spikes where two sides' ends meet); built rooms, bridges and water are not cut; held floors with no rise are left.
   heights.json gets C on a side cut over half its length; the world gets steps.json (every pair: its sides, coverage, edges, the
   face's height). PF_STEPS=off leaves it out; PF_STEP_DEBUG=DIR dumps each side's arrays.
   - Corner pairs: the upper room's two sides toward the lower; where both are walked (7040 over 7038, walked to 7041 and 7039),
     the lower room's sides toward the upper instead, under the room across (7039's south side over 7038).
   - A pair inside a massif is the massif's: massifs.walked() no longer counts up/down as a walk, so MS.1 cuts its up/down sides too.
3. **The stair** stays the client's GroundWays (tools/found_gd/ground/ground_ways.gd): one way, drawn by the lower room, an arrow in the
   upper. It reads the land's profile (GroundHeight.at() sees the cut), so the face makes it a ladder (or a ledge path where the
   bake's ledges.json has one) against the face. No client change.
4. **The measure** (tools/updown_steps.py, any world): every such pair's rise against the table's step and the cut's coverage of
   its side; `under_no_cut` is the count of pairs that do not read as a step.

How it fits FEAT.71 and FEAT.73 (one owner of the cut faces): every cut after the tiles is written by the post-tile pass in
massifs.py (steps, then the massifs; FEAT.71 step 1's word_cliffs.py on origin/terrain/word-cliffs runs after them and only on
sides with no room across, so the owners are disjoint). The heights stay room_planes.py's: the step is one more inequality there,
not a new solver. FEAT.73's seats are built ground, which the steps leave alone; its P2 seat-edge cut belongs in the same pass
(lay_step()'s line is the shape to reuse). File overlap: planes_faces.py (step table, run_region's ineq line), room_planes.py (the
up/down inequalities), planes_faces_stage.py (one stash and one apply line, which word-cliffs also edits: a textual merge).

## Acceptance

- Release bake on the desktop against 968d9904: walked cliffs, steps, dips, blades, cones unchanged or explained; updown_steps
  `under_no_cut` down from 401.
- No new suite reds against 968d9904's.
- Off-screen before/after captures of 7038/7040/7041/7073, 101482 and one mountain pair.

## As built: FEAT.74's own release bake bac3a700 (2026-10-21)

From the merged tip bc1a5a627 (main d3a2caf52 + this branch), compared with main's release bake c84c1d5c; desktop
~/mume/storage/height-field/updown/full (script ../release_updown.sh, from release_cliffs.sh), c84c1d5c in ../waterspikes/full.
This bake is FEAT.74's measurement only: the release that lands is the combined one (main + terrain/word-cliffs + this branch)
the word-cliffs session runs. Two earlier bakes on the old base 968d9904 tuned it: S1 (rocks 8, no stay, a wander of 7 units)
and S2 ce6cce0c (rocks 6, the stay, the gentler wander), kept in updown/full1 and full2.

| measure (tools/shape_checks.py, tools/updown_steps.py) | c84c1d5c | S1 (on 968d9904) | S2 (on 968d9904) | bac3a700 |
| --- | --- | --- | --- | --- |
| up/down pairs that touch, measured (no walk, no water, no lift) | 497 | 497 | 497 | 497 |
| rise under the table's step | 398 | 18 | 17 | 38 |
| with a cut on their side (half its length or more) | 4 | 429 | 420 | 449 |
| under the step and no cut (`under_no_cut`) | 397 | 16 | 16 | 35 |
| rise p10 / p50 / p90 | 2.9 / 4.0 / 5.8 | 4.5 / 8.0 / 8.0 | 4.5 / 6.0 / 8.0 | 4.0 / 6.0 / 8.0 |
| verify | 0 | 0 | 0 | 0 |
| walked_cliffs | 20 | 25 | 22 | 22 |
| steps (walked floors > 6.9) | 73 | 101 | 96 | 88 |
| dips | 29 | 68 | 42 | 37 |
| grid_walked_cliffs | 166 | 563 (cut pairs as walks) | 147 | 125 |
| steps_cut: pairs cut (left out of the grid walks); blades, cones meant | - | - | 449; 38, 1 | 452; 46, 1 |
| blades near rooms (outside massifs and step cells) | 57 | 316 | 64 | 62 |
| cones | 3 | 6 | 4 | 2 |
| affinity ratio | 1.67 | 1.84 | 1.70 | 1.73 |
| near_census w2 [all, near rooms, near cuts] + massifs | [920, 398, 0] + 94 | [1379, 859, 459] + 89 | [967, 444, 67] + 85 | [1029, 506, 194] + 94 |
| suite: new reds | - | side_kinds | float, side_kinds | side_kinds (fixed by 292508815) |

bac3a700's stage report: 452 pairs prepared (179 built, 62 water and 27 bridge or built+water pairs not cut, 18 sides walked, 3 in
MS.1), all 452 with a cut, on 454 sides, 5496 cut edges (the chains closed past their ends), the face's mean jump 5.1; MS.1 314 cut
edges. The 35 left under the step without a cut: pairs the stage classes as built or held (trees and talans 21953, 21363, 117550,
116139, 1983, 109988; caves 119889, 113938, 7361, 16085, 112270; the castle 11466; the Small Hut 7731; the Impassable Mountain
rooms 119692-119696), which keep the old step since nothing cuts them, and a few natural ones under held neighbours (the Thorny Brush
rooms 5174-5225, 8296, 119337/119338).

Suite (384): 51 red. Against c84c1d5c's list (349 tests run there) instance_cache_smoke and reach_preload_smoke also show, but both
were red on 968d9904's full run; against 968d9904 the one new red was side_kinds_smoke's "brush 110169 north": 117997 across that
side is the foot of two up/down steps (118024 over 117998 over 117997, 8 each) and lies 6.7 under it, so the side is a drop and no
hedge stands on it. Added to the test's LEFT_TO_ANOTHER_BAND (292508815); green on bac3a700's world.
float_smoke (the loose ends of cut chains, 3.0% of its points on S2): the chains now run on past the faces' ends over the steepest
edges within 4 points (close_chains()); green.

The costs: 15 more walked pairs over 6.9, 8 more dips, 2 more walked cliffs, 5 more blades; all at the step rooms or a walk from
them (the step lifts the upper room over its walked neighbours; where two steps chain, the lower floor's stay cannot hold).

Captures (off screen, desktop, Forward+, 1280x800; left c84c1d5c, right bac3a700; pairs in the coordinator's shared notes folder
updown-caps/, full size in ~/mume/storage/height-field/updown/caps/{before,after}): 7038-n, 7038-eyes, 7041-ne, 7073-w (7038's
corner step is cut along 7039's south side; 7041 east/up 7073 is walked, so it stays a slope); 101482-n, -eyes, -row (the row
101481/101482/101485 over the pools: three faces with a ladder each); 8273-s, 8273-eyes (On Top of a Mountain over On the
Mountainside: a banded rock face with a two-stage ladder).

Seen in the captures, for the user to judge (not changed here):
- In the fields (7038) the face is earth-coloured with vertical streaks and nearly straight over one cell: the wander (2.5 units over
  18) is gentle; the mountains' faces are the banded rock.
- The client's way up a field face (GroundWays) draws loose planks standing off the face (7038-eyes), not a neat stair or ladder.

## Handoff / resume

Updated: 2026-10-21
Commit: terrain/updown-steps (the code final at bc1a5a627, the test 292508815; this record after)
Implemented: the table, the stay, the cut pass, the measure (tools/updown_steps.py), shape_checks' steps_cut, tests/test_updown_steps.py
Validation: see "As built" (bac3a700 against c84c1d5c; tests/test_updown_steps.py and test_massifs.py green)
Next action: the combined release bake (word-cliffs session) lands it; the user judges the captures; then the client's way up a
field face
Blockers / unverified: Compatibility renderer not captured; MS.1 not recaptured (its up/down sides now cut: 314 edges); the combined bake with word cliffs not measured here
Proposed TODO / changelog text: in the hand-over to the coordinator
Merged in 2026-10-29: FIX.125 (one class: a room up stands beside its room)

## Refresh 2026-12-22

On main: tools/updown_steps.py and its test, baked since. "The combined release bake lands it" is over. Left: the client's way up a cut face, which belongs to FEAT.272 (ways up and down). Open: an independent review and the named check (tests/test_updown_steps.py).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
