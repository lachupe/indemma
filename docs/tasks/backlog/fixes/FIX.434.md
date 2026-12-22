---
id: "FIX.434"
kind: "fix"
status: "done"
priority: "P1"
area: "rooms/exits"
renamed_from: []
owner: "unassigned"
closed: "2026-11-28"
---

# FIX.434 — 11601 Warehouse's north DOOR exit to 11594 (iron gates) is drawn as plain wall: a listed exit walled shut
## Goal and scope

11601 Warehouse (Tharbad, INDOORS): its north exit to 11594 is flagged DOOR, and the words say "in the north there is a set of iron gates". In the game there is no door and no opening, only wall.
Same block (the user, item 9): 11532 The Thirsty Ranger's Inn (CITY) has a north DOOR to 116474 The Staircase, directly north. The game shows no exit on 11532's north side; it draws an empty room to the north whose north side carries the exit: the door lands one room off, or the staircase is not where its room is. Item 12, same town: Tharbad's west and east gates, the entrances into these instances, are missing entirely, nothing on the map.
Likely one cause in Tharbad's buildings (city/instance layout or door placement).
Find which drawer owns those sides (city, kit, unbaked FEAT.217) and fix it at the source: a DOOR exit always gets an opening.

## Acceptance

- A rule check over the map: no listed exit (with or without DOOR) is walled shut by any drawer.
- A DOOR exit's opening sits on the side between its two rooms (rule check).
- 11601 north shows the iron gates; 11532 north opens onto The Staircase; Tharbad's west and east gates stand as the ways into their instances.

## Validation

the rule check; a picture of 11601.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

