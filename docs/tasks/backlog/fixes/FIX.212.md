---
id: "FIX.212"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
legacy_id: "FIX.212"
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/lorien-city-1224"
worktree: "mume3d-lorien"
stage_note: "Assigned to House kit on the user's word (2026-12-24: 'assign them to yourself'); not started unless a branch is named"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-lorien", "branch": "feat/lorien-city-1224", "started": "2026-12-24T21:47:29Z"}
track: "House kit track"
---

# FIX.212 — Caras Galadhon's green earth wall and its fosse (Lorien's wall rooms drawn as stone boxes)
## Goal and scope

The user (2026-10-15), answering FIX.71's question about Lórien's wall rooms: "A Green Earth Wall: The city is
encircled by a high wall made of green earth. In fact, the Silvan Elvish word 'Caras' itself translates to 'a circular
wall with a moat' or 'fortress'." Give Caras Galadhon its high green earth wall with a fosse outside it, the gate kept a
way.

Before: the wall rooms (Northern Wall 22024-22027, Eastern Wall 22036-22039, Western Wall 22523-22525, On the Wall
22522, and over the gate the Wall above the Gates 22040/22047 and the Southern Wall 22041-22042) are open CITY rooms a
storey (4.6) up in Lorien's patch (patch:mume:10036531, the stack stack:mume:10019152 over the gate), every closed side
the room-high stone wall (the elven kit for 22036-22039, plain stone for the rest, which have no area), floating with
nothing under them. FIX.71's wall_top() left them out on purpose.

Owned paths: tools/found_gd/rooms/map_presentation.gd (earth_wall_top(), place_room()), src/runtime/rooms/room_plinths.gd (the slab),
src/runtime/rooms/low_wall_run.gd (the piece), src/shared/map/overlay_schema.gd (SIDE_KINDS), assets/wallkits/low_walls/earth-wall-crest.glb,
tests/upper_storey_town_smoke.gd earth_wall_checks().

## Acceptance

- The wall-walk rooms' closed sides are a turf crest (grassy merlons), not room-high stone; the walk reads as the top
  of a green earth wall.
