---
id: "FIX.816"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a73e244b86fa 2026-12-04"
stage: "fixing"
branch: "fix/hewn-816-s3"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.816 — Hewn rooms drawn as the owner says: straight lines, rough flat floor, rough ceiling; one wall per side
## Goal and scope

The user (2026-12-02, masonry, FIX.803): "If the rooms are read and peoven to be caves - dress them as caves, though in BM likely
hewn, very straight lines, rough but flat floor and rough ceiling. Manual overrides may correct that". The user (2026-12-03, on the
picture of room 35): "hewn-35 seems to have double walls".

MasonryRule.of() (FIX.803, ADR 0218) answers {masonry, hewn, cut_kit} for every room, but the drawers do not draw that answer
(pictures: `<storage>/houses-sides-1202/slot-w5/hewn-*.png`):
- 17658, 18093, 18094 and 18095 (Blue Mountains, in the cave shell): rough rock, but the shell's rounded natural walls; hewn
  changes nothing in the shell's form.
- 35 In a Mine Shaft (TUNNEL, not in the shell, frame `space:the-dwarven-halls-of-the-blue-mountains`, hewn true, natural,
  side kit `dwarven_cut`, whose wall piece `hewn/wall` is a block 4 x 4.15 x 2.1): straight but smooth plain tan, and
  two walls on each side, a tan inner wall and a grey outer rim. The room's own view holds no wall mesh
  (tools/room_nodes_probe.gd --room=35), so both come from window-level layers. Which two draw it is the first step.

Fact and owner: room.masonry (tools/found_gd/rooms/masonry_rule.gd:of). The cave shell (bake/cave_shell/, CaveRoomField) and the
side pieces read it; neither may decide hewn again.

## Acceptance

- A room the owner answers hewn is drawn with straight wall lines, a rough but flat floor and a rough ceiling, in the shell and
  out of it; a natural room keeps the cave's form.