Diagnosis 2026-11-09 (worker on fix/434-tharbad-doors; map adra-2026-09-20, main's edges.json.gz and side_pieces.bin). Three causes, not one;
none is in the client's room code, so nothing is fixed here.

1. **11601 Warehouse north (iron gates): the door is secret on one face only, and the bake makes both faces secret.** 11601 is the
   Warehouse instance (`space:warehouse`, portal, MAPEDIT.479), entered from the river room 11594 (Tharbad's frame) by its south door.
   In the map 11594 south is DOOR + HIDDEN (found by searching from the river); 11601 north is DOOR only (the words show the gates).
   EdgeWays._door() builds the edge's one door record from face a's entry (11594 south: `flags` HIDDEN, `secret` true, `face` "a"), and
   the edge's `discovery.secret` is "either face" (edge_ways.gd ~462). edges.json.gz `11594:south|11601:north`: kind `drawn` (a Portal's way
   in), door secret, found_leaf "D4: a slab flush with the built wall". The way is split per face (bake/side_portals.py one_face(), key
   `11601:north|`) and the inside face is laid by the frame pass as a secret's whole wall: SidePieces on 11601 north says drawer `bake`,
   wall_drawn true, entrance_of NaN, kit_way "-" (a secret's whole wall). So from inside the gates are plain stone wall.
   The class: 870 compass/vertical ways in the map have the door HIDDEN on one face and listed back from the other (850 with DOOR there).
   **P2.2 must change**: secrecy per face, not per edge -- the door record (or the split face, side_portals.one_face()) says which face
   is hidden (that face's own `door_flags`), and side_kits/side_frames lay the secret's whole wall only on a hidden face; the other face
   gets its doorway and entrance row like any door. Owner: src/shared/rooms/edge_ways.gd (_door(), discovery) and bake/side_portals.py,
   bake/side_kits.py (P2.2's).

2. **11532 The Thirsty Ranger's Inn north: the door is left to a way-in model that a hand switched off.** 11532 stands in Tharbad's frame
   at (215,-190), the west half of its cell (0.5 x 1, beside 11533). Its north DOOR leads to The Staircase 116474, a room of
   `space:the-dungeons-of-tharbad` (a portal, its own frame), whose front way is exactly 11532 north (front_fit at (215,-189), the
   empty cell north of the inn, facing it). The hand's entry for that way says `look: none` (layout_hand.json, MAPEDIT.426: "no model at
   it until the sewers are looked at"), so the space's `outside` is none and LocalSpaceRoot draws nothing there: no model, no ground.
   But the room's side yields to that model: MapPresentation.local_boundary() sees SpaceNesting.outer_portal(11532, north) and answers
   opening true, door false ("the side is open to the model's own way in"); the edge is kind `drawn` too (EdgeWay: a Portal's way in).
   A window probe standing in 11532: no piece on its north half, nothing at all in cell (215,-189) (the void the user saw as an empty
   room; the city's walls of 11537 and 11528 stand either side of it). The door is not one room off: it is nowhere, and the staircase is
   in its own frame, as every portal's rooms are. The class: 38 compass ways in look `none`, 24 of them DOOR exits (1581 north, 2148
   south, 2166 east, 2447 south, 12353 east, 14967 east, 15279 east, 17260 east, 17900 east, 18849 south, ...).
   **Design question for the coordinator/user, then P2.2**: a way in drawn `none` should still be the room's own door or opening in its
   own side (local_boundary() and EdgeWay's `drawn` must not hand a door to a model that is not drawn; the bake then lays the face as a
   door). Or the hand's `look: none` comes off 426 and the rule's stair model stands north of the inn.

3. **Tharbad's west and east river gates: the hand's ways in are plain, so nothing is drawn.** MAPEDIT.472/473 added two `hand_ways` to
   `space:tharbad` (11846 west -> 11591 Outside the East Gate; 11262 east -> 11599 Outside the West Gate) with only evidence, no
   display/icon/at. OverlaySchema.entrance_display() reads such an entry as `plain`, and a plain hand entrance looks `none`
   (SpaceEntries.drawn_look(); place_side_doors() skips it). Without the hand entry the rule would draw nothing either: both outside
   rooms are WATER, which is not in SpaceEntries.SIDE_DOOR_GROUNDS (no side door, no waymark). Worse, 11846's west side is walled:
   the room across it in the world is 93651 (the stone building), so MapPresentation's stray_way() closes the side (boundary stone,
   opening false; drawer `city`): a listed exit walled shut. 11262 east stays open floor with nothing at it.
   **Design question**: how a city instance's river gate is drawn from the river (the user asked for "an instance entrance"): either the
   two hand entries get a display (`portal` with an icon, e.g. the town's gate or the muted waymark), or the rule draws a waymark for a
   way in from WATER too (SIDE_DOOR_GROUNDS). Either is a one-line hand/rule change once chosen; then 11846 west opens (a side door
   opens the side in local_boundary()).

Not changed by FIX.428's rebake: all three come from the rules and the hand layer, not from stale looks.

A map-wide count for the rule check this ticket asks for (MapPresentation.boundary(), not the final drawer): 434 listed compass exits
whose side comes out closed (201 within a frame, 233 across frames: 1384 north, 1708 north, 11846 west, 12353 east, ...); many are
MMapper's jumps (the room across is not the exit's target), so the check must count only exits to the room across, plus every way in.

The user's decisions, 2026-11-10 (through the coordinator):
- (1) Per-face secrecy (870 ways): P2.2, on fix/67-small-faults, next step, with a rule check (a face whose own exit is not HIDDEN
  is never a secret's whole wall); needs the edge bake.
- (2) A way into an instance whose entrance is drawn "none" (24 DOOR ways, 11532 north among them): option (a), the room draws its
  own door in its own side. P2.2 (local_boundary / EdgeWay "drawn" + the bake).
- (3) Tharbad's west and east gates: option (b), a rule draws the muted waymark for any way in from a WATER room. Client
  (SpaceEntries), follow-up session.
- LEGEND_HOMES (tools/special_places.py, the census skip list): "drop The Rests of Argonbar". Done on fix/434-tharbad-doors.

Implemented on fix/67-small-faults (P2.2 S11, 2026-11-10): causes (1) and (2); cause (3) is the follow-up session's (SpaceEntries).
- (1) Secrecy per face. EdgeWays.face_secret()/own_door(): each face's door look (the table's `doors`, DoorLook: secret, hidden, cover,
  found_leaf) and the edge's `discovery.secret_a`/`secret_b` come from that face's own exit. A way split per face (side_portals.one_face())
  takes its face's secrecy and look: 11601 north is now the warehouse's kit wall with the gate doorway and its entrance row. A side laid once
  by its pair's key with the door hidden from one face only (side_portals.shared()) is the seen face's doorway and entrance row, never a
  secret's whole wall; the row's look (side_pieces.bin `entrances[key][4]`, side_frame.header_look()) carries `secret_faces`:
  {"room:dir": {room, secret, cover, found_leaf, found_material}} for both faces; `cover` the wall the cover takes (the door's cover word,
  rocks or curtain; else the hidden face's kit, whose wall stands; else that face's course kind). The client (follow-up session) shows the
  cover toward the hidden face until found. side_refit applies the same shared() to a door re-bake.
- (2) A way in whose entrance model is off (look none): EdgeWays.unmodelled(): passage level/climb/water, never kind `drawn`;
  SpaceNesting.outer_portal() skips it, so the room's own side carries the door; EdgeTable's rule "a way into a space is drawn" exempts it.
- Scratch run (edge bake + side pass, storage/tmp/s11faults, map adra-2026-09-20): 572 compass ways hidden from one face only
  (274 doors, 168 ways in, 121 hidden openings, 9 other); 370 pair keys gained an entrance row (368 with `secret_faces`, 262 in frames),
  131 split faces gained one (11601:north among them); 30 look-none ways are no longer `drawn` (18 with a door: 1581N, 2147/2148, 2166E,
  2447S, 8346/17900, 11532N, 12353E, 14967E, 15279E, 17260E, 106094W, 106267W, 108301W, 108901N, 111639E, 113001W, 113250S, 113719W;
  12 open or arch/cleft ways). Rule checks: tests/test_side_portals.py, tests/test_edge_kinds.py, side_one_drawer_smoke (k).

## Handoff / resume

Updated: 2026-11-10 CET
Commit: part 3 (fix/434-tharbad-doors, landed); parts 1 and 2: fix/67-small-faults (P2.2 S11)
Implemented: part 3, the user's choice (b): a way in from open water (SpaceEntries.WATER_GROUNDS: WATER, RAPIDS; UNDERWATER is not open water) always gets the muted waymark (marker, inside, no cell, side left open), also where the hand's entry is plain; a hand's own icon/model wins; drawn_look() agrees (water-from is never the room's "door"). MapPresentation.stray_way() no longer walls a side that has a waymark (side_models_of), so 11846 west opens. A waymark in a water room stands no lower than the bank beside it (LocalSpaceRoot.configure_portal()). Test: portal_read_smoke (wet:test). Parts 1 and 2 stay P2.2's. | P2.2 S11 (parts 1, 2): causes (1) per-face secrecy, the ~370 shared sides hidden from one face only (doorway + row with `secret_faces`), and (2) look-none ways in
Validation: portal_read_smoke, entrances_smoke and big_places_smoke on the map (entrances_smoke's two reds, catacombs front buried and two bare fronts, are the same without this change); 8 water-from ways now draw the waymark (side doors 73 -> 81, plain 22 -> 14). | P2.2 S11 (parts 1, 2): scratch edge bake + side pass (storage/tmp/s11faults); test_edge_kinds, test_side_* (384 tests); smokes side_one_drawer (k: 2323 faces, 0
  made a secret), edge_kinds, edge_ways, door_rebake, outdoor_doors with the scratch edges and bin; off-screen captures storage/tmp/s11faults/caps:
  11601 north an arched doorway with its leaf from inside, 11532 north a door in its own wall behind the stair
Next action: rebake (the edge bake reads side_models_of already, EdgeRules) so 11846 west is drawn open | P2.2 S11 (parts 1, 2): landing needs the edge bake and the bake; the client (follow-up session) shows `secret_faces`' cover toward the hidden face; cause (3)
  is the follow-up session's (SpaceEntries: a waymark for a way in from WATER)
Blockers / unverified: no picture taken (CAPTURES ask); the bake's drawing of 11846 west unverified until a rebake | P2.2 S11 (parts 1, 2): 11594 south from the river shows the Warehouse's way-in model with its own big door (the model's, not a bake piece: whether a
  model's door hides on a HIDDEN face is the model's question); 11601's leaf is the dungeon kit's timber leaf, not iron gates (DoorLook's leaf)

### 2026-11-10: the client part of cause (1), fix/434-face-cover

Commit: fix/434-face-cover (the SHA in the hand-over).
Implemented: FaceCover (src/runtime/rooms/face_cover.gd), from RoomDoors.build_doorway(). Where the side's entrance row carries
`secret_faces` (read through SidePieces.look_of(), RoomBuild.entrance_look()), the doorway hangs the seeing face's own leaf, and while the
hidden face's room has not found the door (DiscoveryPolicy.secret_found(hidden room, dir)) a cover stands on the hidden face only: a kit's
wall module (the cover word is a kit: dwarven, orcish...; a kit whose wall is a broken stub takes its family's plain wall), the dressed-stone
or rock wall (stone; cut_rock, rock), or a screen of the course's pieces (rocks and curtain the barrier's rocks, hedge, fence). Its back is
on the side's line and its body in the hidden room, so from the seeing face nothing covers the doorway; no words over it while covered.
Found, no cover, and the leaf is the bake's `found_leaf`/`found_material` (DoorLeafDispatch.state_look()). Both rooms build the same pair,
so either copy the window shows is right. "none" stands nothing. No word of the room is read: the bake's cover word picks the piece.
A way-in model's side hidden from its room (11594 south, the Warehouse from the river): the model's door is its own, so a wall of dressed
stone stands in front of it on the room's face until found (FaceCover.model_cover(); the bake has no cover word for a model's face).
Validation: tests/face_cover_smoke.gd (map tier; FACE_COVER_ALL=1 builds every such side): 369 header faces, 366 stand a cover on the
hidden face only, spanning the gap, gone once found with the found leaf hung; 11594 south's cover before found and none after. Not covered:
21373 south (cover "none"), 20712 east, 98212 south (their side does not reach build_doorway). Captures (off-screen):
storage/captures/fix434-cover (hidden-10341-west: stone wall over the doorway; seeing-109439-east: the timber gate; model-11594-south).
Needs the user's look: (a) the model cover at 11594 S is a plain grey stone slab in front of the warehouse front, honest but blunt;
(b) a side whose room across is a hobbit-house model (114594 north: EdgeLayer.under_model() frees the side) shows the bake's open arch from
the hidden face, no cover: the side is nobody's copy there; (c) found state only in the smoke, no found capture (world_capture has no
switch for a found secret); (d) the cover stays when the door is opened from the seeing side, until found.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 11601 Warehouse's north side is right now: iron gates in an arched doorway (b2a pictures). But the same ticket's item 9 is still broken: 11532 The Thirsty Ranger's Inn has its north door, and behind it lies an empty walled box with a flat green floor and nothing in it, not The Staircase 116474 (play-north, close).

Look at: 11532 play-north/close: the empty walled room north of the inn's north door

Pictures:
- <storage>/ticket-shots/2026-11-22-b3c/FIX.434/11532-play-north.png
- <storage>/ticket-shots/2026-11-22-b3c/FIX.434/11532-side-north.png
- <storage>/ticket-shots/2026-11-22-b3c/FIX.434/11532-overview.png
- <storage>/ticket-shots/2026-11-22-b3c/FIX.434/11532-close.png

Capture rooms: 11601, 11594
