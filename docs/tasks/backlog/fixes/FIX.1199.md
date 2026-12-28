---
id: "FIX.1199"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "with Discovery on 3029 north, 6859 east, 106590 east, 5617 west and 891 show the face's own wall across the doorway; found, the door"}
topic_plan: "self"
fast_check: "tests/test_face_cover.py"
deep_check: "tests/way_object_smoke.gd check_covers and check_kit_fronts"
requests: ["5f6d1301c6de5ccdc1522e4ee6f7df4a", "MAPEDIT.1385", "MAPEDIT.1391", "MAPEDIT.1410", "MAPEDIT.1429"]
dropped_requests: ["FIX.1192"]
implementers: ["36f60157-aa50-45f7-9bd0-54ab25b2770b", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "74f375af77ae 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1199 — A hidden door's cover is cut from its own face's wall (course, hedge, cave rock), never a stretched kit piece or a plain block
## Goal and scope

Request: the user, 2026-12-16: "Another important tickets were the exits: exits down and doors". Reports (verbatim): "huge slab is back. to the north" (MAPEDIT.1385, 3029), "sqaure slab instead or \"rootdoor\"" (MAPEDIT.1391, 6859), "wtf is this quare block again?" (MAPEDIT.1410, 106590), "what is this block to the west before curtain?" (MAPEDIT.1429, 5617).
Found by FIX.1192's refinement (<storage>/ticket-analysis-1216/way-1192.md): these four are hidden SIDE doors, not ways up or down. With Discovery on, an unfound hidden door's cover is a kit wall piece stretched over the doorway, chosen from the kit's record (bake/edges/way_sides.py cover_of()), not from the face's own wall (a drystone course at 3029, cave rock at 6859 and 106590), so it reads as a slab; and WayObject.cover_node() and the last else of leaf_node() fall back to a plain block, against ADR 0297.
Outcome: an unfound hidden door is closed by the wall its face actually stands in (the same course, hedge or rock, continued across the doorway), never a stretched kit piece and never a plain block; found, it opens as the door its words name.
Depends on: FIX.794 (WayObject, the one drawer of a way's leaf; its branch edits leaf_node()), FIX.1192.
Constraints: ADR 0297, ADR 0327, ADR 0212 (one fact, one writer); needs a bake (cover_of() is in the bake).

Fact and owner: way.lid / the cover's fact: look up with tools/facts.py who bake/edges/way_sides.py when work starts.

## Acceptance

- A rule test: for every hidden door, the cover's mesh and look are the face's own wall's (the stretch owner's course), and no plain-block fallback exists (a forbid in facts.json).
- With Discovery on, 3029 north, 6859 east, 106590 east and 5617 west show the wall continued across the doorway; found, the door.

## Validation

Unit test on synthetic faces (bake) and a fast smoke on WayObject; pictures of the four rooms after the bake with Discovery on.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from FIX.1192's refinement (way-1192.md). Duplicate check: task_index.py find "secret door cover", "hidden door wall cover", "cover_of": no open hit.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: fix/1199-door-cover-1217 (this branch)
Implemented: the cover's look is decided once, by the side stage from the face's stretch owner (facts row face.cover, owner
bake/side_pieces/side_pieces.py cover_of(), called by face_walls()): a course's own pieces (SPEC mesh, piece width, colour; as tall as the
course's flanks), the owner's kit wall cut to the doorway piece's opening (WayObject.cut_to_window(): the kit's own wall at its own scale, tiled and clipped to the window, so it covers no jamb or lintel of the doorway piece the side stage still lays, FIX.512/FIX.793 S3), the cave shell's rock (nothing drawn: the shell holds a hidden way closed itself),
else the leaf drawn as a secret's. The edge step's way_sides.cover_of() (from the kit wear record) is deleted; faces carry `covered` only.
way_records.set_walls() writes faces.*.cover with the wall and refuses a cover that is not the face's wall or a covered face without one.
WayObject.cover_node() draws by that record; both plain-block fallbacks (cover_node(), leaf_node()'s last else, block()) are deleted:
a look that is not there draws nothing (ADR 0297 "never a plain board", ADR 0327 "not showing anything"). SideDraw's mesh maker is the
static piece_mesh(), shared by the cover. Forbids in facts.json face.cover.
The four rooms (kept release world): 3029 north / 1930 south: course drystone_wall (5 blocks, 1.79 tall); 6859 east / 6852 west and
106590 east / 106521 west: cave shell rooms, the shell's rock; 5617 west: the mannish kit wall cut to the window. Details: <storage>/ticket-analysis-1216/cover-1199.md.
Depth (third review, T1): a kit cover lies in its own face's half of the doorway piece, z from -h to 0 in the window's frame (h the kit's
doorway piece's half depth, CaveKit "gate": 0.70, orcish_hewn 1.05), its front on the piece's face toward its own room, its back on the
side line or before the leaf another face hangs in that half (WayObject.cover_span()); a kit deeper than that span is pressed flatter in
depth only (cut_to_window()), never stretched across. Both faces secret: the covers meet back to back on the side line; neither enters a
room (at 5617 the cover now stands in 5617's half, behind 5616's curtain, z -0.70..-0.37). Fourth review: h is now one bake fact, doorway.reach (owner
bake/side_pieces/side_kits.py reach_of(), written as faces.*.cover.reach [near, far] by cover_of()): the laid doorway piece's extent on
each face's side of the line, its model box times its header depth scale (side_kits.table(), so a squeeze of a deeper piece, FIX.94,
lands in the same field); the window's half depth where no doorway piece is laid. WayObject reads only reach[0]. Course covers take the
same rule: [-h, 0] with h half the course's drawn depth at its piece width (SideDraw.course_piece(): its mesh, that depth by deep_of(), the one rule SideDraw's tiles use, and whether it is
modelled; handed down as MapRoomView.course_piece, which MapWindow installs, so the rooms layer never names SideDraw),
so two covered faces make the course's whole depth (3029/1930: drystone -0.26..0 each). The leaf stop skips a seat face that shows its
own cover (found is per row). The first cut per (wall, window, span) is
still made on the main thread (room builds hang ways on the main thread; no worker path fits in a few lines): follow-up ticket.
Validation: tests/test_face_cover.py (synthetic drystone, hedge, shell, kit, leaf faces; set_walls refusals), tests/way_object_smoke.gd
check_covers()/check_no_board()/check_kit_fronts() (depth within the own half, stop before a curtain, front coverage >= 95 %, fails
where a pack is missing; elven, dwarven, mannish, orcish, orcish_hewn, cave)/check_both_secret(); test_edges_sides,
test_way_sides_carried, test_leaf_seat updated.
Next action: the landing package's bake (edges, side stage, ways); then pictures of the four rooms with Discovery on, and found.
Blockers / unverified: needs a bake. Until then the shipped rows' old `of: "wall"` covers draw nothing (no slab, no block). Whether the
side stage should lay the plain wall until found (reversing FIX.512/FIX.793 S3) is the coordinator's separate ticket, on pictures.

