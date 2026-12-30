---
id: "FIX.1194"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "cdb4d3b3479e 2026-12-17"
topic_plan: "self"
fast_check: "tests/lid_seat_smoke.gd"
deep_check: "town_sides_smoke alone: 0 lids off their walls"
verification: {"visual": "the roof's lowest edge sits on the walls' top with no plank band in 3917, 11532, 114395, 3898, 113256, 8010, 118157"}
requests: ["MAPEDIT.1411", "MAPEDIT.1445", "MAPEDIT.1443", "MAPEDIT.1454"]
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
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

- The roof's lowest edge touches the walls' top, by rule over the release world and in pictures of the user's rooms (3917, 11532, 114395, 3898, 113256, 8010, 118157).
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

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 'never missing while the house is entered' fails everywhere: the entered house has no lid at all in 3917-close/play-north, 11532-close, 114395-close, 3898-close, 113256-close/play-north (only bare wall tops); 3898-overview and 3917-overview also show a roofless four-room block south of the row that is not entered; 118157-close (Blue Trout Inn) shows the west part as a pale plank-box frame with no lid beside the roofless entered room, the same 'stacked plank boxes' complaint. Lids that are present in these rooms' pictures (Fornost/Tharbad/elven roofs) do look seated on their walls. Side evidence from FEAT.632's Bree pictures (117089-close, 117078-close): the long Bree house there still has a tall black band between its eaves and its wall tops, the 'gap between roofs and the walls'.

Look at: 118157 from outside at eye height, south side, with the figure outside the inn

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3917-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3917-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3917-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3917-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/11532-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/11532-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/11532-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/11532-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/114395-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/114395-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/114395-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/114395-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3898-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3898-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3898-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/3898-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/113256-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/113256-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/113256-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/113256-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/8010-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/8010-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/8010-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/8010-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/106590-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/106590-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/106590-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/106590-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/118157-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/118157-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/118157-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1194/118157-close.png

## Map-edit package 2026-12-21

Both tickets are in the capture list; the user's words for them:
- 8010 (MAPEDIT.1445, 2026-12-12): "And current roofs also do not fit, there is a gap between roofs and the walls"
- 118157 (MAPEDIT.1454, 2026-12-16): "This is getting ridiculous". Pictures of both are in `<keep>/finds/request-pictures/`.
106590 does not belong here. It has no lid because its reading says open sky (MAPEDIT.1411, FIX.1366). It is taken out of the acceptance here.

Capture lines: `lid:8010:orbit:90:0.5:30`, `blue-trout:118157:orbit:0:0.5:12`

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-16. Handed over at cdb4d3b347; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND, with one medium-low note. Original: status board, message c3a67ff97a7c, from mume-bf. A later commit 301b904895 (the fascia's height) was handed over afterwards and is not in that review.

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3. Lids sit on their walls since cdb4d3b347. Open: kit_batches.py:17 never scales wall depth, so 321 kit sides in small rooms have walls 2 to 6 times too thick (Blue Trout Inn 118157), taken on fix/kit-wall-depth-1222. 8010 waits for the elven roofs of the second package.

## Request link 2026-12-22

the reports its request quotes as the ones to fix (requests MAPEDIT.1411, MAPEDIT.1445, MAPEDIT.1443, MAPEDIT.1454)

## Red on main 2026-12-23

town_sides_smoke red on main c63e3ed04 (source A: full suite, rented machine, session c330392c, board 398f74604f84); not yet looked at, cause unknown. This ticket's deep check was 'town_sides_smoke alone: 0 lids off their walls' (PASS on 2026-12-17), so whether it is this check or another needs a first look.

## House kit check 2026-12-30

Fixes cdb4d3b347 and 758dd9909d are on main. town_sides_smoke, which measures lids off their walls, was green on main on 30 December (recorded in FIX.2357).

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
