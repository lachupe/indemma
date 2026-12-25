---
id: "FEAT.140"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.140"
owner: "unassigned"
track: "House kit track"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.140 — Moria layout derived from the room graph, texts and lore: heights over the graph, derived plan, no MMapper or Pandora input

## Goal and scope

The user, 2026-10-28: "based on moria study, can you try and step by step invent your own moria layout? ... There are
hints, there are obvious layers, there are ceiling heights and halls and architecture. But the basic layout in 3d and
layered on top of each other? Without mmapper influence, without pandora, just by geometry, graph theory, and a bit of
knowledge what is where?"

Derive Khazad-dûm's 3D layout from three inputs:
- its room graph: exits as soft direction hints, plus up and down;
- the room texts: heights, slopes, ceilings, halls, stairs, chasms;
- lore anchors.

MMapper's coordinates and the Pandora layout are not inputs; they are used only afterwards, as comparison. The output
is a generated layer under data/overlays/layout_hand.json (rooms.<key>.local.at [x,y,z], elevation, origin
"derived"), so that hand moves still win. The same scripts are meant to serve Goblin-town, Dol Guldur and the
Barrow-downs later.

The study, plan and proof of concept are in indemma-knowledge/proposals/moria-layout-2026-10-28/:
- METHODS.md: the methods compared;
- PLAN.md: stages 0-8 with inputs, outputs, checks and metrics;
- tools/moria_layout_poc.py;
- out/: levels.md, rooms.json, moria_levels.svg and .png.

Inputs: the instance reading's dumps and spaces/moria.part1-5.md
(indemma-knowledge/proposals/instances-2026-10-28/), and readings/cloud-summaries/moria-ways-*.md.

## Method (from METHODS.md)

Moria is not built in flat levels. Its roads slope: Azaghal's Way climbs +23 units over 24 rooms, and ramps join 802
rooms into one connected floor spanning 13 storeys. So the method is a height field over the graph, not integer
levels:
- **A. Heights** by weighted least squares on the text's pair facts. Weights: stated 0.8, implied 1.2, slope rows; a
  bare up/down exit is 1 storey; "nothing said" is a weak zero. The West-gate is fixed at 0.
- **D. The plan** by least squares on the exit directions as soft constraints, with stairs stacked over their foot
  and a push-apart within each storey.
- **C. Terraces:** the flats in the solved heights. These are the halls.
- **I. Lore anchors** fix the result: the gates, the Bridge, the Endless Stair, the Chimney void and the Deeps.
- **K. Checks:** ceiling clearances, water running downhill, and stated lengths ("long tunnel").
- **G.** Hall widths and blocks for sizes.
- **B, E and F** (ILP levels, stress layout, planarity) only as refinements or metrics.

## Proof of concept (2026-10-28, 3 s, numpy only)

- 1,366 rooms and 1,531 constraints. The heights span -7 to +14.8 storeys.
- All 263 up/down exits point the right way.
- The Seventh Deep (Great Hall of Fire, Royal Chambers) is the deepest terrace at -6. The Dimrill end, the Golden
  Road and Mazarbul are the highest at +5.5 to +6.
- The Endless Stair is a 22-storey column. The East-gate lands 46 cells east of the West-gate, at +0.8 storeys.
- Plan: 2,722 of 2,781 exits point within 45° of their side, and there are 0 same-storey overlaps.
- Compared afterwards with Pandora:
  - the heights correlate at 0.87;
  - the plan has a median of 3.1 cells (rms 5.9), with no rotation or mirroring needed;
  - the gate roads, the Bronze and Iron Halls and Azaghal's Way are within 1-1.5 cells;
  - the Sixth Deep halls, the Miners' Mine and the Durghash halls are 13-14 cells off, where Pandora stacks rooms the
    text walks along.

## Decisions (the user, 2026-10-28)

1. East-gate over West-gate (the derived +0.8 storeys, or a lore value): "don't know". Keep the derived value and
   show it to the user with the first picture.
2. A deeper Seventh Deep: "if needed, i guess storeys are not linearly placed". Storeys need not be evenly spaced, so
   let the text's facts set the depth.
3. Stretching the Endless Stair up to the peak's land height, about 25 more storeys: "if realism helps or is
   possible, why not. It's strongly in the way - dont". Stretch it where it fits. If it strongly gets in the way of
   play or of the layout, don't, and let the portal jump.
