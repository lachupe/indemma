---
id: "FIX.962"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
landed: "5ed491057423 2026-12-18"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "main"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24); not started"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "main", "started": "2026-12-24T21:55:06Z"}
track: "House kit track"
---

# FIX.962 — Bree: an open stepped hollow with a dark blue floor north of Old East Road 117089, by the Prancing Pony (roofed rooms of space:bree drawn without lid or walls)
## Goal and scope

The user, 2026-12-06 (verbatim): "Erm, on a screenshot, there is a cave like north west from the pony inn in bree, wtf is that? In open, kind of?"
Picture: <storage>/guide-final/laptop/views/p1-bree.png (laptop capture, main + feat/guide-shell-442, view p1-bree: 117089 orbit, pitch 0.8, size 21). At the top middle, inside a hedge, grey stepped terraces go down to a flat dark blue floor, open to the sky, west of the Prancing Pony's half-timbered front.

Fact and owner: to look up first (tools/facts.py who): a roofed room's lid (house.model_stands / MapBuildings.key_of()) or the space's floor (space:bree, family "patch", floor_by "cells").

## Acceptance

- No roofed room of space:bree stands open to the sky: each has its lid or building, and its floor its own material (no dark blue sheet).
- The cause removed for every room of its kind, not this pair alone.

## Validation

A probe of the window at 117089: which nodes draw the hollow (their builder) and the rooms they belong to; the same capture after the fix.

Named checks: a new test: test_roofed_room_has_lid.py (to be written by the fix: every roofed room of a space has its lid or building, and its floor its own material).

## Decisions and evidence

- Rooms under the hollow (edges.json.gz, the baked world of nb1206r): 117612 Game Room [242.5, -109.5, w 0.4, h 1.0, storey 0, floor 0.0, scale 0.667, roofed, INDOORS] directly north of 117089 (242, -110), and 117692 A Hillside Burrow [241.5, -108.5, floor 4.8, roofed, INDOORS] beside it. Both are in space:bree (hand space, display portal, family patch, floor_by cells, front 117063 west).
- Neighbours: the inn's rooms 117079, 117610, 117611 (243-244, -109..-108), Hill Road 117663-117666 (west), Bree-hill 117672.
- Not yet known: which builder draws the terraces and the blue sheet. Leading guesses, to check in this order: (1) 117612, narrow (0.4) and scaled 0.667 against the inn's rooms, falls out of the Pony's building group (MapBuildings.key_of(): HEIGHT_TOLERANCE or the frame test) and so gets no lid, its floor sunk below the road with the land stepping down to it; (2) 117692 is a smial (Settlements.is_smial) whose hill is not drawn in a patch space.

## Re-check 2026-12-17 (old bugs batch 22)

Solved another way. On origin/main c2edf61d5d, found.json (written by bcc6345333) draws none of the hobbit-named INDOORS cave rooms as cave shell, except 103074. 117692 A Hillside Burrow is its own instance since 105785e430, with sides kkkk and a roof. 117697 Cosy Hobbit Hole and 117612 Game Room are kkkk and roofed in space:bree, after 8d2f99cd88 put the Pony's rooms back. The Shire's holes have kit cut_rock with culture hobbit. The kitless-indoor cave rule in tools/found_gd/rooms/masonry_rule.gd (INDOOR_CAVE) still exists, but no room reaches it today. Picture that would prove it: p1-bree, the orbit of 117089 looking north at 117692 and 117697.

Question for the user (not decided): 103074 "Inside a Dim Hobbit Hole" is still drawn by the cave shell as rough cut rock (cut_rock, hewn).
- (a, recommended) Give it the Shire holes' look (cut_rock with culture hobbit), since its name and words make it a hobbit's home.
- (b) Keep the shell's rough cut rock: a dim, poor hole.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing (filed with the evidence; the account was at 4% quota)
Validation: none
Next action: picture p1-bree (117089 orbit, north); the user answers the 103074 question
Blockers / unverified: a picture of Bree's hill; the 103074 look is the user's call

