---
id: "FIX.1194"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "cdb4d3b3479e 2026-12-17"
verification: {"visual": "the roof's lowest edge sits on the walls' top with no plank band in 3917, 11532, 114395, 3898, 113256, 8010, 106590, 118157"}
topic_plan: "self"
fast_check: "tests/lid_seat_smoke.gd"
deep_check: "town_sides_smoke alone: 0 lids off their walls"
stage: "shots"
stage_note: "landed, baked in bake1218b; pictures of 3917, 11532, 114395, 3898, 113256, 8010, 106590, 118157 (lid on its walls)"
---

# FIX.1194 — A lid sits on its walls at every scale and role (full size, squeezed, kit-built): no gap, no float, no plank, never missing while the house is entered
## Goal and scope

Request: The user, 2026-12-16: "The double walls and bree houses upper parts seem to be the biggest issue." Reports (verbatim): "The lids do
not quite float, but the solution seems to be a strange square plank" (FIX.1087, broken 2026-12-16), "the roof should be there, still."
(MAPEDIT.1411), "there is a gap between roofs and the walls" (MAPEDIT.1445), "Houses? Roofs?" (MAPEDIT.1443), "This is getting
ridiculous" (MAPEDIT.1454, Blue Trout Inn 118157: the upper part a heap of stacked plank boxes over the house).
Outcome: A house's lid touches its walls' tops and covers its rooms at every scale and role (full size, squeezed, kit-built), with no gap, no
float and no plank; it stays when the house is entered (the cutaway hides only what is over the figure). The FIX.1087 cause stays in view:
MapRoof.fit() lifts the roof over the up way's stair (map_roof.gd), so a house with a way up gets a floating lid.
Depends on: FIX.1087 (broken 12-16), FEAT.633 (Bree house kit: its stage 0 may own this), FEAT.407.
Constraints: ADR 0212 (one fact, one writer); tests guard the rule over any map.

Fact and owner: to look up (tools/facts.py who) when work starts; a new row if none.

## Acceptance

- The roof's lowest edge touches the walls' top, by rule over the release world and in pictures of the user's rooms (3917, 11532, 114395, 3898, 113256, 8010, 106590, 118157).
- A squeezed house's way up draws no plank above the lid: the way fits under the lid or passes through a hole in it; the roof is never lifted for the stair.
- The roof stays when the house is entered and when it is the entrance.

## Validation

The census named in the acceptance as a rule test; pictures of the covered rooms after the bake.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from a ticket analysis (<storage>/ticket-analysis-1216/clusters.md, its class table names every covered ticket with the user's words). Duplicate check: task_index.py find on about 20 phrasings, hits only the covered tickets.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: branch fix/1194-lid-on-walls-1216
Implemented: one owner of a lid's seat (new fact roof.seat, owner MapRoof.fit()): the eaves stand on the tallest top of the
built rooms' walls (RoomSides.side_top() of every side), with no CLEARANCE, no 4.15 floor and no lift for the up way
(Ground/Ascent read deleted, lift() deleted, seat_on() in its place); the board under the eaves runs only from the lowest
wall's top to the eaves and is hidden where every wall reaches them. Before: kit tops wall 4.15, gate 4.40, so a lid stood
at 4.30-4.55 over 4.15 walls and at 4.75 over a house with a way up, a board band filling the gap (the "square plank").
Forbids: Ground/Ascent in the lid files, `func lift(` in map_roof.gd.
Validation: tests/lid_seat_smoke.gd (fast, synthetic houses: full size and squeezed with a way up, low walls, mixed sides,
no walls; red on main's map_roof.gd); town_sides_smoke alone: PASS, 277 town lids, 0 off their walls with tests/roof_fit.gd
FLOAT tightened 0.8 -> 0.1 and the bake's wall top read with its relief. Findings: <storage>/ticket-analysis-1216/lid-1194.md.
Next action: land with the next baking package (runtime only; no bake input changed), then pictures of 3917, 11532, 114395,
3898, 113256, 8010, 106590, 118157.
Blockers / unverified: (1) a squeezed house's full-storey way up now passes through its roof slope near the eave (the lid is
not lifted); whether that reads right needs a picture, else a design call (the way under the ridge: a ways change). (2) The
lid still comes off whole while the body is inside (MapRoof.take_off()); keeping it with a cutaway is FEAT.293's design,
waiting on the user's choice. (3) A lid whose rooms are not built yet keeps eave_height() (4.55) until they are.

## Reconciled 2026-12-18 (Stabilize)

To the screenshot list (stage shots). Landed cdb4d3b347 and 301b904895 (one lid seat, roof.seat), 768a3977c5
(fix/1194-variance-lid-seat-1218), all inside the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53). No independent review on file. Look at: 3917, 11532, 114395, 3898, 113256,
8010, 106590, 118157: the roof's lowest edge on the walls' top, no plank band; a squeezed house's way up under or through the lid.
Not decided here: the lid taken off whole while inside (FEAT.293, the user's choice).
Capture rooms: 3917, 11532, 114395, 3898, 113256, 8010, 106590, 118157