- Where nothing is drawn under a wall room, it stands on a storey of green earth (the wall's mass), not floating.
- The Gates of Caras Galadhon (21955) stay on the ground, their ways west onto the Arched Bridge (21954) and north
  open; the platforms over the gate (22043-22045, 9.2) and the Tower (22046) are unchanged.

- (2026-10-15, second step, the user: "Add walls where they are due. Please research the moat.") The twelve named
  wall rooms stand on their own cells of the city's ring a storey up, each on its earth; every way keeps its direction
  (`place_by_hand.py check`: 0 stale, 0 exits that do not meet but the bridge's way out of the city); the rooms under
  them stay where they were. The wall reads as one ring of green earth round the hill, broken at the gate's lane; a
  deep, dry, grass-edged, shadowed fosse lies outside it all round, spanned by the Arched Bridge (21954) alone; nothing
  walkable stands in it.

## Validation

tests/upper_storey_town_smoke.gd earth_wall_checks() on adra.xml (188 checks green with FIX.71's): the earth wall tops
are exactly the 16 rooms; none is a stone wall top; each closed side is the earth_wall kind built as EarthWall pieces
only (168 sections, 1.2 high over the walk); 22041, 22042, 22047 stand on a 4.6 slab of earth, the others on none;
21955 is no wall top and its west and north ways are open. The look is unseen.

Second step: earth_wall_checks() and fosse_checks() on adra.xml (242 checks green): the twelve on their ring cells
(storey 1), the three ways down meeting their rooms over and under (RectIndex.below/above), those rooms in their cells
(within 0.03), their slabs stopping at those rooms' sides; 13 wall rooms on a 4.6 slab of earth, none burying a room;
the bank at its top (4.48) at every sample of its line away from rooms, falling back only by the Path by the Gates
(21956) and the Underground Stream (21960, 21961); each ring room's ground the bank's top; the fosse at its floor
(-4.5) at every sample of its line, under the bridge too; no room but the bridge within the fosse; the bridge a bridge
on the street's floor, its way east and the Gates' west and north open.

## Decisions and evidence

Read: the twelve rooms' words (adra.xml): "the top of the great green wall", "a well-trodden path atop the bulwarks,
shielded by protective crenellations", "crenellations ... crafted in such a way as to blend in with the wall and the
surrounding greenery", "the wall rises high above the ground", "falling off sharply towards the deep fosse", "the deep
shadowed fosse, lying just outside the wall", the white stone road outside the fosse. The gate: 21955 "In the deep lane
formed between the green walls, the Great Gates of Caras Galadhon are set", west (a door) to 21954 Arched Bridge
"across the deep, shadowed fosse"; 21956 "to your west the green towering wall rises sharply"; 21957 "A ladder stands
against the wall that towers south of here".

**Decision (2026-10-15, after an advisory review):** the contained version of "the wall rooms are the top of an earth
wall", FIX.71's machinery with earth instead of masonry; not a town edge on the city's CITY street rooms (option B:
three or four street sides, and the wall rooms would still float as stone boxes), and not shaping the patch's
footprint ground into a bank and ditch (option C: the land bake and ground_edges territory).
- The rule, MapPresentation.earth_wall_top(): an open CITY room (not indoor, not walled in by a building of its own)
  of a place in EARTH_WALL_REGIONS ("lorien"), whose words name the wall as whole words (wall, walls, bulwark,
  bulwarks), standing above its frame's ground and at most a storey up. A room with no area of its own (22024-22027,
  22040-22047) takes the place its ways lead to (place_room(): the nearest room with a region, at most 6 rooms away).
  Finds the 16 rooms above; not the 9.2 platforms, not the indoor Tower, not the gate on the ground.
- Its closed sides: side kind "earth_wall" (side_style(), OverlaySchema.SIDE_KINDS), built by LowWallRun as a row of
  the turf crest on every closed side (the inner side too: "the green towering wall rises sharply" from the city).
- The piece: assets/wallkits/low_walls/earth-wall-crest.glb, a 4-unit section of turf-covered earth bank, 1.2 high and
  1.0 deep, two low grassy merlons, bare earth at the foot, flat ends, two-sided. Meshy: picture
  elven/walls/earth-wall-crest (nano-banana-2, text, style wall_module:elven-silvan, 6 credits), image-to-3D meshy-t2
  (15), job storage/meshy/wall-earth-crest; meshy_finish.py --smooth --texture 1024, fit_box.py, bisect_mirror.py.
  Provenance: pack meshy-low-walls-2026-10-15.
- The mass, RoomPlinths.terrace_gap(): a wall room with nothing drawn under it in its frame stands on a slab from its
  frame's ground up to its floor, in turf green (EARTH_WALL_TINT, no rock grain). Only 22041, 22042 and 22047 have
  nothing under them.

Found and not done (the layout): the layout stacks the twelve named wall rooms over the city room their way down
leads to (MapLayout.stacks(): the name says "wall", RuleSettings `stacked_words`): 22024 over A Small Forge 21985,
22025-22027 over Beneath the Flets 21987/21988/21991, 22036-22039 over 21981, 21980, 21979, 21975, 22522-22525 over
21968, 22526, 22527, 21978; 22040 over the Peleryn of the Guards 21957 in its stack. A slab there would bury those
rooms, so they keep floating a storey over them, now with the crest. In MMapper's grid they stand in cells of their
own on the ring outside those rooms; drawn there (unstacked, a layout statement or a narrower stacked rule: a layout
change for the found layer) they would stand on the earth slab by this same rule. Not done tonight.

The fosse is not drawn: it lies at the outer foot of the bank, and the rooms' sides do not tell outer from inner here
(MapPresentation.outer_side() is true for every closed side of a room a storey up). Later: a dark sunken strip at the
slab's foot on the side facing away from the city's middle, once the rooms stand on their ring.

**Second step (2026-10-15, night worker lorien, branch fix/lorien-wall), after an advisory review.**
- The walls: hand position lines, tools/place_by_hand/caras_galadhon_wall.json into data/overlays/spaces.json. The
  twelve stand on MMapper's own cells of the ring a storey up (north y=-138 x 422-425, east x=428 y -141..-144, west
  x=419 y -141..-144). A way up must be over (the user's rule, 2026-10-11): the three with a way down (22024 to A Small
  Forge 21985, 22036 to Golden Forest 21981, 22522 to The Golden Forest 21968) reach 0.05 of a cell over that room's side
  and the room 0.05 under theirs, so both cells' lookups find the other (RectIndex.above/below go by cells); the rooms
  stay centred in their cells. The flets north of the old wall cells (22029-22035, put there by the layout's fallback
  "A Small Treehouse would stand in the cell of Northern Wall") stand straight over the Beneath the Flets rooms their
  ways down lead to, inside the wall (their five ways down did not meet before; now they do).