Note 2026-12-11 (fix/terrain-under-models, FIX.998): that branch keeps the world's land under the rooms a house model may hide
until their floor draws. It does not explain this hollow: the rooms here are 117612 Game Room and 117692 A Hillside Burrow in
space:bree's frame, not the world's land, and nothing about them was probed there. The window probe at 117089 above still decides
the cause (do not read FIX.893's Prancing Pony note as evidence about these two rooms).

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch fix/962-bree-hollow copied 2026-12-16; branch deleted (its code is not carried over: the host files src/shared/map/masonry_rule.gd and space_nesting.gd were removed in the rip-out; the rules now live in bake/cave_shell/masonry.py and rooms.py and bake/layout_py/space_nesting.py). ADR 0281 (the user, 2026-12-06: "Yes, town house", "Yes, that rule": a building's vacated town cell is a house, a street's is open ground) is now on main; the rule still has to be checked in the Python owners. Re-check on a picture of 117697 and Bree's hollow before any new work.

The user, 2026-12-06, on the first finding: "It used to be a town house, just placed here. The actual thing i complained about was one more NORTH of this vacant place - it was a cave lookin gthing". That room is 117692 A Hillside Burrow (MMapper 242 -108, INDOORS, no wall kit; words: "Halfway formed as a hobbit hole, with one and a half wall built from leftover planks and timber"). Also the user: "Also find out why the house west of pony inn is not built".

Cause found by the laptop (2026-12-06, in the code of that day): the cave shell drew 117692 as natural rock because the masonry owner treated an INDOORS room with no kit as the shell's where its name matched the cave words (`burrows?`, `hole` in data/vocab/room_words.json). 117697 Cosy Hobbit Hole, two cells north, is the same; 117696, 117699 and the rest of the hill's homes are built. Class counted on found.json: 16 INDOORS rooms named hole or burrow whose words say hobbit were drawn by the cave shell: 12 in the Shire (2205-2207, 2262, 2430, 2546, 2625, 2777-2780, 3305), 3 in Bree (117659, 117692, 117697), 1 other (103074). Fix then: a kitless indoor cave-named room is the shell's only where its words do not make it a hobbit's home (the smial HOME_WORDS list); then a found refresh and a bake.

The vacant cell south (x 241.5..242.5, y -109.5..-108.5 of space:bree) is the Game Room's own MMapper cell (117612, `coord 242 -109 0`), left when the hand line FIX.117 (a) moved it into the inn's frame; ADR 0187's "no trace" rule made it open ground, hence the pit between hedges (town-edge hedges on 117089 north and 117663 east, 117692's rock face, the inn model). ADR 0281 is the user's new rule for exactly this case. Not settled then: which material gives the flat 0.2..0.3 part its dark blue (frame land ground or the inn space's ShellGround); no GPU capture was run.

Test cases to port (from tests/masonry_rule_smoke.gd on the branch): `drawn("", "INDOORS", "Cosy Hobbit Hole", "open")` is built (117697); `drawn("", "INDOORS", "A Hillside Burrow", ..., "Halfway formed as a hobbit hole, with planks and timber.")` is built (117692); `drawn("", "INDOORS", "A Rabbit Burrow")` stays natural (rock). Town cases (tests/moved_room_no_trace_smoke.gd): an INDOORS building room a hand moved within a town (or in the world) leaves its MMapper cell a hole, a town house; a moved street still leaves open ground. Branch validation then: masonry_rule_smoke 57 checks, moved_room_no_trace_smoke 14, python test_world_caves_spec, test_open_land_cave_kits, test_masonry_drawn ok; no gate was run. Unmeasured: how many new town houses ADR 0281 adds across the map until a bake.

## Capture

Capture rooms: 117089
Capture views: far
Look from the south at the hollow north of Old East Road.
## The user's answer 2026-12-17

Asked in the Stabilize session: 103074 "Inside a Dim Hobbit Hole" is still drawn as rough-cut cave rock; (a) the Shire
holes' look, recommended, or (b) keep the rough rock. The user chose "Shire hole look (Recommended)". Remaining work: draw
103074 by the rule that builds the Shire's hobbit holes (the smial HOME_WORDS route), not by a per-room exception.

## Handoff 2026-12-17 (fix/962-dim-hobbit-hole-1217)

