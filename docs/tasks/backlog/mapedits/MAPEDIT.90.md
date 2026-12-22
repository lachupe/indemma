---
id: "MAPEDIT.90"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.90"
owner: "unassigned"
closed: "2026-10-29"
---

# MAPEDIT.90 — Switch-on walk (FEAT.92, superseded): Bear's Cave 98629 into the ridge, the Hobbit Holes at 2545, the Old Cemetery's tomb model, the Musty Old Room's one building

## Request

Request: the user's walk with FEAT.92's switch on (MUME3D_DISPLAY_RULE=rooms, main e04fe9f81, ThinkPad), 2026-10-23,
three screenshots. Rooms from the MMapper map:

A. A Bear's Cave in the Ridge 98629 (CAVERN, one room), entered from Blunt Plains 9020 by its east DOOR: "98629 should be
   an instance with an entrance 'into the wall'". So: an instance (a hand `display`, over the rule's miniature), its
   way in a cave mouth in the ridge's cliff face west of 9020, not a rock lump on the field.
B. Well-tended Field 2545 (the Shire, Scary's party field), first screenshot: "totally broken, needs fixing". North,
   A Hobbit Hole 2546 (hidden DOOR), is drawn as a walled stone box with an arch; east, A Hobbit Hole 2625 (hidden
   DOOR), as a hobbit-hole model in front of a stone wall on a flat plate. The user: "Why is there a wall? The room to
   the east may be an instance, if we have to use the house. The house looks ugly and smothered out till unusable. The
   wall in front of the house and then the house is broken. Then there is this miniatures problem with the flat place
   and terrain around. Room N W are ok" (rooms 2544 west and the Scary side). To do: no stone walls here; 2625 an
   instance whose way in is a round door set into the hillside (the hobbit-hole look the Shire uses, not a squashed
   model); no flat plate over the land; check 2546's look the same way (a hobbit hole, never a stone box).
C. The Old Cemetery 12904 (Eregion), second screenshot: its way down to In an Old Tomb 12924 (hidden DOOR, "dk: dolmen")
   uses a special entrance model (the dolmen) that floats: "The model needs to be dipped into the ground, so that at
   least its lower plane touches the ground." 12899 itself is fine. Fix the seating for every such entrance model
   (its lowest face at or under the land), not only here.
D. A Wide Clearing 5940 and A Concealed Enclosure 6161 (the Old East Road), third screenshot: "I dont like 5940. Its one
   place, not two separate houses that look completely different. There are two entrances, but its the same place in
   two adjoint rooms. We probably need special model here". 5940 south (hidden DOOR) to A Musty Old Room 6164, 6161
   south (hidden DOOR, "pinedoor") to A Dusty Hallway 6165: one derelict building with two doors on its north side, one
   from each room ("a number of dilapidated structures that appear to be uninhabited"). A special model goes on the
   Meshy list (things database brief, the user's yes on the price first); until then one existing building piece
   spanning both cells with two doors.


Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: branch mapedit90/rule-looks (feat83-step9.md "MAPEDIT.90" in the shared notes).
Words read first (the user's rule for every way in): 9020 west a hidden door `longroots` into "A Bear's Cave in the
Ridge" (a dry cave); 2545 "low hedges which surround some private gardens ... bright round doors set in the hillside";
12904 a hidden `dolmen` down into a tomb, the cemetery "engulfed in high weeds and brambles"; 5940 an `archway` and 6161 a
`pinedoor` into one derelict building ("a number of dilapidated structures"; 6164 "less ruined than the exterior");
595 "a valley secluded by vertical cliffsides in all directions but to the north", "seven crude arches", its west way the
hidden `stonedoor`.
Edit / owned layer entries:
- A: tools/place_by_hand/mapedit90.json, space:a-bear-s-cave-in-the-ridge `display` instance, icon/kind cave, front
  Portal at 9020's west (it stands as a cave mouth against 9020's west side, which is the ridge's rock).
- B: mapedit90.json, space:a-hobbit-hole (2546) an instance, model Hobbit_Mossy_Hole on its own cell (179, -69);
  layout_hand.json's hand note of space:a-hobbit-hole-2 (2625) an instance on its cell (180, -70), its Hobbit_Dome_Hole
  kept; data/overlays/readings.json mume:6305497 (2545) boundaries and side kinds north and east low hedges. Code:
  PortalIcon, a hobbit-hole model is earthen (sits into the land, SINK), not raised onto the hill behind on a rock foot.
- C: code, ModelFooting.seat(): a Portal model with no foot under it is let down to the lowest land under its footprint.
  tools/entrance_seating.gd: models with their lowest face over the land and no foot, main 30 (switch off) / 36 (on),
  branch 0 / 0 (the dolmen at 12904, space:tunnel-under-the-cemetery, among them).
- D: mapedit90.json, space:a-musty-old-room `display` miniature (one building over both cells, a door in its north wall
  from each of 5940 and 6161, drawn as its own rooms); data/things/building/derelict-two-door-house.json the brief for a
  model of its own (status briefed; the price to the user first, nothing generated).
- E: data/overlays/readings.json mume:10874740 (595) boundaries rock and side kinds cliff west, south and east;
  feat92_hand_round.json space:end-of-a-corridor-halls its stone door (cave mouth with the shut stone leaf) as a rock face
  two cells long at (31, -61.5) (594 holds the cell north); data/props/rules.json kind `arch_ring` (the archway kind's
  arch, seven on a ring 4.6 units across the middle) and rule `arch-ring-desc` on 595's words.
Undo: drop the lines tagged mapedit90 and re-apply feat92_hand_round.json as on main; the two readings entries' added
fields; the arch_ring kind and rule; the two code changes (git revert of their commits).
Dependencies / unresolved choices: D's model waits for the user's yes on its price.

## Result and handoff

Geometry acceptance (handed over as it stands, the user 2026-10-23: the toolkit first, no further rounds):
- A done: the Bear's Cave an instance, its cave mouth against 9020's west side (the ridge's rock).
- B done: no stone walls; low hedges north and east of 2545; 2546 and 2625 instances, hobbit-hole models set into the land
  (earthen), no plate. Open: none seen.
- C done: Placement closes small air under a portal's model (Spot.close_air: LEVEL/INTO_FACE with air of FOOT_LEAST or
  less, and SINK); tools/entrance_seating.gd 30 / 36 floating models on main (switch off / on) -> 0. It does not change
  rules_build_smoke's A Gory Cave 0.6 (more air than that; a foot is due there and not seen: separate, red on main).
- D done for now: one building (the miniature of its rooms) with a door from each of 5940 and 6161. OPEN: its own model
  (data/things/building/derelict-two-door-house.json, briefed; the price to the user first).
- E partly: the stone door in a rock face west of 595 (one cell), the seven arches in a ring, the valley's rock south and
  east, 595's sides hand rock/cliff (readings.json; readings_sides.json rebuilt). OPEN: a cliff along the whole west side
  (the land's, a bake matter); north of the door, where 594 is, grass shows.
Startup warnings (the user's run): "hand entries ask for spaces found.json does not hold: house:2528" and "20 hand
positions no longer match ...; 10 hand sizes ..." are the same with the switch off and on: they come from old-id lines
in the user's own data/world_overlay.json (house:fp:ac712b428697 and 23 room lines with frames from before FEAT.83's
rekey), not from the rule; that file is the user's and is not touched here.
Focused checks / batch quick gate: see the hand-over note.
Found refresh: needed after landing (hand layer changes: found bake-input, the found.json writer's).
Visual acceptance: off-screen captures, ~/mume/storage/tmp/mapedit90/caps{,2,3}/{before,after} on the desktop (switch
on; before main, after the branch); not yet the user's.
Branch / SHA / dirty paths: mapedit90/rule-looks.
Status / next action / blockers: open for D (model) and E (west cliff); the rest needs-verification (the user's look).

### E. The Mystical Ring 595 (the user, 2026-10-23, screenshot after the stone door landed)

"The room description here states - cliffsides in all directions, but north. Where is the cliffside west? The entrance
then would be just a dwarven door leading into the mountains, into the wall. I guess when we install instances, it is
very well worth reading descriptions." 595's words: "a valley secluded by vertical cliffsides in all directions but to
the north. In the middle of this valley someone has created an eerie circular stone formation. Seven crude arches of
grey rock ... covered with runes illuminated by a strange, internal light." Drawn: open grass to the west and a rock
pile with the stone door standing on it. To do: vertical cliffs on the west, south and east sides of 595 (open north);
the way west a dwarven stone door cut into the west cliff face (the stone leaf of d03c582d1 in a carved frame), no rock
pile; the seven rune-carved arches in a ring in the middle (props from the words, provenance kept).
Rule for every instance's way in (the user): read the room words on both sides before choosing its look and place.

**2026-10-24 audit:** A-C done (2fca23693..d93095863; entrance_seating 30/36 floating -> 0); D the derelict house is a notable-place model; E the west cliff at 595 goes to FEAT.91 packages 9/10.

### A, round 2. Treacherous Cliff 8988 and the Bear's Cave (the user, 2026-10-25, screenshot on main at 8988)

The user's words: "mapedit 90. The up and instance here fail". The info panel at 8988 read "No mapped exit down."

Rooms (MMapper, north is y+1): 8988 Treacherous Cliff along a Steep Ridge (484,-62,0) HILLS, down 9020 (CLIMB), "Navigating
your way down the cliff will only lead to injury ... The narrow ridge seems to continue along in the north direction";
9020 Blunt Plains (485,-62,0) FIELD, up 8988 (CLIMB), west the hidden door `longroots` into 98629 A Bear's Cave in the
Ridge (483,-62,1) CAVERN.

Seen (before, main ccc3d0350): the cave's model, a heap of boulders, stood on 8988's own cell with a dark pool beside
it, burying the ridge's floor. Cause: round 1's hand footprint (mapedit90.json `portals` "at" [484, -62], one cell) put
the instance's front Portal on the cell west of 9020, which is 8988's; the placer took it as stated. The rule alone
would not have: with that cell taken it stands the space inside its front room against the side.

Rule (code, LayoutPlacement.face_taken(), in place()): where the room across the front room's side is the one the
front room climbs up to (its `up` leads there, or that room's `down` leads back), the side is a face rising to it and the
way in is a mouth inside the front room against that side, at its floor (ModelFooting INTO_FACE) -- never a footprint
on the higher room's cell, whoever states it. Census of the real map (every portal's footprint over a room of its
parent frame): only the Bear's Cave moves; Rivendell's (7492 north over 7136, a level neighbour) and A Small House 2
(an inside spot) are not faces and stay. Test: local_spaces_synthetic_smoke check_face_taken().
Hand: mapedit90.json's footprint for the cave dropped (layout_hand.json line without `portals`); nothing else stated.

| Cell | Room | Before | After |
|---|---|---|---|
| (484,-62) | 8988 Treacherous Cliff | the cave's boulder heap and a pool on its floor | the ridge's top, nothing on it; a rope ladder down its east face |
| (485,-62) | 9020 Blunt Plains | the plain; the cave's way west to the heap on 8988 | the cave mouth inside 9020 at its west side, at the foot of the face, 9020's floor |
| (483,-62,1) | 98629 A Bear's Cave | instance | instance, unchanged |

The climb (8988 down / 9020 up): the map has both CLIMB exits and the layout plans their way (GroundWays: a ladder,
rope look, from 8988's floor 14.5 to 9020's 6.5 on the shipped land, drawn by 9020); headless, in free travel, on main
and on the branch, 8988 down steps to 9020, 9020 up to 8988 and 9020 west into the cave. "No mapped exit down" did not
reproduce from the shipped layers; if it shows again, the mode (session attached, Discovery, profile) is wanted.
Heights: none stated; the shipped land already has 8988 8 over 9020.
Open: the rope's foot comes down beside the cave mouth's roof (both on the side's middle).
Captures: ~/mume/storage/tmp/mapedit90-r2/{before,after} (off screen, shipped layers).
Undo: git revert of the round's commit (the rule and its test; the hand footprint back in mapedit90.json and
layout_hand.json).

### A, round 3. The way in set INTO the wall (the user, 2026-10-25, on the review page)

The user's words: "Mapedit 90 is now exactly as it used to be. Why can't the entrance be IN the wall beneath the room? Make it
sort of wall dressing, if needed. But this seems to be a limitation. There is not need to place anything below the upper
room. Just place entrance, different entrance if needed as a cave on the wall. See the screenshot. And as I said, it does
not have to be this complete full blown cave entrance with the cave behind it, as we have it now. The cave is hidden in the
terrain behind, we did it already. Just the entrance, preferable with a fitting door leaf". Then: "This kind of cave entrance
from above fits everywhere, where we have a rock wall behind. West Moria gate is very similar". The reference photo: a sheer
rock face with a dark arched opening cut into it, rough broken rock framing the mouth, slabs layered over the lintel, the
ground flat up to the threshold, nothing standing free in front.

Rule (code): ModelFooting.inset() in seat(), for every Portal model of icon cave or door (no hand model file, no stair head,
no barrow): where the land behind the model rises as a wall -- from 0.3 over the floor it is entered from (anywhere across
the opening) to 4.5 (all across it) within 6 units, looked for from 3 units before the model's middle to 14 behind it
(wall_foot(), pure) -- the model is rebuilt as PortalIcon.build_inset() and moved back to stand at the wall's foot, at the
room's floor (INTO_FACE): an opening 2.6 x 3.3 recessed into the face (a shallow dark recess, nothing modelled behind it), a
rough rock either side, two broken slabs layered over the lintel, a worn threshold stone, and the way's leaf in the opening
(inset_leaf_of(), by the door's name through MapPresentation.door_family()): growth -> a curtain of long roots (9020's
"longroots": a root curtain rather than a timber leaf, since the name says what the door is, roots, and the cave is a bears'
den in the ridge's rock), rock or wall or a hand's stone door -> a shut stone leaf, any other door -> a rough timber leaf,
no door -> the dark. The leaf is drawn shut; a portal model does not follow the door's open state (the room's own door
leaves do).
The climb: GroundWays.aside_of_mouth(): a way up or down between two rooms steps 5 units along their shared side (north or
east) where either room has a way in's model on that side; 8988's rope now comes down beside the mouth, not on it.
West Gate of Moria (14967 east, InlayDoor, built on FEAT.112's picture): the smooth slab is three blocks round an opening
4.4 x 5.9; the Doors are two stone leaves recessed 0.15 in it, hung as the room's door leaves (DoorLeaf, DoorLeafB: they open
and shut with the door's state, into the rock), the faint picture split at the seam between them (split_strokes()), a dark
recess behind; set_glow() lights the lines on both leaves as before. Seen: the slab still stands as a block before the land's
slope there (main's land; MAPEDIT.77's sheer face, HS.39, is on the trial, not on main).
Census (tools/entrance_seating.gd, shipped layers; ~/mume/storage/tmp/mapedit90-r3/insets.json): set into a rock wall: 58 of
333 main-way models and 7 of 43 side doors (65): leaves stone 28, dark 17, timber 12, roots 8. Among them the Bear's Cave
(9020 west, roots), A Shadowy Lair (9668 west, stone), A Hillside Cave (10280 west, roots), Michel Delving (2166 east, stone).
Tests: inlay_door_smoke (the split, wall_foot() on a cliff, a slope, a low bank); entrances_smoke (no inset front buried) and
the portal smokes pass.
Captures (off screen, shipped layers): ~/mume/storage/tmp/mapedit90-r3/{before,after}: 9020-eyes-west, 9020-orbit-close,
8988-orbit-wide, 14967-eyes-east, 14967-orbit, 9668-eyes-west, 9668-orbit, 10280-eyes-west, 2166-eyes-east.
Open: the frame's rock reads a little built (two flanks and a lintel); the West Gate's slab before main's sloping land waits for
the HS.39 land; Michel Delving's inset is in a grassy Shire bank (its words to check).
Undo: git revert of the round's commit.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; a superseded walk
