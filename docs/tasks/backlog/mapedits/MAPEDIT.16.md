---
id: "MAPEDIT.16"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.16"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "633-695"
closed: "2026-11-02"
---

# MAPEDIT.16 The map-editing block of the walk of 2026-10-07

## Current triage

Six-part walk has landed, including Bruinen shift; remaining entrance consistency, model looks and bake patch acceptance must remain scoped.

Evidence: ["TODO.md:633 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 633–695

- **MAPEDIT.16 The map-editing block of the walk of 2026-10-07** *the user, 2026-10-07 night, with screenshots*:
  six requests collected in `archive: tasks/mapedit-block-2026-10-07/TASK.md (git tag docs-archive-2026-10-21)` (the user's words, the facts looked up,
  and at its end what was done per item) and done as one block. **Landed 2026-10-08 (7b9834f4, on main as a3d74a58;
  CHANGELOG), by hand entries in data/overlays/spaces.json and two rules; nothing baked, and nobody has seen any of
  it drawn** (tests/mapedit_block_smoke.gd, map tier, 63 checks):
  - *Item 1, the ruined temple and fortress east of the Last Bridge:* done. One instance (cave:mume:9260672, 37 rooms
    in its `add`), the nested bell-tower turned down, 5704 and the lost room 120210 in it, the castle model on half
    a room in 5705's north-east quarter, a cave's mouth in 5706's north-west corner (a room's `place` may name
    `exit:west`), the way up at the south end of the shared side. After the off-screen pictures of 2026-10-08
    (branch `looks`, captures-2026-10-08/looks/2-last-bridge-*; TASK.md's last section): the house behind the castle
    (103154's iron-door model on the cell 5704 left) is a small hut inside 103154, the mouth in 5706's corner looks
    at the room's middle, a body come out of the stair stands before it, and the building in the cell the stair left
    south of 5620 fades when it is in the way. Corrected by the user the same day ("The castle icon should have
    replaced the eantrance ... The hut should be for the room s e n ... use the castle icons for the forts"): the
    place is entered by the iron door east of 103154 and its castle stands on the cell east of it; the Entrance Hall
    (5704) is a small hut inside 5705; the gate at Before the Gate (5567) is a castle (`EntranceModels.fort_door()`,
    the one such gate on the map). found.json is stale by the anchor's move until the coordinator refreshes it.
    Left: the user's look; the castle at 5567 is a spot's size (5.5) and seen from its side by the map camera; the cell behind the castle keeps the bake's
    levelled, straight-edged patch until the next bake; the question "Outside 2 entrances should be the same type" (U).
  - *Item 2, a bigger dark tower: MADE 2026-10-08 (branch meshy-two; 21 Meshy credits), to land and for the user's
    look.* The dark keep, `entrance_dark_keep` (assets/props/meshy-entrances/Entrance_Dark_Keep.glb; catalogue
    data/props/meshy_kits/entrances-generated.json; docs/meshy-generation-list.md entry 14): a black fortress, a
    square curtain wall with corner bastions, a gate with steps, a keep in the middle. `EntranceModels.dark_keep()`
    gives it to a dark tower on a footprint of 3 x 3 cells (the user, 2026-10-08: the two large ones; the small
    ones keep the slim built tower): on 48 x 48 it stands 43.9 across and 40 tall with its steps on the southern
    edge at the anchor. On adra.xml only the Barracks takes it: `tower:mume:11479617` is not a portal on a 3 x 3
    footprint under the shipped layers (to look up if the user wants it there: a hand `model` does it).
    entrance_models_smoke and portal_icons_smoke hold it; one off-screen picture from 7727 was looked at by the
    session only. Left: the user's look; Meshy gave the back wall a second gate. The lookup as it was: The space is the Barracks, `tower:mume:10207823` (7 rooms, a
    hand entry, `icon: dark_tower`), entered north from 7642; its footprint is 48 x 48 units (3 x 3 cells), door
    south; the built tower is at most 7 across and stands in the middle, its door about 20 units from the southern
    edge. Three other places are drawn as a dark tower, all by the rules: `tower:mume:10708311` (1 x 1),
    `tower:mume:11479617` (3 x 3), `tower:mume:8928178` (no fit).
  - *Item 3, the climb 7649 - 7645:* done as far as a hand reaches: 7649 sunk 9.2, a `climb` of 2.0 on 7648 and
    7647, 7645 held on its level, the long way 7645 - 7646 straight (`path_course`, a new room field). The rest is
    the bake's: FIX.90 (a storey a way, the baked shelf round 7649, the relief scale 0.70), with the orders to write
    into data/world/terrain_facts_hand.json named in TASK.md.
  - *Item 4, a rock cap whose only way in is a door:* done by rule (`LocalSpaceRoot.cap_door()`: the door is the
    rock's opening; 18 of the map's 102 caps). Left: FIX.89 (about eight of the 18 are huts, a cottage, a mill, a
    tree by name); the cap's rock in the colour the anchor's text names (a lead, not asked).
  - *Item 4b, the Warm Cave (7725):* done: `cave:mume:8899826` an instance, a small cave mouth (3.1 across, 2.4
    tall) on 3.2 x 3.2 units inside 7630 at its northern edge; no rock cap. Left: the land of the cell north of 7630
    stays levelled until the next bake; `Way_Cave_Mouth_Narrow.glb` of the way kit for this mouth (not wired).
  - *Item 5, the rooms north of Rock Face 7972:* confirmed, nothing built: `house:mume:1264144` is `display: portal`
    with all seven rooms (the skies of 2026-10-07, B.6); its levelled 4 x 2 patch stays until the next bake.
  - *Item 6, the Bruinen trail block one west: OPEN, nothing moved; THE PLAN IS SETTLED (the user, 2026-10-08) and
    waits for his word, after the readings.* 112 rooms and five places one cell west; 7516 and 7515 half a cell each;
    7625, 7626, 7627 two thirds of a cell each in the two free cells east of 7624 ("squash the 3 rooms a bit"); the
    made trail from 7627 north and east to 7628, which stays; the stream is not moved. The lines to write (`position`
    with `size.cells`) are in archive: tasks/grey-mountains/BRUINEN-SHIFT.md (git tag docs-archive-2026-10-21), "SETTLED". **The plan is the user's of 2026-10-08**, in
    archive: tasks/grey-mountains/BRUINEN-SHIFT.md (git tag docs-archive-2026-10-21) with the set (98 rooms), the cut's nine exits, the after-plan and one
    question: the pocket with 7624 one west, 7625 - 7627 in a row east of 7624, a made trail north to 7628. **His
    bounds (third message, quoted there)**: 7624 and everything joined to it west and north up to the Hillmen's
    village, cut at 7682 to the south and at 7516 on the river (7516 and 7515 squeezed), 7522 the last room to move.
    Measured: 112 rooms of the world (x 392..407, y -62..-42: the pocket and the Windswept Heights, the Broken Forest
    and Rock Face 7972) and five places, the village whole; six exits across the cuts (7522 - 7519 mended, three of
    the east cut two cells long after). The map disagrees in one thing: 7627 still comes to (408,-58), the stream's
    room 7695, and the way to 7628 leaves 7627. It answers questions 1, 2 and 4 below. As it was: Today the layout there is MMapper's grid (160
    rooms, none off its cell). The moves would be room `position` lines written by tools/place_by_hand.py, and
    without a bake the land keeps the heights, channels and tracks of the old cells: this item is the reason for the
    next bake, or waits for it. Five questions for the user first (U; TASK.md has them in full).
  Tickets from the block: FIX.88, FIX.89, FIX.90.
  - **Item 6 done** (grey-mountains-bake, landed 2026-10-09): the Bruinen pocket one cell west, 7515/7516 and 7625-7627 squeezed as settled.

## Handoff

### 2026-10-15 the user's answers (session mume-cf)

Item 1: "I think the fort west all north east from the last bridge was shown as some house, while in reality it is a fort": the fort's outside entrances drawn as a fort, not a house (checked in the eye-mapedits batch). Item 2: the dark keep's second back gate is kept, no regeneration.

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.16.
The user's answer of 2026-10-15 (via the coordinator) to item 1's question: "I think the fort west all north east from the last bridge was shown as some house, while in reality it is a fort."
Pictures: MAPEDIT.16-103154-play, -103154-eyes, -103154-wide, -5567-play, -5567-eyes, -5567-wide, -5640-play, -5640-eyes, -5640-wide, -5705-play, -5706-play, -5706-eyes, -7642-play, -7642-eyes, -7727-wide, -7647-wide, -7649-eyes, -7630-play, -7630-eyes, -7972-play, -7624-wide.
Reading: the entrances are consistent. The ways into cave:mume:9260672 from outside (census of adra.xml exits into its rooms): 103154 east (the iron door) a ruined castle; 5567 east (the gate) a two-towered castle; 5706 west a cave mouth (the user's "rock entrance"); 5640 down (hidden) a small mossy ruin with a hatch; 5705 north the hut for The Entrance Hall (5704), the user's own correction, kept. No way in is a house any more, so no edit was needed. The dark keep (its second back gate kept, the user) and the Warm Cave's mouth (7630) look right. Looks wrong, the land (bake): straight-edged levelled patches round the castle's cell (-103154-play) and under the keep (-7642-play); a long straight cliff along a cell line south-west of the keep (-7727-wide); Rock Face (7972) a raised plate with a hard edge; straight edges between land patches round the Bruinen pocket (-7624-wide).
Status then: kept open (item 3's and the patches' bake remain). No edit; undo: none.

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

Land part only (another worker owns the models' visual check). The "until the next bake" patches did not go: the
pictures MAPEDIT.16-103154-orbit, -5567-orbit, -7630-orbit, -7972-orbit are the same before and after (0-1 % of
pixels). They are not a stale bake: the bake lays every space's footprint level by rule (world_bake.py laid(), "the
ground of a space's footprint stands level"), and these footprints are in found.json today, so any bake lays them the
same. If the user wants them gone it is a footprint/layout matter (or the dark rectangle by 103154 is a ground class,
not height), not a rebake.

### 2026-10-15 dark-keep (item 2: the keep half its size, the land north of 7642 sunk; branch dark-keep)

The user, 2026-10-15: "Can you sink the terrain to the north of 7642 a bit? and then reduce the size of the tower, like twice again?"

Change. (1) `entrance_dark_keep`'s `tallest` 30 to 15 (data/props/imported_pieces.json and the kit's catalogue data/props/meshy_kits/entrances-generated.json): on the Barracks' 48 x 48 footprint (tower:mume:10207823, 3 x 3 cells 421..423 x -52..-50, unchanged, so the layout and its claims do not move) it stands 16.48 x 15.0 x 16.48 (was 33.0 x 30 x 33.0), its steps on the footprint's front at the anchor, its door facing 7642. (2) The land: the bake laid the whole footprint level at 79.0, 9.7 over the road (7642's floor 69.31), a raised square with straight sides. The Barracks' hand entry (data/overlays/spaces.json) now says `stands: "anchor"` (its level the road's floor, LayoutPlacement), and the client lays its footprint's land again (LayoutLand.portal_hollows(), relaxed(), in settled_heights(), a new hand-triggered case beside the miniatures' footprints): the keep's square on the front (1.1 cells) at the road's floor, easing over 0.7 cells along a wandering line (miniature_share()) into a membrane (Laplace, relaxed) held at the bake's land just outside the footprint on all four sides, so the level square and its straight sides are gone. Only for a portal a hand stood on its anchor's floor whose baked footprint lies over that floor: the Worn Trail's tower (land under its floor, on its foot of rock) is not touched; the classes and Discovery leave it (it is not a miniature's footprint). Measured (land drawn): under the keep 69.3; the footprint's middle 71.4 (79.0 before); its back row 70.4 to 79.9 meeting 7897 (66.7), 7898 (71.3) and the open land; the rooms round it as baked. Nothing baked; tools/world_bake.py still lays the footprint level at the next bake (the bake's own change, if wanted: lay a `stands: anchor` portal's footprint at its anchor's floor, or leave this client stamp to undo the bake's square, which it does whatever the bake lays).

Undo: `tallest` back to 30.0 in the two catalogues; drop `stands` and `note` from tower:mume:10207823 in data/overlays/spaces.json (the land code then does nothing on adra.xml); tests/mapedit_block_smoke.gd barracks() and the size check in tests/entrance_models_smoke.gd go with it.

Pictures (off-screen, xvfb, Forward+, the user's overlay as committed, noon), /home/aza/mume/captures-2026-10-15/dark-keep/before/ and after/: 7642-play (orbit from 7642 north, play framing), 7642-eyes, 7642-back (pulled back), 7642-west, 7727-wide. Looked at: before, the keep 30 tall on a square plateau 10 over the road with straight edges; after, the keep at road level, the door and steps on the ground (body 1.8, gate about 3.2), the plateau gone and the land behind and east of it smooth into the hills. Still to see: the west side of the dip runs straight along the column of the Mossy Path rooms (7640, 7643, 7644 at 77.6 to 80.6), a slope of about 8 over a cell, since those rooms are a straight column and the land is half a cell a texel there; the footprint's own ground keeps its lighter tint with straight sides towards the rooms (seen from 7727).

Checks: entrance_models_smoke (250), portal_icons_smoke (154), mapedit_block_smoke (112, barracks() new), miniature_ground_smoke (23), then tools/quick_gate.sh. found.json is stale by the spaces.json change (its `layers` hash): the designated writer refreshes it.

Status then: item 2 needs-verification (the user's look); the record stays open for item 3's bake.

### 2026-10-16 the fort's upper rooms (branch lastbridge-fort)

The user, 2026-10-15: "5587 should have an actual exit north leading north and up to the room 5630, which should be located accordingly"; "rework the layout of the upper part"; "In 5567 the castle should be bigger!".
Edit: `tools/place_by_hand/lastbridge_fort.json` (applied to data/overlays/spaces.json): the fort's rooms stood by hand in `cave:mume:9260672` (Ruined Tower 5588, Tower Stairwell 5587 moved south, The Tower's Second Floor 5630 a storey up over it, the battlements two storeys up with parapets and paved floors, the gatehouse three storeys high 5639/5638/5637/5636), and the Fortress's `outsides` entry (the gate at 5567 as a fort).
Code: `SideStairs` (src/rooms/side_stairs.gd) builds a flight of stairs along a side to a room a storey up across it; `RectIndex.stair_across()` makes that a walked step, not a jump (also in the report's jumps and the place-by-hand probe); `Storeys.over_town()` takes a wall walk over a building that stands over a town; `MapWindow.walked_over()` leaves the gatehouse no lid under the rooms that stand on its roof.
Geometry acceptance: met in code; no new test row of its own (the stair is read by the existing map tests' jump/adjacency checks).
Found refresh: spaces.json changed, refreshed at landing.
Visual acceptance: not inspected; the user in the game (docs/revision.md row).
Status then: needs-verification.

### 2026-10-25 item 1: The Entrance Hall (5704) a miniature inside Among the Ruins (5705)

The user's words: "mapedit 16. 5704 could be a miniature squezed into northern room with the cleft exit, i suppose."

Which room: no exit near 5704 is named "cleft" (adra.xml's door names `cleft`/`rockcleft` are at Durin's Chimney 37958,
Under a Cliff Face 115362 and a pair in the far east; the label is MapPresentation.door_label(), "◇ name" for a named
secret door). 5704's one way is south to Among the Ruins (5705), and 5705's way down to Forest under the Ridge (5706) is
the drawn climb down the ridge's face (GroundWays: a ladder of handholds, 4.9 down): "the room with the cleft exit" read
as 5705, the northern of the ruins' open rooms (5694 south of it), as the user's own earlier correction had it ("the
Entrance Hall (5704) is a small hut inside 5705", 2026-10-08). To confirm with the user.

| Cell | Room | Before | After |
|---|---|---|---|
| (325,-74) | 5704's MMapper cell | the fortress's castle (front Portal of 103154 east); 5704 a room of the fortress instance | the castle, unchanged; 5704 no longer drawn in the instance |
| (325,-75) | 5705 Among the Ruins | a hut model (the instance's way in, "5705 north") against its north side | 5704 a miniature of its own (space:the-entrance-hall-of-the-temple): a small walled hall 8 x 6 units in the cell's north part, its door south into 5705, walked into; the room's middle clear |
| (326,-75) | 5706 Forest under the Ridge | the climb up to 5705; the hut at its mossydoor west | unchanged |
| (325,-73) | 5703 Withered Forest | | unchanged |

Hand: tools/place_by_hand/mapedit16_entrance_hall.json (the space, display miniature, front 5705 north, footprint at
(325, -74.6875) size 0.5 x 0.375 cells); layout_hand.json's space:the-last-bridge-fortress: mume:9229105 taken out of its
`add` (its evidence says so). The fortress keeps every other way in (103154 east, 5567 east, 5640 down, 5706 west).
Seen in the captures: 5705's floor now drawn as its paving round the hall (its words: "the remainders of the regular
pattern of the stone pavement"); the hall reads from 5705 as a small building with an open doorway.
Captures: ~/mume/storage/tmp/mapedit16/{before,after} (off screen, shipped layers).
found.json: needs the coordinator's refresh (a hand space added, the fortress's rooms changed). No bake for heights.
Undo: drop the space's line (the spec) and put mume:9229105 back first in the fortress's `add`.

### 2026-10-25 the user on the entrance-hall round

"mapedit 16 is probably ok. There are a few issues, but we can fix it later". Status stays needs-verification for those issues.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