Cause: a second decider, not the masonry rule. found.json records 103074 and 103075 exactly as the Shire's holes (cut_kit cut_rock,
hewn, drawer shell, finish rough), and the name matches smial.HOME_WORDS. What differs is the people: data/world/people.json says
103074 "mannish" (by room reading), so the edge kit is cut_rock with culture mannish and no palette, where 2205/2206 are cut_rock,
culture hobbit, palette b3ae97. bake/inputs/folk.py decide() (place.people) turned every hobbit word outside the Shire into Men's
(ADR 0126) unless the hand said it, although the room reading, the site reading and the name all say a hobbit's home.

Change: decide() takes `home`; a hobbit word outside the Shire stays hobbit where the room's name or the name of the site row that
gave the word matches smial.HOME_WORDS ("hobbit hole", "smial"; never a bare "hole" or "burrow"). The test is
home_named() in bake/shared/words.py (a library the inputs may import), which presentation.is_home() now calls too, so the word list
has one Python reader (facts.json's HOME_WORDS forbid now knows that file instead of presentation.py). The people row in bake/folders.json lists
data/vocab/room_words.json. Tests: tests/test_folk_people.py (a room or site named "Inside a Dim Hobbit Hole" in Bree is hobbit, its
bedroom too; "A Rabbit Burrow" and "A Dark Hole" stay Men's), tests/masonry_rule_smoke.gd (a hewn cut_rock "Inside a Dim Hobbit
Hole" is rough-cut like the Shire's; a kitless "A Rabbit Burrow" stays natural rock).

Rooms that change people on today's map (build_people against data/world/people.json; 0 differ without the change), all mannish ->
hobbit, 19 rooms, more than 103074: 103074, 103075, 103076 (the dim hobbit hole and its site); 103032 Blancho's Smial, 108367 A
Perfectly Clean Hobbit Hole with 18074 and 19847 (its site), 114940 Josie's Smial, 119462 Sapo's Smial, 2454 In a Dusty Hobbit
Hole, 2459 A Poor Smial, 17225 Game Room (site Inside Great Smials), 17698 Hobbit Hole, 104073 A Restored Hobbit Hole, 118124 Cosy
Smial with 118125 Wine Cellar, and Bree's 117659 Tidy Hobbit Hole, 117696 Secluded Hobbit Smial, 117697 Cosy Hobbit Hole. 117692
A Hillside Burrow stays mannish. Several of these rooms have no area on the map, so the rule sees no region for them.

Needs a bake (people step, then edges and the found refresh). Unverified: pictures of 103074 inside and p1-bree (117089 orbit,
north, at 117692 and 117697); ADR 0126 says a single hobbit place outside the Shire is a hand entry; this rule widens that to
places named a hobbit hole or smial, which the user should confirm on the 19 rooms.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the landing did not change its rooms ('unchanged room'), and the place still looks odd: north of the Pony behind 117089 (117089-play-north top middle, 117089-overview top middle) a brown rocky cave-like mound and a flat orange/black patched floor sit in the open beside a green box, not a roofed home

Look at: 117089 orbit, north toward 117692/117697 behind the Prancing Pony, pitch 0.8

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-play-east.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-side-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-side-east.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.962/117089-far.png

## Refresh 2026-12-22

The landing 5ed4910574 changed only the hobbit-hole rule (ADR 0422). The verifier still saw the mound and the patched floor north of 117089. Next: find which piece draws the mound there, before any other change.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Handed over at f551cf7e8c; the message names no separate SHA for the review. It contains the landed commit 5ed4910574. Verdict: LAND once the ADR wording matched the code (done). Original: status board, message 583b8a243b5d, from Stabilization.

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: fixed in code and baked data, nothing seen in the game yet. Closes after one look on the landed build (view in the House kit capture list).

## Closing review 2026-12-25

Held. Missing: the named check test_roofed_room_has_lid.py does not exist on main, and the failed check of 2026-12-19 (brown mound and orange and black patched floor north of 117089) is unanswered. The new 117089 pictures are close and show only the three-storey front. Cheapest proof: the 117089 play-north far view as in the 12-19 check, and a 117672 orbit at the hobbit yard south of 117696; then name a check that exists on main.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: the brown mound is gone and both houses have roofs. Still open: a flat orange-brown and grey blotched floor with hard green strips on the vacated cell beside 117692. The test the record names (test_roofed_room_has_lid.py) was never written.