4. How wide a vast hall's room may be drawn: "as wide as you need, if it helps to represent moria". There is no fixed
   cap.
5. The plan: "derive the floor plan as well. Pandora is not perfect either." Derive both the heights and the plan for
   every region; Pandora is a comparison only.

## Acceptance

- The stages of PLAN.md produce the derived layer reproducibly from the dumps. No MMapper or Pandora coordinates are
  read before stage 7; a test enforces this.
- Every up/down exit points the right way. Same-storey overlaps: 0. Exits within 45° of their side: at least the
  proof of concept's 97.9%.
- The lore anchors are placed as stated, and the text checks (ceilings, water downhill, lengths) are listed with
  residuals.
- Stage 5 (the person's stage): residuals over 2 sigma, crossings, unmeasured stairs and the Deeps' numbering are
  shown to the user before the layer is accepted.
- Hand moves in layout_hand.json still win over the derived layer.

## Validation

- Rule tests on synthetic graphs (a ramp, a stair column, a hall block, a conflicting pair) for the height and plan
  solves.
- tools/quick_gate.sh with those tests and local_spaces_smoke.
- Captures of Moria before and after, off screen and only with the user's OK.

- 2026-10-28: the instances study's Moria items are in FEAT.146: I6 (Moria's voids and Durin's Chimney as one
  generalised shaft) and I3's slopes the hand layer flattened (Hwain's Way, the Copper Road, Khoin's Traverse, Azaghal's
  Way west, 37404 → 37405; a ramp in hand elevation, not storeys). Facts: `indemma-knowledge/proposals/instances-2026-10-28/INSTANCES.md` §1 (Moria).

## Round 2 (2026-10-28, 23:05)

Script: indemma-knowledge/proposals/moria-layout-2026-10-28/tools/moria_layout.py. Lore anchors (defaults, change them
in anchors.json / ANCHORS.md):
- West-gate 34357 at (0, 0), storey 0;
- East-gate free, coming out at +0.51 storeys and 52 cells east;
- Endless Stair top 38942 at +20.9 storeys (the peak), standing alone above +6;
- Bridge, First Hall and Mazarbul labelled only.

Metrics:
- up/down exits: 263/263 the right way and change storey;
- exits within 45°: 98.2%, or 90.8% after snapping to cells (Pandora's own: 96.8%);
- 0 same-storey overlaps;
- against Pandora afterwards: median 2.32 cells, scale 1.02, height correlation 0.85.

Checks still failing:
- 38 of 89 halls fail their ceiling;
- 100 rooms stand inside a void or rift;
- 14 of 55 above/fall facts are not met;
- three fact pairs contradict each other: 34347/37873, 37449/38209, 37396/37397.

Details: out/REPORT.md.

Playable preview: branch proto/moria-derived @ 57fc424a7 (worktree indemma-moria-derived), walked with
`cd ~/mume/indemma-moria-derived && ./run.sh`, no bake needed. "derived" was added to LINE_ORIGINS, and Pandora's
132 Moria size lines were dropped.
- local_spaces, instance_cache and instance_surround smokes pass.
- chimney_shaft_smoke fails: it expects Pandora's layout (the stair one storey per flight from -5, Azaghal's Way alone
  at +5, two Chimney exits that meet).
- Not right yet: diagonal steps after snapping (9%), no relief inside instances (FEAT.137 P7), halls spaced apart but
  not drawn wider.

## The user's look at the preview, 2026-10-28 23:40

"why is this room 34065 separated from both east and west ones?"

The plan is in a row: 34063 and 34064, the First Hall, at storey 1 (+2.34); 34065 Broad Stair at storey 0 (-2.26);
34274 A Great Hall and 34275 Durin's Bridge at storey -1 (-5.26). The texts state the drop:
- 34064: "a broad stair leading down to the west";
- 34065: "These grand stairs lead upward to the east ... At the foot of the stairs is a great door".

The solver spread about 7.6 units over the three rooms, and per-room storey rounding gave the stair room a storey of
its own. So it floats between the two halls.