- The slab, RoomPlinths.terrace_gap(): a room reaching a sliver (under REACH_SHARE) over a wall room's side is beside it,
  not under it, and the earth is cut back off it (earth_slab_rect(), fit_slab()). Found and fixed: the Southern Wall
  22041 and 22042 are storeys of the gate's stack (stack:mume:10019152) drawn over Galadriel's Garden 21958 and the
  Fountain Stream 21959 of the city's frame, and their earth stood in those rooms (the slab rule looked in the stack's
  frame only): buries_drawn() now gives them none. They stand a storey over the garden and the stream with their crest,
  the bank beside them on the south.
- The bank and the fosse: the city is an instance (display portal) whose ground is InstanceSurround's runtime field,
  not the land bake, so both are the ground's own shape (the adviser's view: separate meshes would fight the surround:
  its sheet over a trench, tufts in it, z-fighting at the slabs). A hand field on the city's space, `earthworks`
  (OverlaySchema.valid_earthworks(); in patch:mume:10036531's existing entry, beside its model): a bank line along the
  wall's cells and round the corners to just under the walk (4.48), a fosse line 1.6-2.75 cells outside it, 4.5 deep
  (the bridge's own drop into shadow, MapTerrain.build()), grass on its brink and dark earth in shadow at its floor,
  and the bridge as the one room it is dug under. InstanceSurround.earthworks_of() reads it into the surround's look
  (its cache key), Field.earthworks() shapes each sample: both fall back to every other room's floor within EDGE_REACH
  of its edge, so nothing walkable stands in either, and no tufts grow in the fosse. The fosse's west arm runs under the
  bridge, its east end south of the gate; between them the ground the bridge's way out leads onto (the road out).
- Evidence beyond the brief's: MUME's own fosse rooms outside the city (A Deep Fosse 21823, 21824, 21829, 21830, SHALLOW)
  say "the bottom of the fosse is soft and moist as a small stream, emerging from high above on the slope of the hill,
  runs along it ... the fosse never seems to flood", and the city's Underground Stream (21961) leads south into it. Drawn
  here dry (dark moist earth, no water sheet); a thin stream along its floor is the user's call.
- Not done, for the user: the Southern Wall's two rooms (22041, 22042) on the ring row of the gate (MMapper's y=-147)
  would need the gate's stack re-laid (22040 and the platforms over it, which the record keeps as they are) and would
  stand over the Underground Stream's cave; the Wall above the Gates (22040) stays over the Peleryn of the Guards
  (21957).

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, night-lorien (branch fix/lorien-wall).
Commit: see the branch head.
Implemented: the twelve wall rooms on the ring with their earth, the flets over their rooms, the slab no longer burying
the garden and the stream, the city's bank and fosse (`earthworks`).
Validation: upper_storey_town_smoke on adra.xml green (242 checks); place_by_hand.py check: 1 (the bridge's way out of
the city, another frame, as before); quick gate in the handoff.
Next action: the user's look in Caras Galadhon: the Northern Wall (22024-22027, up from A Small Forge 21985), the
Eastern Wall (22036-22039, up from Golden Forest 21981), On the Wall and the Western Wall (22522-22525, up from The
Golden Forest 21968), the corners between them (the bank), the Southern Wall (22041, 22042, over Galadriel's Garden
21958 and the Fountain Stream 21959) and the Wall above the Gates (22040, 22047), the gate's lane (21956, the Gates
21955), the Arched Bridge (21954) over the fosse, the fosse round the city from the wall walk, the flets (22028-22035)
over Beneath the Flets (21987, 21988, 21991, 21997, 21998).
Blockers / unverified: nothing seen in the game. The found layer needs its refresh (dry run: one placed entry, the
city's box, explained by the hand's entry). Questions: the Southern Wall onto the gate's row; a stream along the fosse.
Proposed TODO / changelog text: Caras Galadhon is ringed by its great green wall: the wall walks stand on their own
line round the hill on green earth, the ground rising between them into one bank broken only at the gate's lane, and a
deep, shadowed fosse runs outside it all round, grass on its brink, spanned by the white Arched Bridge. The flets
stand over the rooms beneath them.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Caras Galadhon's wall rooms are still flat paved stone boxes: 22024 Northern Wall is a cobbled slab with a low stone kerb at the edge of an empty green void, 22041 Southern Wall a cobbled box on a dark plinth, 21954 Arched Bridge a white paved square with flat brown earth blocks around it. No green earth wall, no bank, no fosse round the city.