## Covers

| Item | Room | What |
|---|---|---|
| request 5f6d1301c6de5ccdc1522e4ee6f7df4a | 891 Dark Alcove | the scree cover does not fill its doorway |

The user, 2026-12-17 20:28 UTC, from their install 86c4c606 (request 5f6d1301c6de5ccdc1522e4ee6f7df4a, Dark Alcove 891),
verbatim: "The door (scree) is not really covering the exit"

The picture (`<keep>/finds/request-pictures/5f6d1301c6de5ccdc1522e4ee6f7df4a.webp`), from inside the cave room facing the
doorway: a low pale rock lump fills only the bottom third of the cut opening; above it the opening is open and black. The
verifier checks 891's scree cover after this ticket's bake reached the user's install.

## Reconciled 2026-12-18 (Stabilize)

To the screenshot list (stage shots). Landed 7641d02469 .. c967041b99 (cover cut from its own face's wall), inside the
release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53). Reviews: <storage>/ticket-analysis-1216/cover-1199-review.md (LAND in a baking package), cover-1199-layer-review.md (LAND).
Look at, with `#discovery unfound` and `#discovery found`: 3029 north / 1930 south (drystone course across the doorway), 6859 east and
106590 east (cave shell rock), 5617 west (mannish wall cut to the window), 891 Dark Alcove (the scree cover fills its doorway).
Capture rooms: 3029, 6859, 106590, 5617, 891
Capture set-up: #discovery unfound
Capture set-up: #discovery found

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 3029 north with Discovery on (3029-s1-close, s1-play-north) still closes the doorway with a row of pale cream upright panels, not the drystone course continued across it; a large pale slab also stands right behind the wall to the north. 6859 east (s1 cave rock / s2 rootdoor), 106590 east (shell / s2 stickywebs) and 5617 west (brick wall behind the curtains) look right; 891 is too dark to judge its doorway.