Round 3 rule: a room whose text makes it a stair, ramp or slope between two neighbours gets no storey of its own. It
is drawn as a sloped way (a stair or ramp piece) from the upper neighbour's floor to the lower one's. Its elevation
runs along the way, and "at the foot" or "at the top" refers to its ends. This is a rule on the solve and the layer,
tested on a synthetic three-room stair, not a fix for 34065.

## The user's look, 2: simple places broken (2026-10-28 23:55)

"the layout is pretty crazy in simpliest places. Like, exits west east are disconnected. For example this exit south
north is misplaced. Even though the layout is quite straightforward. Look evet at mmapper minimap. Why did that happen?"
The capture is storage/captures/user-2026-10-28/moria-derived-34309-ebony-hallway.webp.

Example, 34309 An Ebony Hallway. MMapper has a perfect straight cross: 34308 north, 34285 south, 34459 west, all one
step away. The derived continuous places:
- 34308 at (40.26, 2.01), 34309 at (40.58, 1.17), 34285 at (40.81, -0.61), 34459 at (38.62, -0.01);
- then snapped room by room to the cells 40,2 / 41,1 / 40,-1 / 39,0.

So the north and south exits turn diagonal, and the west exit lands two cells away and diagonal.

Why:
1. Exit directions are only soft least-squares terms. Hall blocks, length words and the push-apart pull against them,
   so a straight corridor drifts by fractions of a cell.
2. Each room is rounded to a cell on its own, so a drift of 0.3 to 0.6 cells breaks exits that were straight before
   rounding.
3. The Central Gathering Hall is drawn 3 cells wide, and its block pushes its neighbours aside without the corridor
   moving with it.

Round 3 rule, in place of the snap and the continuous plan for plain parts:
- The plan is an integer (grid) embedding first: every compass exit is one exact unit step wherever the graph allows
  it (orthogonal graph drawing, or an ILP or constraint pass over cells).
- Lengths, hall sizes and the text bend that grid only where the text forces it. A long tunnel gets more steps, and a
  vast hall takes cells by growing its block while its doors stay on its sides.
- Measure: exits drawn as exact unit steps, against MMapper's own count, on plain areas.
- Combined with the stair rule above, this replaces the room-by-room snap.

## The user's precedence for the layout (2026-10-29 00:05)

"Exit directions are most critical. Sizes of the halls may affect some layouts for sure, but directions, visibility of
the tunnels (you can see this is a tunnel with a hall further down etc) is important."

The precedence for every later round, highest first:
1. **Exit directions: hard.** Every compass exit is drawn as its direction. It may become longer, but never sideways
   or diagonal. Breaking one is a defect, not a trade-off.
2. **Sight lines along tunnels and corridors.** Where the text sees along a way ("a tunnel with a hall further down",
   "the passage continues east as far as you can see"), the rooms of that way stand in one straight line, and what is
   seen is in line at its end.
3. **Heights from the text**, with the stair rule above.
4. **Hall sizes, last.** A hall grows only where its doors stay on their sides and the corridors into it stay
   straight. Otherwise it stays smaller.

Round 2 had this backwards: directions were soft terms weighed against hall blocks and push-apart. The grid-first
rule above is how rule 1 is met. Metric: exits drawn as their direction, 100% on plain areas, reported per region.

## Lore anchors (2026-10-29)