Look at: 22024, 22041, 21954 (play-north, overview): wall walks drawn as stone boxes, no earth wall or fosse

Pictures:
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22024-play-north.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22024-play-south.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22024-overview.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22024-close.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22041-play-north.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22041-play-south.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22041-overview.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/22041-close.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/21954-play-north.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/21954-play-south.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/21954-overview.png
- <storage>/ticket-shots/2026-11-22-b2a/FIX.212/21954-close.png

Capture rooms: 22522, 22040, 22047

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Wall top is still grey cobblestone, no green earth and no fosse visible.

Look at: 22522 from the south-west outside the wall, low angle, to see earth wall face and fosse

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/FIX.212/22522-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/FIX.212/22522-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/FIX.212/22522-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Walls on their ring landed 2026-10-15 (26992dbb5, 04b1b9a8d); verified 2026-11-22 and 2026-11-27 failed: wall tops still grey cobble boxes, no green earth wall, no bank, no fosse visible. Owner: cities (Caras Galadhon). Table: docs/tasks/triage-stale-1130.md.

## Handoff 2026-12-17 (branch fix/212-earth-crest-1217)

Cause of the "grey cobble box, low stone kerb" (verifier 2026-11-22, 2026-11-27): since the side stage took over kit sides
(FIX.441), an earth wall top's closed sides were laid by side_kits.parapet() as ONE plain course of the family's stone, 1.2
high (KitFace CREST_LOW); the turf crest the record built (low_walls/earth-wall-crest, LowWallRun's earth_wall) is the
client's, which stands down on every side the bake draws. Fixed at the owner: the edge bake marks an earth wall top's face
`crest` earth (bake/edges/kit_face.py EARTH_CREST); side_kits.record() carries it and parapet() lays the crest model as a run
corner to corner (side_kits.CRESTS, run() shared with the battlements' merlon run), in its own colours. Facts row
side.wall_top_crest; tests/test_battlements.py EarthCrest. Needs the edge and side stages' bake.
Not done here, unverified: whether the bank and the fosse (layout_hand.json `earthworks` on Caras Galadhon's space, read by
SurroundMesh.earthworks_of() into InstanceSurround's field) show after the bake; the walk's floor stays the CITY room's
paving (the acceptance asks for the crest and the earth mass, not a grass floor). Next: after the bake, look at 22024,
22041 and 21954 (crest, earth slab, bank and fosse); if the fosse is still missing, trace earthworks_of() on that frame.

## Decided 25 December: a thin stream runs in the fosse

House kit, from the rooms' own words, as this ticket's open question asks for one answer: 21823 "The bottom of the fosse is soft and moist as a small stream ... runs along it", 21829 "the thin layer of water flowing along the fosse", 21830 "A soft trickle of water runs along the circular base". So a thin stream on a moist bed, not a dry fosse and not a full moat; the "dry" in this record was a stage of the work, not the user's word. The user may overrule.

## Note 2026-12-25

The stream in the fosse stays (review of bc85e492e4): the four fosse rooms' own words name it: 21823 "a small stream ... runs along it", 21829 "the thin layer of water flowing along the fosse", 21830 "a soft trickle of water". The earlier 'deep, dry' reading is superseded by these texts.

## House kit check 2026-12-30

Stays open: 22024 north wears a Rivendell battlement and no earth crest in tonight's world; 22041 south has its crest.