Look at: room 3029, north side, Discovery on, eye height from inside

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s1-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s1-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s1-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s1-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s1-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s1-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s1-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s1-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s1-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s1-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s1-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s1-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s1-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s1-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s1-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s1-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s1-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s1-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s1-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s1-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s2-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s2-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s2-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s2-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s2-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s2-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s2-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/6859-s2-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s2-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s2-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s2-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/106590-s2-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s2-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s2-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s2-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/5617-s2-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s2-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s2-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s2-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1199/891-s2-close.png

## Round 2, 2026-12-19 (Laptop stabilization): the course cover is the course's own laid stones

Cause of the 2026-12-19 failure at 3029: WayObject.course_cover() drew its own copy of the course. It took one piece of the course's mesh per 0.6 of the window, stretched each to the course's full height (1.79) and gave it one flat colour: the five "pale cream upright panels". The bake's record was right (ways.json.gz `1930:south|3029:north`: both faces course:drystone_wall, flanks 1.74/1.79), but it gave only the mesh and colour, so the game could never lay the stones in courses.
Fix (branch claude/fix-928-1199-doors-2ba7d1 @ 926ecf006f): side_pieces.cover_of() writes the cover's `stones`. course_stones() lays the course across the window with the course's own laying: lay_stone_wall() and stack_walls() for a dry-stone or ruin wall, to the flanks' top (face_walls() now works the flanks out before the cover), and lay_course() for a hedge or other course. Each stone row is [mesh, variant, x, z, y, w, h, yaw, rgb]. WayObject draws them through SideDraw.course_stones(), which uses the side tiles' own piece_pose() (one rule, taken out of pose_chunk()), their material and the stones' tints, pressed into the face's own half as before. SideDraw.course_piece() and WayObject.course_top() are deleted, and facts.json face.cover forbids them. set_walls() refuses a course cover without stones. A row baked before this draws nothing (no panel). 3029 laid by the new code: 22 stones in 4 courses to 1.79.
The large pale slab behind the wall is a barn prop of 1930 that stands in the unfound door's way and moves aside once it is found. That is its own problem: FIX.1284.
Validation (test machine, worktree ~/mume/wt-door1219): tests.test_face_cover, test_way_sides_carried, test_edges_sides, test_leaf_seat (111 OK); way_object_smoke ok (check_covers: 14 of 14 stones drawn as SideDraw layers, spanning the window to the course's height in the face's own half; a cover without stones draws nothing; course halves drystone -0.34..0, hedgerow -0.29..0); variance_smoke ok (the pose refactor). Plain quick_gate on 926ecf006f: PASSED in 337 s (4 of 4, python 40 modules), needs a bake; handover_check ok.
Needs the landing package's bake (side stage, ways). Then look again at 3029 north / 1930 south with `#discovery unfound` and `#discovery found`. 6859, 106590 and 5617 are untouched (shell and kit covers).

## Map-edit package 2026-12-21