The lore study indemma-knowledge/proposals/lore-2026-10-28/LORE.md gives Moria anchors L1-L11 in ANCHORS.md's shape.
Three need the user's yes before they go into anchors.json:
- L2: the Ruined Plaza 3 storeys over the West-gate (lore's "two hundred steps, broad and shallow");
- L4: the Bridge and the Second Hall one level under the First Hall;
- L6: Mazarbul north, beside the Avenue of Balin (MUME draws it 31-39 cells south of the rooms it links).

Lore also gives the Twenty-first Hall "on the Seventh Level, six above the level of the Gates": one Dwarf level is
about 2.3 storeys.

The user's further words, the same night: "I guess the idea is to understand the layout as a whole more. Like this is
a main hole there are ways north south then they go west then they go north south and connect. So, this square
thingie needs to stand, the rest is accomodated. Or there are things like durins chimney, or huge hall - then the
layout may be adjusted, but not like this, when some rooms suddenly fall out".

So: find the structures first (closed loops, corridors, crosses, halls with their doors, stair runs, shafts) and keep
them rigid. Everything else is fitted around them. Only the big features (the Chimney, the huge halls, the Bridge,
the Endless Stair) bend whole connecting corridors. Metric: rooms that "fall out" (an exit not drawn in its direction
where MMapper's plan is straight), near 0 outside those features.

## Round 3, grid first (2026-10-29 00:30)

tools/moria_layout_r3.py, with out/REPORT_R3.md giving the per-region table and the 15 relaxed edges.
- Every compass exit is a hard constraint on integer cells: an incremental difference-constraint solve, adding the
  structures first (loops, then sight runs, corridors, crosses, the rest, the special features last).
- 5 synthetic rule tests.

Round 2 against round 3:

| | Round 2 | Round 3 |
|---|---|---|
| Plain exits drawn in their direction | 83.8% | 99.9% |
| Rooms that fall out | 365 | 4 (all at the Pool of Lava deathtraps) |
| Rooms with every exit drawn its way | 67.9% | 94.8% |
| Rigid loops closed exactly | 61/105 | 84/105 |
| Stair rooms spanning | 0/38 | 38/38 |
| Sight runs straight | 91/161 | 156/161 |

- 34309's cross stands. 34065 spans from +6.94 at the top to -0.66 at the foot.
- 14 of the 15 relaxed edges are in contradictory places: the Great Hall of Fire's lava pools, the Devastation ("your
  sense of north and south is completely confused"), the Large Cavern and Battle Pit, a one-way, and the Bridge's fall.
  The fifteenth is a special feature's edge. None is in a plain corridor.

Still wrong:
- A stair shows as a raised floor at its midpoint, because the layer has one elevation per room. It needs FEAT.137 P7.
- 14 steps are stretched to 6 cells or more (37830 to 37831, 15 cells).
- 96 of 263 up/down exits are not over their foot.
- The plan is about 1.3 times Pandora's size.
- The Great Hall of Fire is still broken: 9 of 30 loops closed.

The preview is proto/moria-derived @ fb1e24dd3 (the same command). The branch is based on 5cce1959b, so it lacks the
on_deck() fix 641acacd2. Merge main before walking it if the Rect2 errors bother.

## Handoff / resume

Updated: 2026-10-28 CET
State: study and proof of concept done; no code in Indemma.
Next action: the user walks round 3's preview (FEAT.153 decides the route); stage 5 with the user (residuals, the three contradictions, anchors); round 3 (ceiling and void fixes, snapping by hall and corridor); then chimney_shaft_smoke as a rule test on the derived layout. Earlier plan: stage 2 (the lore anchors with the user), then stage 3, round 2 (edge lengths from "long/short", hall
blocks, "along" stairs).
Blockers: none. Depends on FEAT.137's frame relief (P7) for drawing the heights inside the instance.

## User idea, 2026-12-17: the Endless Stair

The user: "Another idea! Sorry. The endless stairs in moria!" and "We have an idea and implementation in the game, but it's not flawless."
The map has 18 rooms named Durin's Chimney in Moria (for example 37452, 37453): a shaft from the deepest dungeons to Zirakzigil around a slender central tower, "A great winding stairway once encircled the tower, and a multitude of catwalks and bridges would allow one access to any of the various levels of Khazad-dum. Most of this was destroyed". The house kit (FEAT.633) has dwarven stairs, landings, balustrades and arches that could dress the stair, its broken stubs and the surviving bridges. First step: a reading of the 18 chimney rooms (level, exits up and down, which are bridges). A concept picture: keep/image-batches/house-ideas-2026-12-17/endless-stair-chimney.png.

## Refresh 2026-12-22

The user on 2026-12-08 about the route of Moria (FEAT.153): "We will come back to this. derived layout had issues, for sure, but possibly some nice ideas too". So this waits with FEAT.153, which is parked; the "Next action" above is not to be started.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked. Study done, preview from October (round 3: 994 of 1,404 compass ways join side by side, against 1,326 today; it keeps directions better but pulls corridors apart and tilts floors). The plan recommends keeping today's layout and mending it; use the derived layout only as a checker and for suggestions in the weak regions (Sixth Deep, Miners' Mine, Durghash halls). It folds into FEAT.451 (stage 3b) if the user agrees to question 1 there. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Dependency taken from this record's own text, for drawing the heights inside the instance (2026-12-25)

Depends on: FEAT.137

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