- One wall per side: no room is walled by two layers (a check over the drawn rooms, not one room id).
- First-person wall views of 35 and 18093 (the coordinator's next picture slot) read as hewn.

## Validation

The shell's own smokes and the map tier on the drawn walls; NEEDS BAKE (cave shell and side pieces).

## Decisions and evidence

Price (2026-12-03): one session (Opus), no worker, about 3-4 hours. Step 1 (find the two wall layers at 35, about 45 min);
step 2 (the shell's form reads hewn: straight runs along the cell lines, flat floor with rough texture, about 2 h); step 3
(the check, 30 min). A package bake.
## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

### Slice 1: one wall under the rock (2026-12-03, fix/hewn-816, UI Fixes)

Step 1: 35's two walls are one drawer's, not two (not FIX.793's class). data/world/side_pieces.bin: every side of 35 is an edge
with nobody across (`35:<dir>|`), laid by bake/side_kits.py as 4 slots x 2 faces of `wallkits/hewn/wall`, back to back on the line,
the second the outer face of a wall with nobody across. Each face is the model at FACE_DEPTH (0.5 of its depth): the hewn
module is 2.1 deep, so a 2.1 m wall of two bevelled blocks, which the overhead camera shows as a tan inner wall and a grey rim.
Approved by the coordinator 2026-12-03: under the rock (side_frames' `underground`) a wall with nobody across lays one block,
the room's own; its outer face is marked `rock_behind` and lays no module and no spur. Test: tests/test_side_kits.py RockBehind
(fails without the change). Changes every underground room's walls at a side with nobody across: NEEDS BAKE and a look.

### Step 2 plan (2026-12-03; the coordinator's answers, Fable's review storage/fable-1203-bugfix-review/REVIEW.md F5, F10)

Answers: Q1 one owner: MasonryRule also returns the drawer (shell or builder). Q2 room.hollow's deciders join room.masonry as
known copies, removed by this step or FEAT.453 7b (earth, trunk, web: tone.ground_of_text(), trees_of_frame() stay 7b's).
Q3 the user: "Straight, off the grid": straight cut faces that may angle and step with the room's own shape, not on the cell lines.
"No straight lines in nature" holds for natural rooms only.

1. Record (done on fix/hewn-816-s2): bake/masonry.py reads found.json `facts.masonry` {key: {drawer, masonry, hewn, cut_kit}} for the
   rooms the shell draws; shell_form(): natural, rough (the orcs' cut kit), finished (cut rock). tests/test_masonry_record.py.
2. Owner (GDScript): MasonryRule.drawer(answer, terrain, name, description, sky, kit) with the shell's rules moved in, each with its
   words: wet rooms under the rock or named caves (12546, 9447, FIX.626); only TUNNEL/CAVERN/INDOORS; a kitless INDOORS room is a
   cave only by its name (the Prancing Pony is not rock); "Name wins: rock" (the user 2026-11-26, 116341 A Secret Cave); the cave's own
   lake (FIX.655, 110036 Landing); a people's road through the rock is cut rock (Durin's Way); dug words make it hewn. Not moved: the
   cave-place share (CAVE_PLACE_SHARE, the user's "strange limits") is deleted. Resolve writes `drawer`; the found tool (bake/steps/
   found_tool.gd, beside skies()) writes facts.masonry for the shell's rooms.
3. Shell (Python): rooms.owned_rooms() asks masonry.for_path(map).form(id) for the owner; deleted: owner_of()'s word rules,
   cave_words_owner(), cave_place(), carved_finish(), OWNED_KITS, DUG_WORDS/BUILDER_WORDS/HAND_CUT_WORDS/CAVE_NAME/CAVE_WATER/ROAD_WORDS;
   tone.stone_of_frame()'s share becomes the room's own (hewn per room). Kept as the shell's geometry, registered as known: a built
   room holding a cave room's spot, hold_with_the_hall() (orc pockets in a hall), a fall's bottom room. bake/frame_land.py reads the same.
   The finished form's faces straight but following the room's shape (Q3), floor flat and rough, ceiling rough (field.FINISHES).
4. Registry: room.masonry gets record "data/overlays/found.json facts.masonry", the Python readers, a forbid over bake/cave_shell for
   the deleted names, and a drawn check on cave_shell.bin's form per room against the record. Census (a Sonnet worker) of rooms whose
   drawer or form changes; FIX.811's cave_shell copy closes with it.

### Slice step 2 (2026-12-03, fix/hewn-816-s2)

One owner of who draws a room. MasonryRule.drawer(answer, terrain, name, words, under_rock, kit, family) answers the cave shell (natural, rough,
finished) or the builder, with the shell's former rules moved in, each with its reason (the wet rooms, the rock terrains from
data/vocab/terrain_kinds.json, a kitless INDOORS room by its name only, "Name wins: rock", the cave's lake, the named road, dug words, the orc
kit and cut rock). The found tool records it (tools/found_gd/steps/found_tool.gd masonries() -> found.json `facts.masonry`, the shell's rooms only; the
walls' kit and family as most of the room's sides wear them, KitFace.room_kit(); a room of water or rock with no materials takes no kit from its
sides). The shell reads it (bake/cave_shell/rooms.py frame_rooms() -> bake/masonry.py forms()); deleted from the shell: owner_of(),
carved_finish(), cave_words_owner(), cave_place(), the share of a place's rooms (the user, 2026-12-02: "no such strange limits"), OWNED_KITS and
the word lists; kept as its geometry: the pilot's hand finishes, a built room holding a cave room's spot, hold_with_the_hall(), the falls.
No found.json `facts.masonry` stops the bake (masonry.NoRecord) instead of drawing no room.

At the source (coordinator: option 2; Fable, call B, <storage>/fable-1203-night/PLAN.md "Night decisions"): MasonryRule.cut_in_rock(): in a
tunnel or a cavern of no complex and no region that states a masonry, readings' worked walls of hewn rock (Dol Guldur 115702, the Troll Caves
118869) or a people's tunnel whose words say dug (data/vocab/room_words.json masonry_rule.DUG_WORDS; Old Mine 120070) are cut rock. A place
that states its walls keeps them (a rule, not a Moria exception); Moria keeps the dwarven kit until the user answers.

Census (tools/masonry_census.gd + .py, like for like through frame_rooms() against main's rule on the last bake's edges): 368 of 8996 frame
rooms change; same: built 5029, natural 2473, rough 979, finished 147. Groups and reasons:
- natural->rough 65 (Dol Guldur, the Troll Caves, Goblin-town): their readings say hewn rock; accepted (Fable B2).
- rough->natural 49 (Goblin-town 16): the old rule took a per-face family; the room's own is natural.
- built->finished 44 (the Troll Caves 15, Old Mine 9, Moria 6 outside the moria region): cut rock where no place states walls.
- built->rough 44, built->natural 22: rooms whose kit came from one face (mannish beside the rock) now read by most of their sides.
- natural->built 39 (Dol Guldur 10, Old Mine 6, the Troll Caves 5): rooms with materials of their own whose sides give a people's kit
  (16165 A Dark, Underground Pool: floor sand); 122013 Barricaded Tunnel (mannish, "nailed together").
- rough->built 39, finished->built 38 (Moria 36): INDOORS rooms that only one rock-backed face made the shell's; accepted (Fable B4).
- rough->finished 14, natural->finished 13, finished->natural 1.
Open question for the user (not changed): Moria's plain Passages and Tunnels, and its halls whose readings say hewn rock.

Pictures before staging (Fable B4): Moria 38948 A Crystal Chamber, 37921 A Long Corridor, 37413 An Arched Hall; INDOORS 104245 A Crude
Dwelling, 11697 A Dark and Smelly Pool, 11668 A Storage Cave.

NEEDS: a found refresh (it writes `facts.masonry`) and then the bake. Drawn check: tests/test_masonry_drawn.py (cave_shell.bin's `forms`
against the record) is red until that bake.

### Slice step 3 (2026-12-03, fix/hewn-816-s3): Moria as hewn rock, halls keep the kit (ADR 0229)

The user, of "(a) halls keep the dwarven kit, passages and mines become cut rock": "yes, agree". MasonryRule.in_rock(terrain, place_states,
name): where a place states its walls (a complex, a region's masonry: Moria, Goblin-town, Isengard) only a way through the rock is asked
cut_in_rock(); a hall keeps the place's kit; a place that states nothing keeps step 2's rule. In a complex, a way its readings call cut is
the people's cut rock over the complex's kit (of(), step 4). Hall or way: MasonryRule.way_through() (a passage by name and no chamber, a
corridor's name, MapBuildings.CORRIDOR_NOUNS, or a mine, DUG_WORDS). The shell's chamber-or-passage words (is_chamber(), WORD_CHAMBER,
WORD_PASSAGE) moved into the owner (MasonryRule.chamber(), data/vocab/room_words.json masonry_rule.CHAMBER_NAME/PASSAGE_NAME); the found
tool records found.json `facts.chamber` and the shell reads it (bake/masonry.py chambers()); a forbid in room.masonry keeps them out.
Census (tunnels and caverns, the branch's resolve): Moria 639, halls 410, ways 229; ways cut now 30 (were the kit). Other places that
state walls, ways hewn now (a complex's some already before, by its verdict): the Troll Warrens 70, Goblin-town 42, the Blue Mountains 4. Moria's roads and avenues stay halls (built ways).
NEEDS: the found refresh (facts.masonry and facts.chamber), then the bake; tests/test_masonry_drawn.py red until then.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 16165 A Dark, Underground Pool, a cave under the rock, is drawn as a built room with straight plastered walls and pillars. It is neither a cave nor hewn rock, and its west and east walls stand as offset pieces of a double wall (16165-close). 116341 and 110036 are natural caves, as their names say (116341-close, 110036-close). No picture shows a hewn room, such as 35 In a Mine Shaft or 17658 in the Blue Mountains, with straight lines, a rough flat floor and one wall per side.

Look at: room 35 In a Mine Shaft and room 17658 (Blue Mountains), each at eye height from inside toward every side, plus one overhead close view, lit enough to see the walls

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.816/116341-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/116341-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/116341-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/116341-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/110036-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/110036-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/110036-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/110036-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/16165-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/16165-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/16165-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.816/16165-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a73e244b86 2026-12-03 FIX.816: the found layer accepts the facts masonry and chamber (found_); not re-verified by picture.