For the verifier: 106590 east (MAPEDIT.1410) is already a capture room. The user's last words, "Still exactly the same" (2026-12-17), are older than the landing of 2026-12-19. Judge a fresh picture only: sticky webs or the cave's rock, no plain brown block.

Capture lines: `m1410:106590:side:east`

## Request link 2026-12-22

the request the intake held for this ticket, and the four hidden doors its request names (requests 5f6d1301c6de5ccdc1522e4ee6f7df4a, MAPEDIT.1385, MAPEDIT.1391, MAPEDIT.1410, MAPEDIT.1429)

## Request link 2026-12-22

FIX.1192 is only the refinement that split this ticket off (requests 5f6d1301c6de5ccdc1522e4ee6f7df4a, MAPEDIT.1385, MAPEDIT.1391, MAPEDIT.1410, MAPEDIT.1429. dropped FIX.1192, which held camera in room 117087 at 3533:1.69:1216:8.4:-0.3; camera in room 5615 at 4832.44:13.88:499.13:7.6:34.3; camera in room 3029 at 2534.28:27.7:729.55:14.7:42.1; camera in room 6859 at 5347.01:16.34:99.39:354:37; camera in room 110713 at 421.75:8.39:815:232.5:8; camera in room 106590 at 8000:6.15:909:112.3:-0.5; camera in room 5617 at 4864:1.14:483:297.7:-7.1; camera in room 104838 at 7664.85:1.55:846.77:44.1:21.9; camera in room 6859 at 5342.7:20.16:99.3:6:43.3; camera in room 102652 at 2544.98:6.3:716.04:342.1:25.2)

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 926ecf006f, ece4ca4536; check: tests/test_face_cover.py why: only course covers were changed; record: "6859, 106590 and 5617 are untouched (shell and kit covers)", and the user's last word on 106590 was "Still exactly the same". Stored cameras too. not checked: whether another ticket has since changed those covers; a picture of 106590 east would settle it.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: at 106590 east the found picture (106590-s2-player.png) shows a large flat smooth tan rectangular block filling the east doorway behind the webs, a plain block/stretched piece and not the cave's own rock nor the opened stickywebs door; this repeats the earlier 106590 failure ("wtf is this quare block again?").

Look at: room 106590, east side, with Discovery on (unfound) and found

Pictures:
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/891-s1-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/3029-s1-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/6859-s1-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/106590-s1-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/5617-s1-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/3029-s1-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/6859-s1-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/106590-s1-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/5617-s1-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/891-s1-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/891-s2-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/3029-s2-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/6859-s2-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/106590-s2-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/5617-s2-player.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/3029-s2-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/6859-s2-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/106590-s2-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/5617-s2-overview.png
- <storage>/verify-queue/deepseek-1224/b06/FIX.1199/891-s2-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: the unfound covers at 3029, 6859, 106590 and 5617 continue the face's own wall; found, 3029 shows the gate, 6859 the rootdoor, 5617 the curtain. Still wrong, one thing: at 106590, found, the east door 'stickywebs' is a flat tan wood-grain board filling the doorway (106590-s2-player). It must open as what its words name, webs, never a plain board (ADR 0297).

## Note 2026-12-24

Re-fix of the found web at 106590 east, branch fix/1199-refix-1224 @ 0a382b78cd (pushed). Cause: the bake is right (cloth/web); WayObject.web_material() was one flat colour at alpha 0.3 on a doorway-sized sheet, so the found leaf read as a tan board. Change: the material carries spokes and rings with clear gaps (WayLooks.web_strands()); WayObject.dress_web() is the one that sets colour and strands, the ladybird mist stays a plain veil; spider_comfort_smoke extended. Unrun: every Godot test (spider_comfort_smoke, way_object_smoke, test_face_cover), gate, lint and screenshots; nothing has been seen drawn. A picture at 106590 east, found, must show separate threads across the doorway with the cave behind visible between them; unfound it stays rock. Seen in passing: way_object.gd is over 1200 lines and not in tests/size_allowlist.json on the base too (1616 lines).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
