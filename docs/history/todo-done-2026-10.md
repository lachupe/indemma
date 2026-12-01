# TODO archive: finished items, moved 2026-10-11, unchanged text

Moved from TODO.md on 2026-10-11 with the text unchanged. Items wholly finished are here in full (TODO.md keeps a one-line stub where the id is cited elsewhere); items with open parts keep those parts in TODO.md and only their finished history is here, under the same id. Each entry is headed by the section and the first line of the item.

## From section R. The architecture refactoring (under way)

### Finished history of: - **R.3 Ground and height unification** (F H · U H · I H · C XL) *the user, 2026-10-03*. FIX.44-46 w

  - Audit h's 77 rooms a storey off `floor_of()` (2026-10-05, branch soil-r3tail): the audit's fault. It compared the
    drawn floor with `floor_of()`, a floor's height off its storey, without the storey, so every world room on storey 1
    or -1 measured one LEVEL_HEIGHT off. Fixed in the check; whole map 80 such rooms (37 up, 43 down), 0 off now.
    docs/ground-unification.md, open item 8.

  - P0 done (2026-10-03): `docs/ground-audit-2026-10-03.md`, `tests/ground_audit_smoke.gd` (map tier, 3 min; `--all`
    the whole map, 35-55 min, by hand; `--strict` fails every class). Over 21,402 rooms: piece feet over the ground 26,624
    (7,345 over their own floor), open or short floor edges 5,304 sides (land-facing 2,011, corners), eased rooms whose
    `relief_height()` is not the drawn floor 4,141 of 4,152 (worst 14), relief-scaled holders off the land's scale 565
    (faces east/north, `Way`, `SteepMark`), the land's detail uncalmed at 7.8% of room edges; figures and instances
    clean. FIX.36's classes: 127 scaled rooms kept from the cliff look by `unit_room()`, 211 land-curtain sides, 106
    portal grounds over the land. FIX.44-46 rooms sit in named classes there.
  - The ground digests on a fixed test map (2026-10-04, branch soil-fixture; the user: "Yes, fixture"):
    `tests/ground_model_fixture_smoke.gd` (fast tier, about 10 s, no adra.xml) holds the land's base (mask, grounds,
    roads, offsets; FROZEN and FROZEN_PATHS) on `tests/fixtures/ground_map.xml` (43 made-up rooms of every ground kind)
    with `tests/fixtures/ground_map.json` as its only layer and a land made up in the test, so a data landing no longer
    moves them; it checks first that the fixture still holds each kind. `ground_model_smoke` (map) keeps its other checks
    and prints the live digests as a report, never failing on them; ground_build_smoke froze nothing. On main the live
    digests had already moved again (input 6b099d96 -> f9dfdb3f with the paths), which would have failed the old check.

## From section MAPEDIT. The user's map requests (queue)

### Finished history of: - **MAPEDIT.25 The Falls of the Glanduin: In the Rushing Torrent as an instance behind a falling wat

  **Done 2026-10-10 by hand (branch falls-hand-fixes):** data/overlays/spaces.json, patch:mume:14119973: display
  portal, origin hand, outside none (as Avallone, patch:mume:6007578), entered through the cataract east of 12353 as
  before; nothing of it drawn outside. data/overlays/readings.json, mume:4061045 (12354) and mume:14119973 (12353): the
  fall across, 12354 west into 12353, its sheet a curtain falling clear of the rock with spray at its foot and a dark
  opening in the face behind it (`behind`: "opening", Waterfalls.opening_mesh()). tests/falls_hand_smoke.gd.

### Finished history of: - **MAPEDIT.24 Buckland's North-Gate** *the user, 2026-10-10, with a picture of 3088 Behind the Nort

  **Done 2026-10-10 by hand (branch mapedit24-buckland-gate):** hand entries in data/overlays/readings.json: 3088 north
  and 97501 south a hedge of the tall kind (`side_kinds` hedge, height high, `boundaries` hedge) with a closed wooden gate
  (`gate`, RoomHedges.build_gate()) built whatever Discovery mode has found (`seen`, the new hook
  MapPresentation.seen_gate(), read in local_boundary(): only the side is built as the door; the door stays unnamed and
  a secret to the client; every other hidden door is as before); Old East Road 2679 south (the Hay east of the gate,
  "the hedgerow blocks your way to the south") the same tall hedge. The country hedge band now honours a hedge's
  `height` (RoomBands.band_thicket(); no other hedge entry has one). Checked, unchanged: Dusty Road 3084-3087 (no door
  on the Hay; 3087 west a hidden door into the Zarboff Smial, underground), the High Hay rooms 3099, 3102-3109,
  3112-3114, 3119-3122, 3126 and the fields 3098, 3111, 3115, 3118, 17707 (the Hay is their closed hedge sides, no door,
  no fence), Crickhollow 3128, Newbury 3130 (CITY, its hidden door into the mayor's office indoors), Tunnel under the
  Hedge 3129 (its gate east is in the tunnel's rock). No south gate of Buckland is on the map. tests/buckland_gate_smoke.gd.

### Finished history of: - **MAPEDIT.21 The statuary door of A Great Hall (34276 south, to 38018) needs its own model** *the 

  - **Yes 2026-10-10** (the user): the statuary model, about 21 Meshy credits (a picture and a textured image-to-3D
    model, no rig): a dwarven stone slab carved as a niche with a dwarf statue in it.
    Made (21 credits): the slab, niche, runes and knots came out, the statue lost its head and beard in meshy-t2
    (docs/captures/statuary-door-2026-10-10/); the user: use this one (no retry).
    **Done 2026-10-10** (branch statuary-door-model): data/door_models.json ("statuary"), RoomDoors.door_model() and
    dress_model(): the model over the turning slab in place of the code-built statue, carved towards the hall (the side
    flagged HIDDEN), its plain back to the Small Alcove's "moveable slab"; checked on the map (both rooms' copies).

### Finished item: - **MAPEDIT.1 A Watery Cave as an invisible instance off the map** *the user, 2026-10-04*: "Watery c

- **MAPEDIT.1 A Watery Cave as an invisible instance off the map** *the user, 2026-10-04*: "Watery cave should be
  instance, together with the room 1n of or so, where the city of harlond now sits. Invisible instance, off the map."
  Read as: A Watery Cave (1124, standing in the Gulf of Lhun 2-3 cells off the beach after FIX.69(b)'s re-bake), its
  cave rooms (Tunnel's End 1125 ...) and Near a Dock (104402, today in the cell west of Harlond East Gate 1122) are one
  instance that is not drawn on the map. This replaces FIX.70's "104402 squeezed in one cell north as a cave mouth";
  the cell west of 1122 still takes the Grey Havens as an elven-city miniature (FIX.70). Owner: Map Editing (with
  FIX.70). Built as a portal with its entrance in 104383's cell (55dadd41, Map Editing); truly hidden needs FEAT.2. Was planned as: one space with `display: hidden` (docs/local-spaces.md), no FEAT needed unless
  hidden falls short (then its own item). The user, later the same day, standing in 104402 (screenshot): "The room
  i am in should become part of the instance (rooms to the south). Inscance should be hidden. Its entrance should be
  squeezed in the northern room (1n of current). And the room cell of current room should be taken by the Harlord
  city icon. The harlond city icon ATM is a miniature in the room to the east of this room." So the hidden instance's
  entrance is drawn squeezed into the cell north (61,-75, The Gulf of Lhun 104383), and 104402's cell (61,-76) takes
  the Grey Havens city icon, today at Harlond East Gate (1122).
  **Closed 2026-10-08, done and seen.** The user, asked whether a cave mouth with the rooms off the map is what was
  meant: "Whats the very first room of the instance? What is the name? Do not hide the entrance, If i recall correctly
  it should be right near the city icon, on the north side of it". So the entrance stays visible and no hidden kind is
  wanted (FEAT.2 closed). As it stands on main: the instance "A Watery Cave" (cave:hand:watery-cave, a portal), first
  room Near a Dock (104402), its mouth a rock pile in the south half of 104383's cell (61,-75), directly north of the
  town model in 61,-76. Seen off screen (/home/aza/mume/captures-2026-10-08/havens/FIX70-1122-before.png, MAPEDIT1-104383-before.png,
  MAPEDIT1-104402-before.png); tests/havens_block_smoke.gd holds the rooms' places.

### Finished history of: - **MAPEDIT.9 The Redhorn Pass drawn as a round rock dome, not a pass** *the user, 2026-10-05, scree

  **Triage (Map soil, 2026-10-05, headless): FIX.81.** The room's own floor mesh spans 66.5..80.0 over its floor_of
  70.6, a hill of 13.5 inside one cell: MOUNTAINS rooms get the hill relief (TerrainFacts.RELIEF_HEIGHT 4.6) plus the
  lift easing to neighbours the Redhorn re-bake raised (15164 at 82.6), and that builds the dome on what the words call
  a pass. Two pieces stand 2.1-2.6 over its ground (the crown's boulder). Fix: a room whose words or name make it a pass
  or a trail along a mountain (a road-like room in MOUNTAINS/HILLS) keeps a level way across it (the hills only off the
  trail's line), and its south side gets the scree band the data already holds (side_kinds south scree, "steep slope
  covered by fallen boulders"), checked to be drawn. Owner: Map soil.


### Finished history of: - **MAPEDIT.10 The Redhorn Pass (15257): boulders floating in the air, an open green valley instead 

  **Triage (Map soil, 2026-10-05, headless): FIX.82.** Floor 110.6..119.5 over floor_of 114.2; one piece 1.5 over its
  ground; sides west and north rock, east and south open. The floating cluster is most likely a band or prop seated
  on the room's floor plane or on the land before the stamping (P1b) rather than on the drawn ground; the green valley
  is the land west/south drawn by the land's own colours (MOUNTAINS rooms' surroundings in the Redhorn's block are FIELD
  coloured land at the re-baked heights). Fix: seat every prop and band piece by the drawn ground (GroundField), audit
  check a on this block; the land round a mountain trail takes the mountains' ground (rock, scree, sparse grass) from
  the rooms' terrain, not the field's. Owner: Map soil.

  **Built on fix81-82-redhorn (2026-10-07), unseen (nothing rendered).** The piece 1.5 over its ground was the
  boulder closing the way north (the hidden door "looserocks", a rock clump 2.6 wide as its leaf): a door in a bank
  or a hedge hung at the floor's height, and the ground falls 1.5 from the room's middle to that side. Such a door
  now stands on the lowest ground drawn under it (`RoomSides.door_seat()`; a door in a wall or an arch keeps the
  floor's height): its foot 1.54 over -> 0.46 under the lowest ground under it. Map-wide about 650 of the 1,145 door
  sides of open country stand on ground more than 0.1 off the floor (316 more than 0.5; an estimate from the map,
  the probe's). Nothing else of 15257, 15161 and the eight rooms round each hangs more than 0.3 over everything

### Finished history of: - **MAPEDIT.11 The "looserocks" door between The Redhorn Pass (15257) and Mountain Trail (15279) dra

  **Triage (Map soil, 2026-10-05): FIX.83.** The door's look is FIX.65's (Map Analysis: a door the words call loose
  rocks drawn as a rockfall heap, not a cave arch; hidden from 15257 until found). Map soil's part: the walls round it
  by 15279's words (rock walls west and north, a sheer face east) through side_kinds, and no floating slab over the way
  (the arch's lid seated on the ground).

### Finished history of: - **MAPEDIT.12 The camera goes inside the mountain, and from inside the land is an empty shell** *th

  **Landed 2026-10-08 (2eda9fe2; two faults of it fixed the same night, 3ccd6f69), unseen:** OrbitRig.keep_out(): where the drawn ground (GroundField.surface() from
  the body's feet, or a shaped room's floor up the slope, MapTerrain.shaped_top()) stands in the line from the body to
  the eye as drawn (the camera's h_offset and v_offset counted), the camera is lifted over it, up to the steepest angle
  the player can set (1.35), and past that moved in along its line in front of the land; the angle and the zoom the
  player set are not changed and come back as the land gets out of the way (at once out, 1.2 rad a second back).

### Finished history of: - **MAPEDIT.13 The Great Gates (17903) out of the Moria instance, over Threshold of Moria in the wor

  as upper room". The Great Gates (17903, mume 15422782, HILLS; MMapper puts it at 139,-207 among Moria's rooms) is a
  room of the Moria portal patch:mume:1399634 (found.json, a rule space; also named in data/overlays/pandora.json's Moria
  area, "also": mume:15422782, placed at 139,-207 "interpolated"). Its exits: west through a hidden DOOR into Moria
  (34061), down to Threshold of Moria (16350, 389,-155, in the world at the east gate). Its words: "Moria's eastern
  gate ... A great arch frames the impending darkness to the west ... To the east can be seen a lush dale ... The north
  and south yield sheer drops onto a talus covered field. Below, a wide marble staircase leads to the broken road of
  Durin's way." Wanted: 17903 drawn in the world a storey straight over 16350 in its cell (up is up), visible in the
  terrain from outside as the gate's upper room above the stair, with sheer drops north and south; Moria's instance
  keeps every other room and is entered by 17903's west door. Fix by hand (memory: hand fixes over new rules): take
  17903 out of the patch (a hand entry, and the Pandora area's "also"), stack it over 16350, every exit meets (its
  west door then joins the instance's way in), the found refresh. Owner: a fresh worker (Map Editing's kind of work;
  places as data).

### Finished item: - **MAPEDIT.15 The elven archway on only a few of the Grey Havens' buildings** *the user, 2026-10-06

- **MAPEDIT.15 The elven archway on only a few of the Grey Havens' buildings** *the user, 2026-10-06*: "Why is elven
  archway only used in some buildings in the city, but not most?" Cause, read in the code: MapRoomView's doorway piece
  takes the side's wall kit only for an exit with a door (`gate_kit = side_kits[side] if door ...`, map_room_view.gd
  by "A doorway is the side's wall kit's"); an open way through a walled side (no door: most shop and house entrances
  in MUME's towns) is the family's own piece, the dungeon kit's dark arch, in every culture. The Grey Havens have 47
  exits with doors in 278 rooms. Proposed (FIX): an open way takes its kit's open archway (`gate_open` where the kit
  has one: elven/gate-open, the empty opening; else its `gate`, which for the dwarven kit is already open), no leaf;
  wall_kits_smoke to cover an open exit in the elven street. Mind the per-kit leaf work (WallKitRule.KITS, the session
  "mmapper community zone imagery", 466b0c7f): the elven entries move `gate` to elven/gate-open when the pair leaf
  lands, so the open-way rule should read the open piece, not `gate`. Owner: a fresh worker.
  **Built 2026-10-08 (branch havens), seen off screen.** Corrected first: an open way through a walled side was not
  the dungeon kit's dark arch but a bare gap a doorway wide, with no arch at all (CaveKit.segments(); the arch piece is
  a door's or a cave mouth's only). Now MapRoomView puts the side's kit's doorway standing open (`gate_open`,
  open_arch_kit()) in that gap, no leaf, where the side wears a kit that has the piece: the elven kits. Not a way half
  the side wide (a street carrying on), a cave's mouth, or the gap a way climbs through (WayOpenings). Kit-neutral by
  the piece: the dwarven kits have no `gate_open`, so a dwarven open way stays a bare gap, and the dwarven question in
  U is untouched. tests/wall_kits_smoke.gd, check_open_ways(). Pictures:
  /home/aza/mume/captures-2026-10-08/havens/FIX49-1638-before.png (the Bakery's way south: a gap in the wall) against
  MAPEDIT15-1629-after.png (the Bakery north and the house south of Inside the Grey Havens' street each with a white
  elven archway). Not counted: how many of the Grey Havens' ways changed.

### Finished history of: - **MAPEDIT.19 The Grey Mountains: the block east of 7645, the climb 7649 - 7646, the peak 116257** 

  - *One cause for A and B: the block's relief reading, baked into the land.* A room of the world stands on the
    baked land of its cell, and the block's land is the relief reading's (data/world/relief.json). It stands the
    climb 7650 river 79.9, 7649 93.7, 7648 85.7, 7647 86.7, 7646 87.7 and 7645 73.8: the foothill the highest room
    of its own climb, the two ways up 1.0 each, and 13.9 between 7645 and 7646 (a forced climb of the reading, "valley
    beside height"), against "You have descended a bit in elevation from when you were east of here". That 13.9 is
    the block east of 7645: the land between them (424 and 425, -53: 78.4, 83.1) ends in a face under 7646, and the
    row 7646 - 7648 is a shelf 17 to 22 over the rapids south of it (67.1, 70.7, 75.3). The hand's entries of
    MAPEDIT.16 item 3 (7649 `elevation` -9.2, `climb` 2.0 on 7648 and 7647) are as far as a hand reaches: 7649 is
    drawn at 84.5 on a shelf of land at 93.7. The "water room 1s", 7650, is level with the river above it (7720
    80.2, 7721 80.5); the fall is the 4.6 to 7719 below it, a plain river room, where the words put the rapids two
    rooms on (Rough Whitewater Rapids 7718, Whitewater Rapids 7717). No rule and no code is at fault.
  - *Proposed (measured in scratch, not applied):* seven `sides` for data/world/relief_hand.json, each with its
    sentence: 7649 2.3 to 4.6 over 7650 ("Clambering up the boulders from the river below"); 7648 a storey over 7649
    ("foothills ... that rise up sharply to the west"); 7647 a storey over 7648 ("you must climb up the steep, darkly
    coloured stone"); 7646 a storey over 7647 ("Just a little higher and you'll be there"); 7646 1.0 to 9.2 over 7645
    ("descended a bit"); 7650 at most 2.3 over 7719; and 7645 at least 13.8 over the road at the tower 7642 ("any
    entrance further east becomes decidedly tougher"). Read again with them, all 44 sides are met and no walked exit
    is torn: river 79.8, 7649 82.2, 7648 86.9, 7647 91.6, 7646 96.3, 7645 87.2, 7719 77.6, 7718 73.0, 7717 68.4;
    nothing else moves by more than 0.2. The price, to decide: the river at the tower lies 18 under the ford, so
    one way between the tower and the top must be a tall climb, and it moves from 7645's east side (13.9) to its
    west (18.3 up from 7642), where the tower's words put it. Then MAPEDIT.16's hand entries on 7649, 7648, 7647 come
    out and the block is baked.
  - *What the readings on main already say:* no place reading covers these rooms (open country, no space; the one
    stored place here is the cavern north of 7645). The room readings state most of it: 7648 up `++` "you must climb
    up the steep", 7647 up `+` "Up and up you go.", 7649 west `+` "rise up sharply to the west" and east `--` "the
    river far below", 7650 north `+`; 7645's east is only a context row, though its text says it. They reach the
    block's land only through relief_read's intake of the readings (docs/readings-proposals/heights.md, section 2),
    which is not built: built, it would give the ladder its order without a hand's line, and not 7645's.

### Finished history of: - **MAPEDIT.18 End of the Worn Trail: things hanging in the air, the tower sunk and small beside the

  **Done on the branch `worn-trail` (pictures: captures-2026-10-08/walls/WORN-TRAIL-*, its INDEX.md):**
  (a) *Hanging props, a rule fault.* The Marble Staircase (86) is an open road whose closed south side is a band of
  boulders; its two carved reliefs and its torch were placed at that side's wall slots and hung 1.4 to 1.9 over the
  ground. Map-wide, of the 4,873 rooms that hold a kind placed at a wall, 180 had a prop mounted on a wall (everything
  it draws off the floor) at a side where no wall stands: 205 props (ivy 143, torches 28, hanged bodies 12, wall
  paintings 7, carved reliefs 6, guild banners 5, shields 2, a lantern, chains); 0 after. Such a prop now looks again
  among the sides that have a wall (50 moved) and is not drawn where the room has none (155: ivy 124, hanged 12,
  torches 7, guild banners 5, shields 2, paintings 2, reliefs 2, chains 1). MapProps.mounted(), walled_slot(),
  RoomSides.walled(); held by props_smoke (every 8th such room and 86: 22 faults of 611 before) and

  (d) *Hanging objects above the castle.* The castle tower's model (Entrance_Castle_Tower.glb, every tower entrance of
  the map) held two parts in the air: a sliver of 66 triangles 0.32 over its top and a round drum of 1,270 triangles
  0.32 over the walls under it. Taken out of the file (tools/meshy_kit/drop_floaters.py, new); the model's box is
  1.45 tall where it was 2.0, so every tower the rules draw stands 1.38 times as large where its height was the

  (b), (c) *The tower sunk, the stables huge beside it.* The tower's hand entry (tower:mume:5213486) names the castle
  tower as its `model`, which fills its cell as the stables fill theirs (16 by 11.4, 17.8 tall; the stables' ridge
  6.4), and `stands: "anchor"` (new, OverlaySchema): its level is the trail's floor and its model stays there, on a
  foot of rock down to the river's bank 9 to 14 under it (LocalSpaceRoot.build_foot()), where FIX.36 (3) would seat it
  on the bank. The stables are as they were.

    footprint it stood 43.9 across and 40 tall, its gate 7.4 wide and 8.6 tall (a room is 16 wide, a body 1.8 tall);
    now 33.0 across and 30 tall, the gate 5.5 by 6.5, its steps still on the footprint's front at the anchor. The
    footprint stays 3 x 3 cells (the keep needs 2.5). The other dark towers: `tower:mume:10708311` on one cell and
    `tower:mume:8928178` inside its anchor room (7 across) keep the slim built tower, not touched;
    `tower:mume:11479617` is not drawn as a portal.
  - *What had no wall stands by itself* (a kind's `standing` entry in data/props/rules.json, MapProps.standing()): a
    torch is a brazier burning on the ground, a hanged body hangs on a built gibbet (ObjectView `hanged_gibbet`),
    ivy is a clump on the ground, a guild banner a banner post, a shield a round shield on a spear; a lamp hung only
    under a roof stands as its post. Of the 155 props left undrawn, 146 stand now (ivy 121 of 124, hanged 12 of 12,
    torches 6 of 7, guild banners 5 of 5, shields 2 of 2); 9 are still not drawn (ivy 3 and a torch with no free

  - *For the record:* 12 towers are drawn by the rules as the castle tower; 10 changed size when its box went from
    2.0 to 1.45, all by 1.38 (seven on one cell, 10.0 to 13.8 tall; two inside their anchor room and one on 2 x 2
    cells with one level, 5.1 to 7.0); two inside-room towers of 6 and 7 levels were bound by their width and did not.

## From section FEAT items (features found behind map requests)

### Finished item: - **FEAT.2 A hidden instance with a visible entrance** (F M · U M · I M · C S) *MAPEDIT.1, 2026-10-0

- **FEAT.2 A hidden instance with a visible entrance** (F M · U M · I M · C S) *MAPEDIT.1, 2026-10-04*: the user wants the
  watery cave (1124-1130 with Near a Dock 104402) "Invisible instance, off the map" with "its entrance ... squeezed in
  the northern room". `display: hidden` draws no entrance anywhere, so FIX.70 (55dadd41) made it a portal instead (its
  rooms seen only from inside, a cave mouth outside, squeezed into the south half of 104383's cell). Wanted: a display
  kind that keeps the rooms off the map but draws the entrance where the hand entry puts it.
  **Closed 2026-10-08, not wanted** (the user: "Do not hide the entrance ... it should be right near the city icon, on
  the north side of it"): the portal with its cave mouth north of the town model is what was asked (MAPEDIT.1).

### Finished history of: - **FEAT.3 Elven architecture for the elven towns** (F H · U H · I H · C L) *the user, 2026-10-04*, 

  - The package's first step: an elven wall family chosen by region and sky (no hack in MapRoomView), the gate in the
    open sides' doors and archways, a one-pillar layout, the elven lamp for the lamp prop in elven places only, the
    pieces committed with their provenance, tests (region_smoke, buildings_smoke, a new check that a roofed side keeps
    its own wall), and a capture for the user before landing (ask first).

  - **As built, 2026-10-06 (branch wall-kits: WallKitRule, src/map/wall_kit_rule.gd; docs/meshy.md "As landed").** The
    elven walls are a wall kit, a look beside `masonry` (which stays natural | worked): kits `elven` (the carved panel,
    the pillar at the ends of a walled side, the doorway) and `elven_house` (the plain house wall), chosen by
    WallKitRule.kit_for() from who built the room (its own `materials.culture` over its area's or its region's
    `culture` in data/overlays/regions.json: the area the Grey Havens, the regions rivendell, lorien, valinor), its
    masonry and whether it is roofed (terrain, a stated sky, the sky rule). Each face of a wall is the kit of the room
    it looks into (RoomMaterials); the carved wall only with the open sky on both sides. The pieces keep their own
    colours. A shut elven door is the doorway with its doors; an open one the open archway (elven-archway), swapped
    with no swing. The elven lamp is the `lamp` prop's "elven" appearance where the room's culture is elven. MapRoof's
    elven lids follow the same culture: the Lhun Valley's and the Tower Hills' houses lost them with the kit.

### Finished history of: - **FEAT.4 Forlond's own town outside at its North Gate** (F M · U M · I M · C S) *the user, 2026-10

  Findings (2026-10-05): LocalSpaceRoot builds one PortalIcon at RectIndex.footprint_transform(layout, id) from
  layout.space(id): for the Grey Havens the TownModel.walled town on a 16x16 footprint at [-16, 0] from Harlond East
  Gate. Other ways in get a smaller model through configure_side_door / MapLayout.side_door() (a cave mouth or a hut,
  never a town): a second outside would most likely build on that path. Before the North Gate of Forlond is map id
  146 (mume:10287257), ROAD, MMapper cell 50,-75,0; exits north (road, 145), a hidden door south into Forlond (1752),
  west (360), the river west; the side away from road and river is east (51,-75), its cell unchecked.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FEAT4-146-before.png): a bare pale gate frame stands at the way in.

### Finished history of: - **FEAT.5 Dwarven architecture for Moria and the dwarven halls** (F H · U H · I M · C M) *the user,

  ends of a walled side, doorway, the colonnade's pillar), `dwarven_ruined` (the same with the broken wall as a third
  of a run, where the room's state is ruined, abandoned or neglected) and `dwarven_defiled` (the orc-spoiled wall,
  state defiled, which joined the readings' states), for rooms dwarves built (their own readings, or the region moria)
  of worked masonry; the dungeon kit's leaf hangs in the dwarven doorway scaled to its opening (1.44 x 2.75) in the

### Finished history of: - **FEAT.7 Meshy ruins and castles as instance entrances** (F M · U M · I M · C M) *the user, 2026-1

  EntranceModels picks, by the place's kind, region, MUME's EVIL rooms and names, a ruined arch or the ruined passageway
  for ruins, the castle's keep or wall with towers for keeps, the castle's tower for every tower that is neither dark
  nor a lighthouse (the user, 2026-10-07; 06fb5b89), and the
  Infernal Skull Portal for an evil place's gate or door; a stable hash of the space's id among a look's models; the
  overlay's `model` wins ("built" keeps the icon's shape); fitted to the footprint, front to the anchor (docs/meshy-kits.md,
  "Entrances"). On adra.xml as first built: 4 castles, 5 towers, 2 ruins, 1 skull gate (portal_icons_smoke lists them;

### Finished history of: - **FEAT.5 A dwarven kit for Moria, the Blue Mountains and other dwarven places** (F H · U H · I H ·

  - Preview 2026-10-05 (scratch checkout .claude/worktrees/dwarven-preview, not for landing, replaced by the dwarven
    wall kits of 2026-10-06; its edits are kept as /home/db/mume/storage/previews-2026-10-05/dwarven-preview.patch): the user's seven ChatGPT
    pictures (/home/db/mume/storage/openai-dwarven) on Meshy T2 (15 credits each), finished smooth at 1024 px, fitted
    onto the dungeon kit's boxes as families "dwarven" (assets/dwarvenkit) and "dwarven_defiled": the plain wall as
    wall and wall_half, the ruined wall as wall_detail (the occasional variant), the square pier as corner, the
    knotwork pillar as the pillar piece (template-detail), the doorway as gate, the stairs as stairs; walls and stairs
    turned 180 degrees so their carved face looks into the room and the flight rises as the kit's (toward +Z); chosen
    in MapOverlay.resolve() where MaterialRule.masonry_of() gives "worked" and the materials' culture is dwarven:
    1,135 rooms. The Great Hall (34274) read well: massive granite, the doorway's keystone and knotwork, the pier.

### Finished history of: - **FEAT.12 Openings where a way passes through a wall, and their models** (F M · U M · I M · C M) *

  fast tier, 9f543995):** the kit (Meshy, meshy-t2, 249 credits; nine models) is imported (`assets/props/meshy-ways/`)
  and in `data/asset-provenance.json` (meshy-ways-2026-10-08); its pictures, jobs and README are on the laptop
  (`/home/db/mume/storage/meshy/way-kit/`). Where a way climbs through a cave-kit wall the gap stands where the way
  crosses the side (`WayOpenings`, src/rooms/way_openings.gd; `CaveKit.segments_about()`), and a piece stands in it:
  dressed stone the arch (its slits backed), natural rock whose higher room says mine, dug or timber the timbered
  opening, a full storey of steps square to the side the cleft (from the lower floor), else the narrow mouth (a tread
  to 1.6), the wide one (to 2.5, shifted 0.2 to centre its opening), the lintel over a bare gap (to 3.6). The rock-cut
  steps and the scree slope are way models (`data/props/imported_pieces.json`, kit `ways`): the steps for a stone
  stair in a cave or the hills whose room says carved, hewn, chisel or rough; the slope only where the words name
  loose rock. tests/way_kit_smoke.gd

  or rock stair's model and a ledge's rock among a cave's walls are drawn in the colour those walls come out in
  (`MapRoomView.wall_rock()`, `Palette.as_colour()`), and the ledge's rock is lit by its own normals under rock
  (captures-2026-10-08/looks/1-way-kit-*: the stair's red over blue 1.27 before, 1.59 after, the walls 1.56 to 1.65).

  **Done on branch `looks`:** the wall's gap was fixed by cd6deff2 (every ledge of the mine and the catacombs printed
  and pictured from the upper rooms); what still read as an opening in the middle was the mine's timbering prop at
  the middle of the way's own side in Collapsed Mine (109557): a wall prop no longer stands at a side a way climbs
  through, and the floor before a way on a side is kept clear (a mine cart stood at the stair's head in 109553).
  Map-wide a plain way on a side beside an exit along the ground stood at opposite ends of the side in its two rooms
  (31 of 464 pairs more than a stride apart, 21 of them 14 units): both rooms work out one place now (0 of 464;

### Finished history of: - **FEAT.18 Room heights from the text** (F M · U H · I M · C M) *the user, 2026-10-08*: "Height lik

  read all 1,060 halls; `tools/readings_ceilings.py` writes the 435 rooms the proposals give a number
  (`proposals/ceilings.json`: high 252, very high 105, out of sight 78; 4, 8 and 14 m mostly) into the generated layer
  `data/overlays/readings_ceilings.json` (OverlaySchema.READINGS_CEILINGS_LAYER, under `readings.json`: the hand's
  value wins in the 10 statue-hall rooms both speak of); the 274 without a number (low 181, open 54, crawl 39) are
  left out. On the map 431 rooms rise as said (`ceilings_smoke`), 2 are under the open sky (109563, 17795: no
  ceiling), 2 keys bind to no room, and a room overhead caps 2 (95762 Under the Causeway 8 to 0.55, 123173
  Underground Cavern 14 to 0.55). Pictures: `captures-2026-10-08/heights/` (INDEX.md). What they show, and so

  **Seams of the sloping runs, 2026-10-09** (branch `moria-seams`; the readings' ways put 261 rooms of Moria on slopes):
  where two rooms under a roof or rock meet on different heights inside an instance, the floor already ran on as one
  slope and the ceiling with it; what was wrong was round them. The rock round the rooms (InstanceSurround) stands on
  the floors of the rooms round a point, weighed by nearness, and reads a sloping room's edge from its relief (it stood
  on the nearest room's floor and jumped where that changes: the wedges); each wall piece goes up to the ceiling's edge
  over its own stretch of a sloping side, and the outer sides of a raised or sunk room are raised with the rest
  (RoomSides.raise_walls()); a lifted ceiling is cut fine enough to follow the floor (RoomCeiling.finer()).

  **Step 3 and the dark as layers, 2026-10-09** (branch `heights-three`): a risen wall's upper courses are its kit's
  plain part alone (RoomSides.course_of(): a kit's own `wall_course` piece where it has one, none has yet; else the
  plain wall cut to the span PLAIN_SPAN names, mannish and dwarven so far); the cave kit's own rock is drawn through,
  not stacked. The dark over a ceiling out of sight is twelve level see-through sheets through the whole room
  (RoomCeiling.dark_veil()), so whatever stands in it goes dark with height, a prop or a model as the walls, with
  nothing in its own material; rough ribs; a ragged apron of shadow in under a lit ceiling beside it; the rock round

### Finished history of: - **FEAT.16 The chasm of Unqalome as a shaft** (F M · U H · I M · C L) *the user, 2026-10-07*: "Chas

  "chasm version 3 should land on main"): the found space patch:mume:7103648 (98 rooms; the crypt keep:mume:12182505
  hangs on it) laid out by hand in the shipped Pandora layer as a shaft on three levels 18.4 apart (storeys -1, -5,
  -9), with the cut at 60842 moved, the gap south of 60192 back and two of the Dry Stream's artefacts cured; its
  note, table and scripts are in `docs/tasks/place-readings/unqalome/` (DESIGN.md first). The space says

  instance"): the word is loaded on this place, 0 warnings, `storeys_below_smoke` in the fast tier, and
  instance_cache_smoke is green with it since c4c5f661. Held on the desktop against the design
  (`tools/place_reading_today.gd --hold`, `scripts/compare.py`: 98 of 98 rooms, the crypt's 12 beside their door, no
  room outside moved); its counts are in elevation_smoke (60 rooms raised, 29 over 7) and ledge_smoke (3 climbs);
  way_placement_smoke holds the pit's hole (60205) against the east wall and town_sides_smoke lets the chasm's open

## From section FIXME

### Finished item: - **FIX.122 Mob sizes by age and smallness** (F M · U H · I M · C S) *the user, 2026-10-09: "Some mo

- **FIX.122 Mob sizes by age and smallness** (F M · U H · I M · C S) *the user, 2026-10-09: "Some mobs are drawn too
  small - some small snakes, ants etc. May be fine, may be not. Some 'young' mobs are too big. young troll is as big as
  his bigger comrades."* The catalogue's `size_words` (young 0.8, baby 0.6, ...) reach only beasts
  (CreatureCatalogue.size_of()); the mobs layer has its own (RoomMobs.SIZE_WORDS, young 0.85), so a young troll in a
  room is drawn at the troll's full 2.3. Small kinds (snake 0.12, crawler 0.07, insect) are drawn at their true size and
  may be too small to read from the map's camera. Done the same day: Mormaeg 1.2 -> 2.0 (the user: "scale him up, its
  a big one").
  - **Size words on every kind, decided 2026-10-09** (the user: "For now, probably every kind"): young, baby, small,
    huge, great ... scale people, orcs and trolls as they do beasts, within bounds; one table for the catalogue and the
    mobs layer.
  - **A smallest drawn size, decided 2026-10-09** (the user): about 0.25 m, so snakes, ants, beetles and mice read from
    the camera; their order kept (a mouse under a rat).
  **Done 2026-10-09** (7de14a3d): size words on every kind (one table), nothing drawn under 0.25 m.

### Finished item: - **FIX.123 Trolls drawn by the briefed bodies** (F M · U M · I M · C S) *the user, 2026-10-09: "Hav

- **FIX.123 Trolls drawn by the briefed bodies** (F M · U M · I M · C S) *the user, 2026-10-09: "Have you checked /
  went through the mobs imported from meshy? There were some intended for trolls, but may be some named trolls, like
  Grinder?"* The things records (data/things/mob/*troll*.json) name a body for each troll kind (young troll and cave
  trolls Troll_Blue, forest trolls and troll mothers Troll_Gruff_Pale, the earth troll Troll_Gruff_Brown, mountain and
  stone trolls Stone_Troll), but nothing applies them: the catalogue picks among the four by the name's words and the
  room's hash. Named trolls: Bert and Crusher are pinned to Standout 7's orc Ironbound_Marauder, the NOC mountain troll
  to Stone_Troll, Tom and Bill to nothing. "The Grinder" is a troll clan ("a loyal clan troll of the Grinder", the mobs
  layer), drawn as any troll.
  **Done 2026-10-09** (the user: "Wire the records now"): 19 troll kinds pinned in data/mobs/notables.json to the body
  their record names (records that named Standout 7's Stone_Troll take Troll_Gruff_Pale, the huge ones Troll_Gruff_Brown),
  at heights by their words (young 1.9, infant 1.2, large 2.6, huge 2.9); Bert Troll_Gruff_Brown, Tom Troll_Gruff_Pale,
  Bill and Crusher Troll_Blue, the NOC mountain troll Troll_Gruff_Pale (its demo proposal too); the Grinder's clan
  trolls Troll_Gruff_Brown.

  Later the same day (597267aa): Bert, Tom and Bill their own bodies; the stone and mountain trolls the new stone troll,
  the Olog-hai the Olog-hai, the she-trolls and the troll mother the she-troll.

### Finished history of: - **FIX.103 A kit wall stretched to a cliff face's height; lids lifted by a wall beside them; the lo

  - *The stretch.* RoomSides.build_side(), the `kit or kind == "stone"` branch under `if face:`, drew every piece of
    a wall standing in a face out from the lower floor to as tall again as the drop, whatever the drop. By the layout
    260 walled sides stand in a face map-wide, 194 of them over a drop that stretched the wall past half as tall again
    (59 past twice, 3 past three times: the chasm's). As built, 11 such sides in the towns and at the chasm (60217,
    60219, 60220, 60235; 2044 A Hut 10.3 tall through its roof; 14408, 14517, 14533, 14535, 613, 761), 0 after. Now
    past RoomSides.FACE_STRETCH_MOST (1.5) the wall stands at its own height on each floor that is a built room's (on
    the higher where neither is), the face between and behind (stand_in_tiers()); the lower room's lid does not go by

    Not this rule's, left: a wall's foot carried down to lower ground with no face (A Cozy Bedroom 17532, Temple
    Ruins 2147, Grassy Hilltop 2101: pieces scaled 2.0 to 2.2, tops level); wall_settle's matter.
  - *Lids lifted by a neighbour.* MapRoof.fit() read the wall of a room beside the lid's over that room's own floor:
    a neighbour on lower ground (the river path beside the Small Wooden Shack, 11905) or with its wall lifted to meet
    the building (the branch beside the Tree House, 1983) raised the lid by the difference. Read over the lid's own
    room's floor now. With the stretch gone under 2044 and 1389, all four lids of FIX.101 sit on their walls
    (town_sides_smoke's LIFTED_BY_OTHERS is empty).
  - *The low wall under a roofed neighbour's eaves.* 79 sides map-wide lie between a room under a lid and a room drawn
    smaller beside it (65 of them a miniature's house beside a full-size one); the wall shown was the smaller room's
    low copy on all 79, so the roofed room stood open from that wall's top to its eaves. MapWindow.shows_over() now
    shows the roofed room's own wall, except where a way joins the two (5 sides, left to the smaller room: the doorway
    is where that room is drawn; they keep the slot).
  Tests: tests/town_sides_smoke.gd (tests/wall_stretch.gd, lid_checks(), party_walls()).

### Finished history of: - **FIX.102 S-18 read the hand's "apart" ids by today's name only** *the found worker's note, 2026-1

  same day (branch walls)*. SpaceRules.run() looked the overlay's turned-down and hand-roomed spaces up as
  `<prefix>:<today's anchor>`, while a hand names a space by the id found.json holds, which the matcher keeps when the
  way in moves. Eight shipped entries name their space so (An Ivy Covered Portico, Guild of the Arcane, Osse's Temple,
  the Entrance house in Rivendell's patch, the Dark Hallway keep, the Hall of the Assassins, The Staircase tower, the
  Last Bridge Fortress's Ruined Tower). None was merged wrongly for it: the rules run with and without the stored
  lookup find the same 1,260 spaces with the same rooms. The Ruined Tower (`house:mume:2602442#2`) is the one of the
  eight that is a one-place merge (3 pieces, 14 rooms), and the hand turned down that merged place on purpose. Now
  SpaceRules.stored_apart(): a space the rules find is also kept apart where it shares at least half the rooms of both
  with a stored space a hand keeps apart (the matcher's FoundLayer.KEEP_SHARE), so a piece of a place turned down whole
  still merges into it; 7 spaces are kept apart that way today (`apart_by_stored_id`), held in

### Finished item: - **FIX.101 Four town lids off their walls for another reason than MAPEDIT.14, and a low wall under 

- **FIX.101 Four town lids off their walls for another reason than MAPEDIT.14, and a low wall under a full-height
  neighbour's eaves** (F H · U L · I L · C S) *met measuring every town's lids as built, 2026-10-08
  (tests/roof_fit.gd); not chased*. (a) Two lids are raised to MapRoof.MAX_BASE or near it by something tall on the
  facing side of a room beside them, and hang over their own walls: the Small Wooden Shack in Tharbad (11905, eaves
  1.49 over its walls) and In a Tree House (1983, 2.27). (b) Two have something among their own walls' pieces taller
  than any lid may go, which stands up through the roof: A Hut (2044, a piece 10.3 units high) and the Hay Storage
  (1389, 6.56). They are listed in town_sides_smoke's LIFTED_BY_OTHERS; a fix takes them off it. (c) Where a room
  drawn smaller than its cell shares a side with a full-size roofed room, the side shown is the smaller room's low
  copy (MapWindow.shows_over()), so the larger room has a wall about 3 units high under eaves at 4.55 on that side: a
  slot under its roof, seen where the smaller room has no roof of its own to hide it. Not counted; count the shared
  sides between a roofed room and a lower one first.
  **All three fixed 2026-10-08: FIX.103.**

### Finished item: - **FIX.100 A dressed wall stretched 17 tall at the head of the climb down to the chasm's floor** (F

- **FIX.100 A dressed wall stretched 17 tall at the head of the climb down to the chasm's floor** (F L · U M · I L · C M)
  *the after pictures of 2026-10-08 (captures-2026-10-08/mountains/01-unqalome-m-after.png, the pale flat block with
  an arch behind the climb)*: Chasm Trail 60219 (mume:12182505), 13.8 over the floor room 60220 it climbs down to:
  its south side is built as a wall of its masonry kit with the way's arch in it, and under a raised room a kit's
  wall "stands from the lower floor, as tall again as the drop, each piece stretched" (RoomSides.build_side(),
  src/rooms/room_sides.gd, the branch `kit or kind == "stone"` under `if face:`): six pieces 4.1 wide and 16.8 tall,
  flat and pale against the rock (headless: MapRoom_60219's wall pieces, 16.8 high). The design's artefact (d) at
  the Dry Stream, cured there with `boundaries: "none"`; this side has the climb, so it kept its wall. Wanted: rock
  with the way as a gap in it (a `boundaries: "rock"` line for 60219 south, as the two sides of the cut have), or by
  rule no stretched masonry in a space whose floor is the cave's. Described, not chased: the walls are another
  worker's.
  **Gone, 2026-10-08 (FIX.103, the walls worker's rule; looked at on the merged tree:
  captures-2026-10-08/mountains/01-unqalome-m-after-merged.png):** no pale stretched wall behind the climb; the climb
  is a stair up the rock face. Closed.

### Finished history of: - **FIX.116 A town's streets that are not paved: what is left after Bree** (F M · U M · I M · C M) *

  (earth, sand, cobbles, paved; `MaterialRule.street_floor()`), stated for Bree in data/overlays/regions.json: of its
  64 street rooms 28 are earth, 9 sand, 12 cobbles and 15 paved, by their words (22 name stone, 24 dirt, sand or
  gravel, 14 nothing), plus 8 rooms of its Westhill (no area on the map) and the Beornings' training yard by hand.

### Finished history of: - **FIX.117 A model over a miniature's own rooms: the Prancing Pony's, and better rocks** (F M · U H

  miniature's hand `model` (spaces.json; the field portals have) stands on its footprint over its own rooms in place
  of their lids and of a cave's rock, comes off while the body is in any of its rooms, and is see-through only while
  it stands in the look (`LocalSpaceRoot.build_shell()`, `update_lids()`; tests/space_shell_smoke.gd with
  tests/fixtures/pony_shell.json, a placeholder). **The Pony has its model** (assets/town/meshy-mannish/Prancing_Pony_Inn.glb, 32 x 14 x 18; `model` on
  `house:mume:15496063`): its front on the footprint's front, on the Old East Road, as wide as its rooms; the rooms
  under a shell are not drawn while it stands and it has a ground of its own (captures-2026-10-08/looks/8-pony-*).

### Finished history of: - **FIX.119 Columns the words set out drawn as one piece at a random place** *the user, 2026-10-08*:

  *Measured (adra.xml):* 475 rooms name columns, pillars, a colonnade, pilasters or piers, 379 in the plural; 187 place
  them (against the walls or sides 58, rows 42, the middle 32, a ring 18, flanking 10, corners 5), 61 say what they
  hold up, 45 state a number. Of the 379 plural rooms the client drew two columns at quarter points in 120, one in 119
  and none in 140. The stored readings hold 285 column props, about 100 with a count and all with a `where`; the
  generated layer keeps only the kind and sometimes a side.
  *Done on the branch `columns` (pictures: captures-2026-10-08/walls/COLUMNS-*):* a kind marked `arranged` (the
  column) stands as the room's words say (PropArrangement, MapProps.arrange()): against the walled sides (three a
  closed side, the doorway left free), two rows of four, a pair flanking the named or first way, four corners, a ring
  (the stated number, else six), one in the middle; a stated number is that number, a bare plural four, a singular one.
  A small room (under 0.75 of a cell) gets two a long wall or a row, a ring of four, a pair. A likeness ("like green
  pillars", "columns of smoke") is not read. Only under a roof or rock or in a town's street: a river's, a field's or
  a road's room keeps its one piece. The columns are the wall kit's own pillar where the kit has one, reach the
  ceiling over them (RoomCeiling.height_over(), height alone, no thicker), and the rules' own four pillars of a worked
  hall (TerrainDressing.colonnade()) reach it too and give way where the words set columns out. They do not count
  against the room's prop limit (6, and 4 of a kind): the limit bounds the items, twelve bounds the pieces. A new word
  rule, columns-under-rock, gives a cavern's or a tunnel's built columns an item: 11 of the 140 rooms that drew none
  (the rest are stalagmites, likenesses, bridges' piers and things seen elsewhere; the props golden moved in those 11
  rooms, and the Hall of the Arcane, 9443, lost a rune relief to the room's limit of props).
  Of the 293 rooms that hold a column item (282 before the new rule, every one drawing one or two pieces), 213 now
  draw three or more, 15 two, 61 one and 4 none (walls 33, rows 17, centre 17, flank 9, ring 7, corners 4; 157 the
  words do not place, mostly four at the quarter points; 49 a single one).

### Finished history of: - **FIX.120 Other things the words set along the walls drawn as one piece** *the coordinator for the

  a kind with an `arranged` entry in data/props/rules.json (its words, its plural, how many a walled side, how many
  at the most) stands as a set where the room's words, or a reading, set several along the walls
  (MapProps.arrange_along()): torches, sconces and braziers (two a side, six), lamps and lanterns (two, six), shelves
  and bookcases (two, six), banners, tapestries and hangings (two, six), benches, tables and statues (one a side,
  four); a stated number is kept, a small room gets one fewer a side, a doorway's width is left free. What is mounted
  hangs only on a standing wall (MAPEDIT.18); where the room has no walled side the kind is stood as before, its
  standing form included. **A set is one item of the room** for every one of these kinds, as columns are: the other
  items of the kind are part of it, so a set takes no more of the room's limit than one piece did.
  Rooms with a set now (and pieces in them): shelves 71 (351), torches 25 (111), benches 16 (41), lamps 14 (64),
  tables 12 (32), statues 10 (31), banners and tapestries 7 (35).
  *A named thing is not pushed out by a generic one:* the word rule columns-under-rock is now the last of the rules,
  which is what a crowded room loses; the Hall of the Arcane (9443) has its rune relief again and no column.
  *A reading's count and place reach the rule:* an added item may carry `n` and `where` (OverlaySchema), the layer's
  4,836 entries were given theirs (tools/readings_props.py --annotate: 407 with a count, all with a place; no entry
  added or taken out), and PropArrangement reads them before the words.

### Finished history of: - **FIX.86 Findings of 2026-10-07, not looked into** (the evening batch; each is a lead, not a diagn

  - **`found run` cannot bring found.json's header up to date after a hand's space** while the migration check fails
    (TODO 2.22's open guard): a run with nothing to review refreshes the header only when the check holds, and no
    accept can with no entry. After 41e4c19d and ae165641 (hand entries in spaces.json, a diff of 0 entries) the
    header's `layout_inputs`, `placements` and `made` were set by hand to the run's own (.found/found.next.json),
    and `found bake-input` restamped the bake's section. Closing 2.22's guard removes the hand step.
    Closed 2026-10-08 with FIX.88 (branch found).

### Finished history of: - **FIX.79 Stepping out of the Small Hut (7730): the body lands under the ground of Base of a Cliff 

  **The soil (R.3 P3, 2026-10-05):** on soil-p3's drawn floors the hut's south edge meets Base of a Cliff's ground on
  the line (26.80 against 26.78; 7623's ground rises the 4.4 to the hut), so nothing is open there and no skirt is
  built; its west and north sides stand on plinths. If the picture still shows a gap under the hut, it is somewhere
  else than that edge (a corner, the walk's landing): the landing height is still open.

### Finished history of: - **FIX.78 A Grey Havens block cut off from the town by the instance's sea** (F H · U H · I M · C S)

  Starlight Garden (1636) a block of the town (two roofed houses in a walled yard, north) is drawn across open water
  from the rest of the city. Find which: (a) the block is placed a cell or more away from its streets (a hand or found
  placement jump: close it by moving the block, never stretching), or (b) the instance sea (soil-isea ec78a136,
  SeaLevel/InstanceSurround) fills empty cells inside the town between its quarters, where city ground belongs, or (c)
  the deck of FIX.73 (223867ec) or a sea_edge side opened a town side onto water. Fix both ways (the data and the rule
  that let it happen), headless; the town stays closed in (memory: towns read as closed in).
  Done (branch fix78-havens-block, hand data tools/place_by_hand/grey_havens_city.json): it was (a). A census of every
  Grey Havens room found three places outside the city's own rooms, now in its frame cell to cell: Starlight Garden
  (1636) with the Ivy Covered Portico's house (101442-101444), drawn by MMapper six cells north of Starlight Square
  beyond the Fishing Pier's sea (the user's block), squeezed into the Small Library's cell (1697 keeps a third of its
  east half, the Terrace a storey over the Hall); the Courier Service (1633) and Deeds and Apportions (18862), a rule
  house drawn as a separate instance, in the halves of the free cell east of Central Street; the Observation Post
  (1709), a rule keep seated outside the city wall, a storey straight over Rampart Road (1608). Three rule houses
  rejected by hand; every exit meets. Left by the user's earlier choices: the lighthouses' towers (FIX.57), the ships'
  instances and the ferry 1711 (FIX.74/77). (b) no: the instance sea's seeds lie only on the harbour's and shore's
  outer edge, none in the town's empty cells; (c) no.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX78-1636-before.png, FIX78-1633-before.png, FIX78-1608-before.png): Starlight Garden with the Portico's house, the Courier Service with Deeds and Apportions, and Rampart Road all inside the city's paving; tests/havens_block_smoke.gd holds the places.

### Finished history of: - **FIX.77 Rooms aboard ships and ferries: a deck with water round it, not a paved yard on land** (F

  **Built 2026-10-08 (branch havens), seen off screen.** Designed with an adviser: a vessel's deck is a `waterfront`
  of a new kind "vessel" (OverlaySchema, MapPresentation.DECK_FRONTS), by the hand's list, no word rule ("only
  exceptions should be treated differently"). Ten rooms in data/overlays/readings.json (curated, each with its outboard
  `water_sides`): the White Ship's three decks at the Grey Havens (1708, 1840, 1841) and at Avallone (1814, 1842,
  1843), Aboard a Large Fishing Boat (1725), Aboard the Ferry (1711), Ferry at Avallone (95766), Ferry in the Anduin
  (111275). What it does: the room is built as a deck (FIX.73's path: no walls, no house fronts, walked as a deck)
  with the look "ship_deck" (planks over the whole cell, the hull's side under its edges, no pilings) and a
  waist-high bulwark along each outboard side no way leaves by (MapRoomView.build_vessel_rails(),
  RoomObjectView.build_bulwark()); its water sides are the sea's, so the ship's instance has the sea all round
  (SeaLevel, InstanceSurround, no new sea code). MMapper marks the White Ship's decks INDOORS: SkyRule.OnLayout
  answers the open sky for a vessel's deck to the drawing alone (a `sky` in a layer split Below Decks out of the
  ship's frame: tools/readings_skies.py). Below Decks (95615, 95624) stay indoors in the ship's frame, by hand of
  planks and timber. Avallone's outside model, which stood in the middle of the White Ship's deck, stands in the cell
  west of the midships room (hand footprint on patch:mume:6007578, tools/place_by_hand/avallone_outside.json).
  Nothing moved (tools/rooms_where_diff.py: 0 rooms). tests/ship_moorings_smoke.gd (check_decks()).
  Pictures: /home/aza/mume/captures-2026-10-08/havens/FIX77-1725-before/-after.png (a paved walled yard on land -> a plank deck with bulwarks, the sea
  round it, the gangway side open north), FIX77-1711-before/-after.png (the ferry the same), FIX74-1708-before/
  -after.png and FIX77-1708-wide-after.png (the White Ship's three decks on the sea, a hatch down on the aftdeck, the
  village off the rail), FIX77-1814-after.png (the ship at Avallone: three decks in a line, the gangway north),
  FIX77-95615-after.png (Below Decks: planks and timber walls).

### Finished history of: - **FIX.75 Roofs drawn with an offset from their walls** (F H · U H · I M · C S) *the user, screensh

  Now MapWindow.lid_transform() stands it on its cells and stretches the cells' box onto the rooms' drawn box. Before:
  4 lids in the Grey Havens' patch off by a quarter or half cell (Guard's Mess Hall, the Spicy Swordfish House, the
  Laboratory, a Grand Foyer) and the Living Room on the Road to Grey Havens by 2.6; now 559 lids measured, none off
  (tests/buildings_smoke.gd, lid_fit_checks()). The stacks' missing roofs and towers are not this: see the coordinator's
  note under FIX.52's stacks (the Post Office is capped by the open platform over it; the lighthouses' tower model goes
  with a hand miniature, which draws rooms, not a model).
  **Measured as built 2026-10-08** (branch walls): tests/roof_fit.gd measures every lid standing in the window, the
  miniatures' too, against its rooms' floors and walls as drawn; town_sides_smoke runs it over every town (355 lids).
  No lid ends short of its rooms or reaches past an eave's width, in the window or in a miniature (a miniature stretched
  to fill its footprint stretches its eaves with its walls). What the user's eye may take for an offset close in: the
  lids of the houses round the character fade out below zoom 60 (MapRoof.CLOSE_ZOOM), so a cell shared by two hand-placed
  rooms shows one half roofed and the other open. The heights were the fault found: MAPEDIT.14.

### Finished history of: - **FIX.73 Piers, jetties, quays and docks drawn as paved walled yards** (F M · U H · I M · C M) *th

  The reading has it all (rr6, storage/readings/room-reading-run-rr6/out/grey-havens.o.001.jsonl): place kind pier
  (stated), ground planks (stated), landform shore, water beside (the gulf), a dead end, strong wind. Nothing draws it:
  MMapper has no pier flag, the room is CITY, so it gets paving and stone walls. Across the map the readings name 25
  such places (quay 14, pier 4, dock 3, landing 2, jetty 2). Proposal: a room whose reading says pier/jetty/dock (and
  landing on water) is drawn as a plank deck over water, using the bridge deck's pieces (posts, planks, a low rail or
  none), open on its water sides (FIX.69's sea edge), joined to the land only at its exit; a quay is a stone edge with
  the water along one side. Needs the reading's place kind and ground applied (Y section, Map Analysis) and the deck
  look in the room's drawing (Map Editing); agree the split. Both ways.

  (1) MapPresentation.wharf(): the 12 quays of planks (1660, 1661, 1662, 1664, 1721, 1723, 1724, 1726, 1727, 110637,
  95764, 119659) get planks over the whole floor (WharfFloor, the boards along the first water side) and along each open
  water side (8 of them have one or more) a timber face, pilings in the water, an edge board a little out over it and
  mooring posts (WharfEdge_<side>); the 5 stone quays keep QuayEdge. (2) waterfront_deck() takes rooms of water under the
  sky: 17143, 113467, 105885 and 118302 are decks over their water (18 decks in all); terrain unchanged; walked as a
  bridge's deck over a river is (Walker.room_water() "", no wading or swimming on the deck), their water laid under it by
  waterfront_drop() (0.6 under the deck at 118302, where the river beside lies at its floor: a step may show at the
  cell's sides); a boat named there lies on the water across a side. readings_place.py now writes `deck` logs (the
  ground logs, or the words of a log dock / a deck built from logs) and `ruined` (ruined, rotten, crumbled, tilted,
  disused...): 105885 and 105294 "pier_log_ruined" (logs, some gone, sunk, tilted, ragged ends, blackened, pilings
  gone or leaning), 13144 "pier_ruined" (boards gone, tilted, sunk, broken short). (3) inside_landing(): 4015 a stone
  coping with bollards east, 11653 north and 110036 south a plank stage with a short pier on posts, over a band of still
  dark water inside along the side their way into the water leads through (InsideLanding_<side>; in Tharbad's
  miniature too); walls kept; InstanceSurround seeds no sea and SeaLevel counts no front for a waterfront not under the

### Finished history of: - **FIX.71 Atop the City Wall (1710) drawn as a lone walled box on bare land, not on top of the city

  **The town under it, done 2026-10-04 (branch fix71-upper-storey; headless, the look unseen)**: counted with
  tools/upper_storeys_report.gd (a room not under rock with a CITY or ROAD street under the open sky on the storey
  below within 2 cells): 123 such rooms in 12 instances (Rivendell 51, Ost-in-Edhil 15, Valinor 15, Lorien 13,
  Fornost 10, Minas Brethil 7, On a Great Talan 4, the Last Bridge Fortress 3, the Grey Havens 2, three others 1
  each), 0 drawn with their town before, 123 after. Cause: map_window.gd refresh() switched frame at every storey and
  window_rooms() held one storey. Now a storey of an instance that stands over its town (Storeys.over_town(), on
  down: town_base()) is kept under the town's storey (MapWindow.key_storey()), and the window draws every storey from
  the town's up to the body's; a room under rock on such a storey, and every cave level, draws its storey alone as

### Finished item: - **FIX.72 The room panel names the place a room is drawn in, for the developer** (F H · U M · I L ·

- **FIX.72 The room panel names the place a room is drawn in, for the developer** (F H · U M · I L · C S) *the user,
  2026-10-04*: "may be add instance name in the room info for developer". The panel shows "Type Instance" and "In The
  Grey Havens"; add the space's id and kind (patch/house/stack..., miniature or portal, rule or hand) and the storey,
  in the editor/developer view only (play mode gets no new text).
  **Built 2026-10-04** (CHANGELOG): the developer's place column gains "Space  house:mume:14405000 · miniature · hand ·
  storey 0, +1 in it" (GeometryEditor.space_words()): the id, what it is drawn as, a hand entry or the rules, the
  storey and the storey in the space. The column stands only with the Developer menu on.

### Finished history of: - **FIX.67 Bree: the Westhill block two cells south, An Old Garden and its house squeezed into Westh

  - make An Old Garden (120170, 240,-104) and A Cluttered House south of it (120171, 240,-105) one miniature and place
    it in Westhill Way's cell (117674, 240,-103), entered from its south side;
  - move the whole northern block (117667 and everything joined north of it, 117674 with it) two cells south, so
    117667 meets 117666 and the two parts of the city join without a gap.
  This is the "Westhill would land on Hill Road" case the towns pass left open (FIX.52's open questions): with the garden
  and house squeezed into 117674 the cells free up. Hand data (tools/place_by_hand/bree.json); check headless that every
  exit of the moved block still meets and nothing overlaps. Both ways (the user): note what rule left the gap.

### Finished history of: - **FIX.66 A gap and a stray wall beside The King's Road by the Palisade where there is no exit** (F

  **Hand data done 2026-10-04** with the 2.1b redo (d5fc76b5): the cell east of the King's Road by the Palisade (216,-6)
  is now the Overgrown Garden's miniature (west half) and the Arcade of Shops (east half); the alley's strips are gone.
  tools/town_strips.gd (new, headless) samples every cell of a frame 16 x 16 against the rooms' rectangles and the
  footprints: Fornost 0 cells partly covered (9 before: the long alley's halves of 220..221,-6..-2 and the library's),
  Bree 0, the Grey Havens 0; no two rectangles overlap but the rules' "small buildings" drawn inside their rooms.

### Finished history of: - **FIX.64 A town's instance drawn from outside as a bare wall with a door** (F H · U M · I M · C S)

  **Done as hand data 2026-10-04** (tools/place_by_hand/fornost.json, tools/place_by_hand/town_icons.json): A Long
  Hallway (patch:mume:1621419) has the `house` icon (nine rooms of one house on one storey, so not a tower; MapLayout
  has no keep icon); inside it the kitchen's wing moved two rows south so the Kitchen stands on the hallway (jump
  102530 → 102531, 3 cells, closed: every exit inside meets), the Training Room in the north half of its cell, the
  Meditation Chamber and Graug's Armoury in its south quarters. The ten door-look town spaces checked against their
  words: `house` for The Circular Temple (Fornost, a temple building), A Modest Temple and Columbia's Condo (Rivendell,
  two storeys each, so house rather than tower) and A Long Hallway; kept: In an Ancient Crypt, Burial Crypt, The
  Barrow-downs' catacombs (crypts), Overgrown Valley (a valley), The Tube (Tharbad's sewers, no building in its words);
  Osse's Temple no longer carries the door look (its hand stack in the Grey Havens). Unseen: no picture.

    **Built 2026-10-04 (rule only; found not accepted)**: SpaceRules.kind_of() / building_icon() (src/world/space_rules.gd),
    the words in RuleSettings.building_look_names (`words.building_look`): a space the kinds draw as its door, more than
    half its rooms roofed and a temple by its words or named a house, hall, hallway, temple, chapel, condo, inn (its
    name, its entrance's, a room's), is a `house`, a `tower` with three storeys or more; barrows keep the door. The found
    run (steps 1-4) proposes 12 icon changes, nothing else: door → house for Hidden Valley, Hidden Orkish Outpost, The
    Circular Temple, A Modest Temple, A Dark Forest Chapel, Osse's Temple, Columbia's Condo, Temple Ruins, Rivendell's
    keep, A Long Hallway; door → tower for Living Room (keep:mume:10489673) and A Holy Chapel. It agrees with every hand
    icon of FIX.64 (the four houses; the crypts, Overgrown Valley and The Tube keep the door). For the Coordinator and the
    user to accept or not.

### Finished item: - **FIX.62 Rooms round the Dense Grove of Trees (110643) not drawn** (F H · U H · I M · C S) *the us

- **FIX.62 Rooms round the Dense Grove of Trees (110643) not drawn** (F H · U H · I M · C S) *the user, screenshot
  2026-10-04*. Standing in Dense Grove of Trees (110643, BRUSH, 54,-92, east of the Grey Havens; exits north 110642
  Scattered Trees, east 110647 Tended Field, west 110644 Low Hill, up 110653 Treetop Enclave), only the player's own
  cell is drawn (a few trees); the rooms round it are bare land with loose patches of ground cover, and cut-off
  squares of ground and river show further north. Find headless why its neighbours are not built (window, frame,
  a space they belong to, Discovery mode) before changing anything.
  Fixed 2026-10-04 (CHANGELOG): not the window, a frame, a space or Discovery mode (headless every room round it is
  built, on main and on the code of that night, by a relocation and by the user's own walk); the rooms waited, at rest,
  for plans from the worker pool's low-priority threads, which the engine's pipeline compiles share. A room the window
  draws is now finished on the main thread once the plans' batch is out 1.5 s (MapWindow.PLAN_STALL_MSEC);
  tests/plans_late_smoke.gd. Unseen in a window.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX62-110643-before.png): the grove and the rooms round it are drawn. The
  Treetop Enclave beside it is FIX.111.

### Finished history of: - **FIX.63 The Narrow Stone Bridge (110559) belongs outside the Grey Havens instance, over the river

  **Done 2026-10-08 (branch havens; hand data tools/place_by_hand/lhun_village_bridge.json), seen off screen.** The
  village is the rule instance compact:110714 (found.json; footprint 52,-88); the world cell one east of it, 53,-88,
  holds Beneath a Stone Bridge (110702, RAPIDS: "Stretching overhead, a well-crafted stone bridge crosses the span")
  and Field above a River (110558) stands at 54,-88. Two hand lines: `remove` of 110559 on the instance (with
  `display: portal`, since with eight rooms the size rule would otherwise draw the village as a miniature in place)
  and the bridge's position in the world at 53,-88. The rule's own search then puts the river under the bridge (the
  hand-stood bridge case of LayoutLand.rivers_under(), as the Bridge over the Water). Both ways: the river's trough
  under a bridge (MapLayout.settle_surface(), RIVER_DIP) took the Estuary and three rooms of the gulf 0.4 to 1.1 under
  the sea round them; now a room of the sea (its words, its land at the sea's level) is not dipped and nothing is
  dipped under it. That also holds for the Flimsy Bridge (116112) over the Lhun north of Harlond: the Lhun's rooms the
  user listed as open sea (104390-104392) and The Gulf of Lhun (104376) lay 0.4 to 1.1 under the gulf and now lie at
  its level (-0.61), the deck 1.5 higher, its banks (Worn Trail 245, 247) 0.7. Pictures: /home/aza/mume/captures-2026-10-08/havens/FIX63-110559-before.png
  (in the instance, no river), FIX63-110559-wide-after.png and -from-north-after.png (a stone arch over the rapids
  between the village's house and the field), FIX63-116112-before/-after.png. tests/havens_block_smoke.gd.

### Finished history of: - **FIX.59 Armazac's house and the Crystal Chamber, Grey Havens (Forlond)** (F H · U H · I M · C S) 

  - **Armazac's: the jump over 21,-76.** Armazac's Entrance (1761, 22,-76) goes west to the Laboratory (1762), which
    MMapper puts at 20,-76, jumping the empty cell 21,-76; Armazac's Home Sweet Home (1777, 20,-77) is south of the
    Laboratory. The user: move the Laboratory one cell east into 21,-76, and Armazac's Home one cell east into
    21,-77, where A Luxurious Pipeweed Lounge (1776, north of A Grand Foyer 1763) takes half the cell and Armazac's
    Home the other half. (On this map north is +y.) Check headless that 1761 west, 1762 south and 1763 north still
    join.

### Finished history of: - **FIX.58 The Grey Havens' other side (Forlond): the same fixes** (F H · U H · I M · C S-M) *the us

  - **One cell for the Fishing Yard (1739), the Stable Yard (104482) and the Stables (104483).** Lhun Street
    (104481, 25,-80) goes east to the Stable Yard, which goes south to the Stables, but MMapper draws them at 29,-82
    and 29,-83; the cell east of Lhun Street (26,-80) holds the Fishing Yard, entered from the Fish Quay (1723) on
    its east. Squeeze all three into 26,-80: the Fishing Yard on the quay's side, the Stable Yard with the Stables
    south of it on the street's side. A hand entry, as FIX.49.
    **Done 2026-10-03 (P1)**: the Fishing Yard the east half of 26,-80, the Stable Yard its north-west and the
    Stables its south-west quarter (hand positions and sizes); 104481 east, 104482 south and 1723 west all meet.

  - **Gildor's Weapons and Armour (1741) needs a roof**, as many others: CITY with no sun flag (FIX.50).
    **Done 2026-10-03** (FIX.50's town roofs): roofed and indoors by its hand entry; so are the Lighthouse (1733) and
    its lantern room (1781).

    **Found and copied 2026-10-03 (P1)**: it is the rule house house:mume:11548067 (anchor Fountain Court 1756), a
    miniature in place at 1 whose local layout stacks the reception over the inn; realised into the instance, the
    reception is a storey of the house (lifted 4.6), drawn with the street. FIX.52's stacks are hand entries of that
    shape. Forlond's Lighthouse (1733) now stacks its top over it (stack:map:1733); its walls and Gildor's roof are
    left to FIX.57 and FIX.50.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX58-104481-before.png): the Stable Yard and the Stables in the west quarters of 26,-80; tests/havens_block_smoke.gd holds the places.

### Finished history of: - **FIX.57 Every town closed in by walls; the Grey Havens lighthouse (1648) open on two sides** (F M

  - **1648 itself** is the tower's inside: draw the room as the lighthouse (round stone walls, roofed), not a yard
    beside a tower model; it is CITY with no sun flag, so FIX.50 roofs it, and the tower model should be its shell.
    **The roof done 2026-10-03** (FIX.50's town roofs): 1648 is a roofed building, indoors; the round walls and the
    tower model as its shell are still open.

  **Walls, 2026-10-03** (P3, headless): the sides between town rooms are closed (FIX.54's fix). Town sides with
  nobody across and no exit already resolve to stone everywhere but 2 in Moria, so the per-side closing is there;
  the per-town outline wall is still open. 1648 itself, in its tower's frame (tower:mume:7638052, a portal anchored
  at 1647), has stone walls on all four sides, built and shown. What the user saw is most likely the patch frame's
  cell 35,-88: the tower's footprint, paved ground with the tower model, which no room walls (its west, north and east
  face empty cells). That needs the first bullet (1648 as the tower's inside, the model its shell, or drawn in place by
  a hand entry in spaces.json) and a picture to confirm; not done.

  **The lighthouses as towers (the user, 2026-10-04):** "Why is the lighthouse not a tower anymore? 1648" and "1733 is
  also a light house. Could be a nice tower". found.json still holds the rule tower tower:mume:7638052 for Harlond's
  1648/1705/1706, but the Grey Havens hand pass (P1) drew it as a miniature in place (a stack), so the tower model went;
  Forlond's 1733/1781 is the hand stack stack:fp:7e1f4d891af7. Both should be drawn as real lighthouse towers: a round
  stone tower whose storeys are the rooms (base, top with the light), standing on its jetty; not a walled yard.
  Cause confirmed (Tools, 2026-10-04): a full-size hand stack miniature draws rooms, not a tower model, so the hand
  stacks for 1648 (and 1733) replaced the rule tower's model. Map Editing: drop those stacks and draw both as towers
  (the rule tower tower:mume:7638052 with its tower model for Harlond; a matching tower entry for Forlond's 1733/1781),
  standing on their jetties. The Post Office's roof is fixed by Tools' roof slab under open rooms (d38a7198).

  **The towering hedge and the gates' leaves, 2026-10-08 (the coordinator's second pass).** A hedge that is a town's
  edge by its area's word is the towering one (RoomHedges.TOWERING, set by RoomSides.build_side() from
  MapPresentation.boundary()'s `town_edge`, so both rooms' copies agree): a hedgerow from corner to corner 4.3 to 5.6
  high (a wall is 4.15), of the tall shrubs only, its line wandering as every hedgerow's; the country's hedges are as
  they were. A door's leaf by a hand's word: a room's `door_leaves` {side: a door's name as MUME would give it}
  (OverlaySchema; MapPresentation.leaf_name(), read from either room, in the name's place where the leaf is chosen),
  so the models worker's leaves by a door's name (WallKitRule `named_leaves`, on origin/models) take it with no second
  mechanism. Stated in data/overlays/readings.json: the West Gate "woodengate", the East Gate "irongate". Both still
  hang the kit's wooden leaf: neither model is on main, and the two gates' sides wear no wall kit, whose named leaves
  are the only ones read by name there; wiring them is one line in each once the models are in.
  **Hung, 2026-10-08 (the models branch at 03cf3214 merged into walls):** the East Gate's side wears the mannish
  kit's arch (the region's place kit) and its iron pair by the stated name "irongate" (RoomDoors.leaf_name() reads
  the hand's name first); the West Gate hangs the timber gate's wooden pair, which is no kit's: a gate in a wall of
  the timber look (WallKitRule.LOOK_LEAVES, RoomDoors.look_leaf()). Seen off screen from outside both gates
  (BREE-EDGE-*-gate-leaf-from-outside.png). The wooden pair is fitted down to 0.92: the built timber doorway
  (WallPieces) is 2.70 wide, the pair was made for the timber kit's 2.92.

### Finished item: - **FIX.56 The Inner Room (1702) far from the Spicy Swordfish House (1701), Grey Havens** (F H · U H

- **FIX.56 The Inner Room (1702) far from the Spicy Swordfish House (1701), Grey Havens** (F H · U H · I M · C S)
  *the user, 2026-10-03: squeeze it in next to its parent*. 1701 (41,-83) goes south to 1702, its only room beyond,
  but MMapper puts 1702 at 38,-81, three cells west and two south. The cell south of 1701 is Faldor's Fine Weapons
  (1676), so there is no free cell: squeeze the Inner Room into 1701's own cell on its south side, as a miniature
  behind the house's south wall. A hand entry in the shipped layers that wins over the Grey Havens' `displaced`
  patch, as FIX.49, FIX.53 and FIX.55. Check headless that 1701 south joins 1702.
  **Done 2026-10-03 (P1)**: the house keeps the north half of its cell, the Inner Room the south half (hand positions
  and sizes in the instance); 1701 south joins 1702, 1701 west still joins the Fish Market.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX56-1701-before.png): the house north, the Inner Room south, one cell; tests/havens_block_smoke.gd holds the places.

### Finished item: - **FIX.55 The jump from Main Road (1632) to the Guard's Mess Hall (1692), Grey Havens** (F H · U H 

- **FIX.55 The jump from Main Road (1632) to the Guard's Mess Hall (1692), Grey Havens** (F H · U H · I M · C S) *the
  user, 2026-10-03*. 1632 (44,-89) goes south to 1692, but MMapper puts the hall two cells south (44,-91), with the
  Guard's Quarters (1693, 43,-91) west of it, so the way south jumps over the empty cell 44,-90. The user: squeeze the
  two rooms into that one free cell directly south of 1632, as a miniature (hall on the east, quarters on the west,
  the way in at its north edge facing the road). A hand entry in the shipped layers that wins over the Grey Havens'
  `displaced` patch, as FIX.49 and FIX.53. Check headless that 1632 south joins 1692 and 1692 west joins 1693.
  **Done 2026-10-03 (P1)**: the hall the east and the quarters the west half of 44,-90 (hand positions and sizes); both
  joins checked headless.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX55-1632-before.png): both rooms in the halves of the cell south of the road; tests/havens_block_smoke.gd holds the places.

### Finished history of: - **FIX.52 Rooms up in a town stand beside their room instead of over it** (F H · U H · I M · C M) *

  **The Grey Havens first, as one batch** (the user, 2026-10-03, naming the Acolytes' Sanctuary 17877, the Map Room
  1749 and On Top of the City Wall 1750 west of it, and every other "up and down in the city", with the Fishnet
  Reception 1768 as the look to match, FIX.58). Counted over the rooms of the Grey Havens' `displaced` patch (which
  catches the rooms with no area too), 24 ways up end off the lower room's column: 1608→1709, 1611→1710, 1642→1703,
  1648→1705, 1649→1704, 1672→1675, 1706→1648 (and 1648→1706 down), 1733→1781, 1736→17876, 1748→1749, 1751→1750,
  1765→17836, 1773→17877, 1803→1804, 1806→1807, 17870→1649, 95615→1840 and 95624→1843 (the Aftdecks: ships, check
  before moving), 101437→101439, 101440→101441 (FIX.49), 101443→101444, 108329→108332 (FIX.53), 115631→115632,
  119497→1768 (already drawn right: leave it, learn from it).
  **The Grey Havens batch done 2026-10-03 (P1, CHANGELOG "The Grey Havens placed by hand")**, the map-wide pass left
  (docs/tasks/town-placement/DESIGN.md; tools/place_by_hand.py with a spec per batch). Finding: most of these upper
  rooms already stood at x,y storey 1 of the instance, but a storey of an instance is drawn only with the body on it;
  the Fishnet Reception is instead a storey of a house in place. So each lower room with its rooms up and down is now a
  hand `stack:*` miniature in place (13), the street rooms 1608, 1611 and 1642 included and drawn unchanged; the rules'
  way-entered spaces of 17876, 17877 and 101439 rejected; the Harlond lighthouse's rule tower a miniature in place.

  **The other towns done 2026-10-04 (the map-wide towns pass, specs tools/place_by_hand/rivendell.json, fornost,
  tharbad, blue_mountains, bree, lorien, angmar, outside_towns)**: stacks, squeezes, shifts, two instances (Minas
  Brethil, Arnor Park) and Hummock Lane's quarter shifted a cell; see the branch's commit bodies.

### Finished item: - **FIX.49 The Dusty Hall (101440) with its Tower Workshop (101441), and the Guard Post (119420), st

- **FIX.49 The Dusty Hall (101440) with its Tower Workshop (101441), and the Guard Post (119420), stand off the Grey Havens' grid** (F H · U H · I M ·
  C S) *the user, 2026-10-03*. The hall is entered by a rusty door east of Small Cobblestone Street (1637, at 45,-85),
  yet MMapper puts it at 47,-80 and the workshop above it at 48,-80, away from the street. The user: move it into the
  city's grid and squeeze it into its entrance room, i.e. a miniature (hall plus the tower storey above) inside
  1637's cell on its east side, behind the door, drawn in place at the scale that fits. Do it as a hand entry in the
  shipped overlay layers, not a new rule. Check how it relates to the Grey Havens' `displaced` patch in
  `data/overlays/found.json` (anchor 1122, which lists both rooms) so the hand entry wins. Check headless that the
  door and the way up still join.
  **Same for the Guard Post (119420)**, *the user, 2026-10-03*: the "small barracks" west of Rampart Road (1608, at
  47,-85), the street's only way into it, yet MMapper puts it at 48,-84, east and one south of the street. The cell
  west of 1608 is the Bakery (1638, FIX.50), so there is no free cell: squeeze it into 1608's own cell on its west
  side, as one hand entry beside the Dusty Hall's. (Checked: the Grey Havens' other small places in the patch,
  119419, 119421 and 119422, sit next to their entrance rooms already.)
  **Done 2026-10-03 (P1)**: stack:map:1637 holds the street, the Dusty Hall in its cell's east half and the Tower
  Workshop over the hall; stack:map:1608 the road, the Guard Post in its west half and the Observation Post over the
  road (hand positions and sizes in those stacks' frames). The door, the way up and every street exit checked headless.
  **Redo, 2026-10-04** *the user*: the Guard Post (119420), the Bakery (1638), the Dusty Hall (101440) and its Tower
  Workshop (101441) all share exactly one cell, the Bakery's (46,-85): hall north-west (entered from 1637), Guard Post
  north-east (from 1608), Bakery the south half (from 1629); Small Cobblestone Street and Rampart Road stay plain
  streets with their whole cells.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX49-1638-before.png): the Bakery in the south half of 46,-85, the hall and the Guard Post in its north quarters; tests/havens_block_smoke.gd holds the places.

### Finished history of: - **FIX.48 Wooden furniture scattered where nothing calls for it** (F H · U H · I M · C S) *the user

  **Found 2026-10-04 (readings session, headless probe; storage/readings/fix48/):** the two dark plank "tables" in
  Felak-Azan (#119445) are not furniture but two street *frontage* buildings: the town pack's animal-breeding hovel
  (HAMLET fallback, TownKit.frontage_for()) scaled 2x, put on two closed sides by MapRoomView.build_town() because the
  room is CITY, not indoor, and its description's "new Dwarven Homes" matches MapPresentation.BUILDINGS through
  many_buildings() (map_room_view.gd:283). **Fixed by Y.3 (branch readings-Y3):** indoor() now follows an underground
  sky, so the 131 CITY rooms the rule puts under rock (Moria, the Blue Mountains, Ost-in-Edhil) are indoor and get no
  frontage; Felak-Azan among them. The random furniture sources stay off (TownKit.INDOOR_PROPS empty since FIX.23,

### Finished history of: - **FIX.36 Culling and cliffs in the NOC area are not quite good** (F H · U H · I M · C M) *the user

  **(2) done 2026-10-04** (R.3 P1b, branch soil-land): the land shader draws land dropping 8-12 or more across a texel
  as a rock face (`rock_face()`, `face_rock()`: rock and high_rock in patches, strata, cracks), its top line wandering
  over the crest and down into it; the drop kept. Unseen: needs the user's eye (nothing was rendered). (1) and (3)
  wait for P2 and P3.
  **(3) done 2026-10-05** (R.3, branch soil-r3tail): see R.3; cave:mume:2547805's ground 8.90 over the land -> 0.19,
  its 25 step down to patch:mume:15758418 eased. Unseen (nothing rendered).
  **(1) done 2026-10-05** (R.3 P2, branch soil-p2). The rule, from the layout (ReliefScale.lone()): a mild miniature
  with another across any of its four sides on its storey is in a group; one with none is lone. A group takes the cliff
  look against the rooms below it: its ground is one cell at the land's scale (RoomFacts.land_cell()), so
  GroundEdges.cliff_room() accepts it, and its faces stand at land scale in its Ground. A lone one stands on no face of
  its own: its ground runs on into the rooms beside it as a slope (MapElevation.squeezed()), but where a ledge or a way
  up or down climbs between them or beside a level floor. adra.xml: 99 in groups, 28 lone (11 slab faces gone, 4 kept for
  climbs). Unseen (nothing rendered).

### Finished item: - **FIX.39 A strange empty opening in the floor of Huor's Guild of Warriors, Fornost** (F H · U H · 

- **FIX.39 A strange empty opening in the floor of Huor's Guild of Warriors, Fornost** (F H · U H · I M · C S) *the
  user, live test 2026-10-03, screenshot*: in The Guild of Warriors (#3898, mume 2111468, Type Instance, exits North
  Up) about half the floor in front of the camera is a flat, dark grey, untextured area, with the paving ending in a
  straight diagonal edge: a hole or a missing floor piece, not a lit floor. Nothing stands in it. Check the instance's
  floor (the room's cell, the Up exit's stair or opening, the floor's cut for a way down) there. The same view shows
  a door bar "west · massiveoakdoor" while the room lists only North and Up.
  **The door part fixed 2026-10-03** (CHANGELOG): MUME listed that map-hidden door shut, and Discovery mode now counts
  it as found, so the panel names it. **The floor fixed 2026-10-03** (CHANGELOG, pictures in fixes/): the floor was
  cut for the undiscovered miniature behind the hidden west door; it is cut only under its drawn rooms now.

### Finished item: - **FIX.40 Practising past the level's limit says "failed" with no reason** (F H · U M · I S · C S) 

- **FIX.40 Practising past the level's limit says "failed" with no reason** (F H · U M · I S · C S) *the user, live
  test 2026-10-03 (the second session)*: practising a skill already at the most the current level allows shows that
  the practice failed, without MUME's message, and that is not true: MUME answered (its "you reached your current
  limit"-style line), it did not fail. The practice window should show MUME's own reply as the outcome. Check what
  MUME sends there (the second session's capture, still to be copied; the not-yet-merged FIX.32 guild window) and
  MMapper's g_practised / g_practiseRefused (src/parser/TradeLines.cpp), which know only the success line and "You
  have to stand", so this reply is likely read as neither and taken for a failure.
  **Fixed 2026-10-03 in MMapper 19dec1cf**: MUME's line is "You need to be more experienced before practicing this
  skill further." (all-2026-10-03-134913.log:1479, 1485); it was read by nobody, so the operation ended "failed: no
  reply". It is now a refusal: Guild.Practised carries it as `refused` and the guild window shows it.

### Finished history of: - **FIX.45 Sunk in water up to the head in a creek** (F H · U H · I M · C S) *the user, live test 20

  Gravel-bedded Creek (#5939) the character stood in the water up to the head. Swimming is decided per room from its
  terrain, while a lone creek's or pool's water is painted only as a narrow channel or pool through a cell of bank, so
  the swimmer was lowered into the floor wherever it stood; and EntityView.SWIM_DEPTH was tuned as shares of height on
  the wrong proportions (the head's bone is at 0.99 of the height on the Standout 7 bodies, the head the top 0.7).

### Finished history of: - **FIX.46 A dark gap between A Road up a Mountain's ground and the cliff under it** (F H · U H · I 

  between the ground's edge and the cliff below. A scaled room's sides are built a piece at a time
  (RoomSides.build_segments()), each piece at the room's scale up as well; LocalSpaceRoot.unstretch_by() undid x and z
  only, and the lip along the floor's edge (FaceLip) was not land-scaled at all, so the faces were 0.75 of the step and
  the open floor sheet, with the land masked out under it, let the background show. The same flaw as CHANGELOG's
  strip at the foot of a face down from a raised mild miniature (misty 8248).

### Finished history of: - **FIX.133 The farm house off the Old Farm Track: a gap in the foyer's walls, a stone arch, the bed

  2026-10-11, branch farm-and-directions** (9f3f901e), by hand (tools/place_by_hand/farm_house.json): S-7's
  house:mume:8414341 rejected (it drew the house at half scale beside the foyer, which it sank 1.5); the house at full
  size in its own cells of the Barnyard instance (the cell west of 117459 is the world's Unkempt Field, so not in the
  world), the Large Bedroom (117472) and the Closet (117473) a storey over the foyer and the living room; the east door
  a plank door in a plain wall (`door_leaves` {"east": "plank"}, RoomSides.plank_door(): no wall kit has a doorway
  without an arch); the way up a wooden flight against the south wall from the words. tests/farm_house_smoke.gd.

### Finished item: - **FIX.134 The Crown of Arnor Inn, Fornost: two rooms split and tiny** *the user, 2026-10-11: "Ok, 

- **FIX.134 The Crown of Arnor Inn, Fornost: two rooms split and tiny** *the user, 2026-10-11: "Ok, how did that
  happen. Just two rooms, why are they so split and so small?"*. **Done 2026-10-11, branch farm-and-directions**
  (272ded51, tools/place_by_hand/fornost_crown.json): S-7's inn house:mume:7690034 (scale 0.25, MMapper's three-cell
  spread) rejected; 3926 and its Dining Hall (102616) in the two halves of the inn's cell (221,-9), the hall east.

### Finished history of: - **FIX.135 Fornost's small houses and nooks at full size** *the user, 2026-10-11, through the coord

  tools/place_by_hand/fornost_houses.json, fornost.json): Olly's Tavern, the Guild of Warriors (two storeys up and
  down), Aratha's Domed Chamber, the Overgrown Garden and the Library, in half and quarter cells where the city's cells
  are taken; arrows unchanged, no overlap.

## From section 2. Getting the map into a proper state

### Finished history of: - **2.1b Fornost: no jumps between its main rooms** (F M · U H · I H · C M) *the user, 2026-10-03 (l

  **Done as hand data 2026-10-04** (tools/place_by_hand/fornost.json into data/overlays/spaces.json, found.json
  accepted again): `geo verify --area=Fornost` jumps 10 → 5 (exit lines 19 → 9), none of them between main rooms now.
  Arassuil's Way (102569) is one long way over the empty 215,-5..-1 from the King's Road by the Palisade (102568) to
  the Ancient Gardens, which moved with it two cells east beside Garden Road; Garden Road (102572) one cell east so
  both Garden Roads and the gardens run cell to cell; Narrow Alley (3918) one long alley 220..221,-6..-3 and Arnor
  Square two rows tall, so the market square, the alley and the square meet; Arnor Lane (104201) runs down over
  221,0..3 to the square; Animal's Court grown a row south onto the Exercise Yard. Squeezed into half cells: the Pile
  of Rubble and Avid's Residence, the City Council's Meeting Room, the Arcade of Shops. Three hand miniatures replace
  rule houses that stood where the streets now run: the library (nook:map:3917, half size, west of the alley), A
  Nice Garden (nook:map:102596, in MMapper's own cells) and the Overgrown Garden (nook:map:102587, the Arcade's west
  half). No claimed-twice or stale lines; local_spaces, big_places and discovery_city_edges fail as on main, the
  same lines (Bree's 117618 steps, the Fornost/Grey Havens/Weathertop/Rivendell counts, the Guild of Warriors'
  inside miniature). Left, not main rooms: the jumps inside three rule houses (3898/3932, 3906/103261, 3926/102616,
  DESIGN.md's S cases), inside Minas Brethil (3764/3769) and the one-way 3987/3988 under the drawbridge.
  Unseen: no picture taken (headless only).

  **Redone 2026-10-04** (tools/place_by_hand/fornost.json): no street room stretched now. The northern section (Guild
  Street's row and everything north of it) moved together four rows south, so Arassuil's Way (215,-5) stands on the
  King's Road by the Palisade and Arnor Square (221,-5) on Narrow Alley; Arnor Lane's block eight rows south, so Arnor
  Lane (221,-4) stands on the square. Narrow Alley is one cell at 220.5,-6, across the line between the Western End of
  Market Square's column and the square's, so it meets both. Squeezed: the cell east of Arassuil's Way holds the Old
  Ruins (west half), the Pile of Rubble and Avid's Residence (east quarters); Staub's Home and the Abandoned Building
  halve their cell, as do the House of Merchants and A Savoury Tavern, Ticar's Home's house and the Post Office and
  Bakery under it, A Domed Chamber's and The Foyer's houses, the Great Hall's house and A Nice Garden (two half rows);
  The End of Arnor Lane keeps the north half of its cell, the Ornate Entrance Hall, A Stone Hall and Astroc's Bedroom
  the south half. The library's miniature keeps its footprint, the Overgrown Garden's is now one cell's west half.

### Finished history of: - **2.13 The filler** (F H after sections 1-2 · U M · I H · C L). Paused until the geometry is

    Built: the rule `ForestBand` (src/map/forest_band.gd: seeds, the vote, the wandering keep curve, the pieces), the
    window node `MapFiller` (src/world/map_filler.gd: MultiMesh per kind per 8x8-cell chunk, caps and tiers by the
    Graphics small-prop detail, visibility ranges, shadows only within 2 cells of the player on the far tier), a
    `filler` block per region in data/overlays/regions.json, forest ground under the band (SettledLand.set_forest()),
    Discovery (the band grows only from entered seeds). The skirt is retired outright: only the dark wood (Mirkwood,
    Dol Guldur) ever had it, and both have the band, so no wood was left bare. Census within 3 cells as built: Mirkwood
    1,777, Fangorn 395, Lorien 316, the Trollshaws 137, the Old Forest 216 (the note's 1,610/327/294/170/86 sat every
    room on MMapper's grid; the band sits world rooms where the layout draws them, a local space's on the grid, so the
    Old Forest, all behind its portal, has a band). Test: tests/forest_filler_smoke.gd.

### Finished history of: - **2.14 Most indoor places as local spaces of one cell** (F M · U M · I H · C L) *user*. Your idea

  automatically on 2026-09-26: caves, mines and warrens are drawn as their mouth, one-room caves at a
  dead end are caves, one-room buildings drawn away from their street are houses, and a small building
  with no room beyond its door is a miniature inside its anchor room. Also done: a hilltop, a flet, a
  tree-top or a pit reached only by a way up or down from one room of open ground (a perch, 28 on
  the map) is squeezed into its foot's cell with it and walked in place, the world drawn round it.

### Finished history of: - **2.22 Hand positions absolute, found.json a frozen base layout, stable ids on both paths** (F M ·

  **Left (2026-10-04):** the found tool's migration guard (`found run`: "the stored form, read back and bound, gives the
  rules' spaces as they are") reports 3 differences (fit answers, fingerprint, moved) once a hand rejects rule spaces,
  as the reds branch did for Rivendell's 35-room keep:fp:ffacb36f039b and house:mume:7782146 so the user's hand rooms
  win. The load paths agree (found_equivalence ok). The guard should treat hand-rejected rule spaces as expected, not
  as differences.

### Finished item: - **2.23 From the user's answers of 2026-10-04, after 2.22**: the three honest outdoor single rooms 

- **2.23 From the user's answers of 2026-10-04, after 2.22**: the three honest outdoor single rooms up/down are stacked
  over or under their room (2202 At the Base of a Large Tree / 2201 Below the Tree, 108299 A Sand Pit / 108326 Dense
  Bushes behind a House, 111885 Hilly Forests / 111965 Dark Valley in the Hills); Valinor's Tol Eressea Wharf Reception
  (115632), whose column over its inn is taken by the Court of Chimes: move one whole storey (layer) up or down to free
  the column, the user's suggestion.
  - Done 2026-10-04 (hand data, tools/place_by_hand/valinor.json and outside_towns.json): the Tol Eressea quay's upper
    storey (the Court of Chimes, the Arch, the Top of the Winding Stairs, the Coastal Path to the Eastern Promontory)
    and Under the Great Tower moved one storey up in patch:mume:6007578, so the Reception, storey 1 of the inn's
    miniature, has the column over the inn to itself. Moving the inn and the Reception down instead would have taken
    the inn off the quay its door opens on; the cost of this choice is that the Winding Stairs (1803 up to 1804) now
    climb two storeys. Below the Tree and the Dark Valley stay stacked. Dense Bushes behind a House is not over the Sand
    Pit any more: the pit's way up is a one-way climb and the bushes' only way, west, leads back into the pit, so it
    stands in the free cell east of the pit (63,-82), before the wooden buildings the pit's words put there (its
    stack taken out).

  The user accepted the Winding Stairs (1803 to 1804) climbing two storeys: "OK, a tall stair fits" (2026-10-04).

## From section 3. Props, doors and containers

### Finished history of: - **3.1 Doors by name** (F H · U M · I H · C M). docs/room-content-survey.md "Doors and exits"

  Vertical ways already read door names. Horizontal doors now do (2026-09-26 and 2026-09-30,
  `MapPresentation.door_family()`): a name of growth stands in hedge with a clump of it for a leaf,
  one of rock in rock with a boulder (`hang_clump_leaf()`), both without a frame; a wall, a panel or a
  board is a slab of the wall that turns (`hang_slab_leaf()`), a bookcase, a barrel or a coffin that
  thing on such a slab (`hang_furniture_leaf()`), a tapestry, a curtain or a web a hanging lifted
  about its top (`hang_cloth_leaf()`), and a way up or down under roots, a boulder, a sarcophagus or
  a carpet has that for its lid (`hang_lid()`); a stonedoor or an irongate is built. The study
  of adra.xml's doors: 2,856 doors, 1,784 of them secret, 1,186 of those named, with 598 different
  names. By family, 332 are growth (branches 17, roots 17, bushes 15, trunk 11, bush 9, vegetation 8,
  tangle 8...; 173 between two rooms of open ground), 354 rock (boulder 28, crack 20, rock 20, slab
  18, rubble 15, rocks 13...; 162 under rock or indoors), and 500 built (trapdoor 23, wall 21, hatch
  20, hole 9, stonedoor 8, door 7, panel 7, plank 6, board 5, tapestry 5, curtain 4, shelf 4...).

## From section 8. Combat handling and UI

### Finished item: - **8.4 A target frame** (F H · U L · I M · C S) showing the opponent, their condition tier and

- **8.4 A target frame** (F H · U L · I M · C S) showing the opponent, their condition tier and
  the buffer. Done: it is the fight line (`src/hud/target_bar.gd`, built for 11.7, 8.5 and 8.7): the target's name
  and target word, its health bar with MUME's condition word, the buffer pill ("→ Name word"), and it shows for a
  figure picked out of a fight too (then without a condition, which MUME gives of the opponent only).

### Finished history of: - **8.13 A smart action panel: the right action, now** (F H · U H · I H · C M) *user asked, 2026-10-

  - **Steps 3 and 2c, built 2026-10-01** (`docs/action-rules.md`, "As built, steps 3 and 2c"): MMapper's
    `MMapper.Char.Refused` is learnt by its action and reason (`ActionModel.refused_event()`), the terminal's text
    staying as the fallback and one sentence counted once; `MMapper.Room.Door` keeps a door locked, iced, blocked,
    broken or molten until the package says otherwise (after typed commands too) and gives the names MUME printed;
    the place actions follow it ("Melt the ice" while iced). The noride warning: `MMapper.Map.Position`'s `ridable`
    and `exits.*.ridable` are facts; riding beside a room that takes no mounts the panel offers "Dismount · no
    riding east" (`lead`), a step that way is sent and the reason line says "No riding there: dismount first", and
    MUME's own refusal teaches a way the map did not flag. The mood, alertness and wimpy pills and the mode letters
    ask the model before they send, and a Refused event ends their wait. Tests: `refused_events_smoke`,
    `noride_warning_smoke` (fast). So steps 0 to 6 are done.

## From section 9. Bindings and general UI

### Finished history of: - **9.12 The HUD after the user's UX answers of 2026-10-02** (docs/ux-design.md 8-10, docs/room-card

  - the status line across the bottom: switches (Ride, Climb, Swim, Sneak, Hidden) by colour, the effects strip in
    the middle (lasting spells as switches, a click casts again; every trouble at the right end), OB DB PB Mood Cast
    Alert at the right (7245b70e, 22745ac1);
  - the quick actions as three cells under the minimap, on by default (a8955076);
  - the room card with a row per figure and thing (fb32fa3c) and the thing card beside the subject (d99e7615);
  - room descriptions left out of the transcript (2ec8a795; 9.10).

## From section 10. Other UIs: dialogs, wizards, communication

### Finished history of: - **10.1 Shops** (F M · U L · I M · C M) *user asked, 2026-09-29*. Start at `docs/dialogs-handover.m

    (`MMapper.Trade.Request`, MMapper d9d627fd); the shop window with MUME's own `list` filters, Buy with a count, Sell
    from the inventory, the keeper's words and a status line; the plate shown on clicking a keeper and the room menu
    entries (ids 400-449); keepers learnt from MUME's answers into the mob database, refusals by race and side (mume3d
    157edea). The pager is MMapper's: it tells the pager from a prompt (which also fixed paged `stat` and inventory
    replies), and answers only its own.

### Finished history of: - **10.2 Guilds** (F M · U L · I M · C M) *user asked, 2026-09-29*. Start at `docs/dialogs-handover.

    the general table elsewhere as `MMapper.Char.Skills`, and each `You took N out of M sessions`) and runs Practise
    ×1, ×5 or to the limit, stopping at used = most, no sessions or a refusal; the guild window with bars, advice and
    a tab per teacher; the plate and menu (ids 450-479).

### Finished history of: - **10.4 The character sheet** (F M · U M · I H · C L) *user asked, 2026-09-29*. The first window la

  2026-09-30 (CHANGELOG; docs/character-panels.md, part 2): **P** (the user's choice, an exception to letters being
  for play) or `Game › Character sheet` opens `src/hud/character_sheet.gd` / `character_sheet_window.gd`, simple
  first, in the inventory's style, with what MUME's `info`, `stat` and `score` state (`MMapper.Char.Stat`, `.Score`,
  `.Burden` and `.Level`, kept in `CharSheet`), "—" for what MUME never stated and a green, yellow or red dot per
  part for how fresh it is. Opening sends nothing; the buttons send with echo (`tests/character_sheet_smoke.gd`).
  Done 2026-10-02: the head of `info`'s sheet, which MMapper's `Char.Score` now carries (sex, race, age, played,
  session, name, title, level, height, weight, perception, alertness, alignment, welcome, war), is read into
  `CharSheet` under the JSON's own names, with `who()`, `progress()`, `senses()`, `alignment()` and `welcome()`
  (absent with an older MMapper; `tests/char_sheet_info_smoke.gd` feeds the live sheet's message); the window

## From section 11. The rest of the commands and important game modes

### Finished history of: - **11.7 Actions: hit, flee, stat, score** (F H · U M · I M · C S) *user asked, 2026-09-29*. Built 2

  one thin, soft band over the bottom window, with the mode letters R C W S bottom left (`mode_letters.gd`, a click
  sends the toggle), the fight line centred (`src/hud/target_bar.gd`: "KP_0: Flee", "F1: Hit", the target's name,
  MUME's word for its health and its state) between placeholder skill and spell buttons (`action_buttons.gd`,
  `data/ui/dummy_skills.json`), a small stats block bottom right (`stats_bar.gd`, see 8.10) with effect bubbles on

### Finished history of: - **11.9 MUME accounts** (F H · U H · I M · C M) *user asked, 2026-09-30*. First pass done 2026-09-3

  "MUME's account menu"): MMapper d997ff38 publishes `MMapper.Account` (`Menu`, `Chars`, `Reply`; spec section 35),
  read from the old powwow recordings (`/home/aza/data/powwow/logs/azazello.mov`, `2vs2_kolbas.mov`,
  `moria.gjurza.mov`); the client's character select (`src/hud/account_screen.gd`) shows at `game` = "menu", sends

## From section 12. Group support

### Finished history of: - **11.10 One start screen: the account menu with a profile per character** (F M · U H · I H · C L) 

  - **Design note written 2026-10-04: docs/start-screen-design.md** (the flow as two windows, remembering the login
    through MMapper's keychain, Log off). Found: the client taking the session is what makes MMapper connect to MUME;
    the user's MMapper builds have QtKeychain on.

  - **Built 2026-10-04** (branch start-screen, six commits, CHANGELOG entries in their bodies; MMapper branch
    start-screen-remember 6d0d51a9, not merged): the start window (Log in, Play offline, MMapper looked for by its
    port, Try again; src/hud/start_screen.gd, src/app/start_controller.gd); MMapper.Session.RememberLogin and
    `rememberedAccount` with "Remember me" in the login window; the character select with each character's profile,
    a profile made on first play (with the import from another profile) and Info (FIX.61, MUME's reply shown, not
    parsed); Play offline listing the stored profiles (src/hud/offline_screen.gd); back to the start window after a
    disconnect; Character > Log off… (rent at an inn with the innkeeper's offer, else drop the link or quit, asked

### Finished item: - **11.11 The character sheet takes all of `info`** (F H · U M · I M · C M) *the user, 2026-10-04*: 

- **11.11 The character sheet takes all of `info`** (F H · U M · I M · C M) *the user, 2026-10-04*: the info panel
  (character sheet, 10.x "Done 2026-10-02") shows the rest of what MUME's `info` gives: languages and the other parts
  not yet carried (height, weight, perception, alignment, welcome are read but have no place yet). Parse new parts in
  MMapper (the user's rule: parsing belongs in MMapper), show them in the sheet. Goes with 11.10's Info button.
  **Built 2026-10-04** (MMapper e43fa361 on branch night-1111-info; the client on night-1111-sheet): MMapper reads
  the reply to a bare `change language` (every language and how well it is known, the one spoken starred) as
  MMapper.Char.Languages, and lets it go quietly; the sheet's new Person part shows info's height, weight, senses,
  alignment, welcome and war, and Languages and skills lists the languages (its button sends `change language`).
  Everything else `info` says was carried already.

### Finished history of: - **12.1 Match group members to their figures** (F H · U L · I M · C M). Built 2026-10-01

  (`tests/group_figures_smoke.gd`, `docs/charmies.md` "The figures"):
  - `GroupState.figures()` is the one matching of members and followers to Room.Chars' figures: a player by name,
    a follower by its label, then by name where one creature of the name is here; never a guess between a follower
    and a wild creature of its name (`ambiguous` in the data). The frames' pick and the orders use it.
  - `RoomOccupants.party_places()`: the followers right beside the player on one side, the group's players
    together on the other, in view on the map and from the eyes (off the middle of the view), facing the way the
    player does; sticky, walked, fighters at their fights first; a hand's `spot:group` wins for the group's players.
  - A thin ring marks a figure of the group, a wider gold one the follower orders go to; a click on a follower's
    figure is a click on its line, on a member's figure a click on their frame.

### Finished history of: - **12.3 Friends in a fight** (F H · U L · I M · C M), from powwow #11-#12. Built 2026-10-01

  - tinted blows: a blow by one of the group in the ring's green, one on them in a muted rose, the one struck washed
    in it; never where the name could be a wild creature's;
  - one close to death ("bad", "awful", "dying"): an edge on the frame, the figure's ring in the danger colour, and
    "Rescue Sam" on the fight band (`save`, Shift+F9: `rescue <word>` for the worst off who is being fought);
  - where a member went: "fled east" or "left east" on the frame for six seconds, an arrow at that exit;
  - six calls as data (`data/ui/group_calls.json`: flee, rescue, disengage, all <way>, wait, ride; `call.*`, no
    default keys; "Calls" on the band), and the leader's calls on a banner over the band, a member's as a smaller
    line.

### Finished history of: - **12.6 The group kept in hard sync with MMapper's group manager and GMCP** (F H · U H · I H · C M)

  **Built 2026-10-01** (docs/group-fight.md, "One source"; `tests/group_sync_smoke.gd`): `GroupState.apply_set()`
  reconciles to the snapshot and says what it changed (`member_left`, `member_joined`, `member_updated`, then
  `group_reset` only for the list), the same snapshot twice is nothing, and where a member went is an overlay the
  group confirms or overrides (`settle_overlays()`). MUME has no request for a snapshot, so none was added.

### Finished history of: - **12.8 Who fights whom, from `look`** (F H · U H · I M · C S) *user asked, 2026-10-01*: a room's `

  **Built 2026-10-01**: `Room.Chars` already carries `fighting` for everyone and the figures stood by it; the
  tethers between every pair are drawn from it (`CombatDirector.sync_pairs()`; `docs/group-fight.md`, "Who fights

### Finished history of: - **12.9 Follow and protect a player** (F H · U H · I M · C S) *user asked, 2026-10-01*: actions on 

  **Built 2026-10-01** with the leader from MMapper's `following`/`leader` (`docs/group-fight.md`, "The leader,
  Follow and Protect"; `tests/follow_protect_smoke.gd`, fast): the entries in the frame's and the figure's menus,
  the keys `follow.target` and `protect.target` (unbound), "leads", "following" and "protected" on the frames, the

### Finished history of: - **12.4 The group on the map.** **Built 2026-10-01** on the user's OK of the mock's variant A ("Arr

  - A colour per member (`GroupState.colour_of()`): kept while the member stays, the same on its frame's left edge
    and on the minimap.
  - On the minimap a filled dot with the name on the member's room; a follower's smaller; none in the player's
    room; an arrowhead with the name at the edge for one off the map; a small triangle for another level.
  - Discovery mode: a member in a room not entered is not marked at all.

## From section G. Gameplay needs from the logs

### Finished history of: - **G.3 Door alerts** (F H · U M · I H · C S), next to 11.2. "is opened from the other side" (919

  **The alert built 2026-10-04** (CHANGELOG; MMapper fd51f9c2 on branch night-door-by): MMapper.Room.Door says who
  made a door's last change (`by`: "other side", "itself", or the one MUME named); a door of the body's room moved
  from the other side flashes the door row's door pill and is said under the room panel's exits for a moment, once

### Finished history of: - **G.4 Flee risk on the exits** (F M · U M · I H · C M). Flight goes a random way: 2,781 flees and

  **The reading built 2026-10-04** (CHANGELOG): `FleeRisk` (src/world/flee_risk.gd) names each way out's risks from
  the map as the character knows it and the doors' state: closed, guarded, fall, climb, water, damage, no ride, dead

### Finished history of: - **G.6 Guard typed-ahead moves** (F M · U M · I H · C M), MMapper plus the client. Check each

  **The warning built 2026-10-04** (CHANGELOG): steps typed ahead are walked on the map from the body's room, and a
  step that leads nowhere is said under the room panel's exits ("Step 2, up: no way from Short Street on the map.")
  and sent all the same; a new position or a refused move answers one step; nothing beyond a room not yet entered

### Finished item: - **G.11 A follower left behind** (F H · U L · I M · C S), with 12.1. "ACK! X didn't follow you, you

- **G.11 A follower left behind** (F H · U L · I M · C S), with 12.1. "ACK! X didn't follow you, you
  lost him." (61 lines, one of them on the Endless Stair in `some.fights.mov`) as an alert that
  names the member and the room where they were left.
  **Built 2026-10-04** (CHANGELOG): FollowersState.left_behind(name) as a follower turns lost in MMapper.Char.Followers
  (once, not while it stays lost); the room panel says "A pack horse was left behind in <the room the body stood in
  before its last step>." The frame's "lost" was there already.

### Finished history of: - **G.17 Call the gatekeeper: `call` and `say open` on the quick panel and a key** (F H · U H · I S 

  - **Built 2026-10-04** (CHANGELOG): the door row shows **Call** (`call`; MUME: "You call for the gate to be
    opened.") at every door, since the user's logs called at every kind (rockface 394, gate 385, door 246, towerdoor
    196, ironbars 77, irondoor 59, metaldoor 53, wolfgate 38, portcullis 34...: 1,532 calls, 24 knocks), in Knock's
    place on the row (Knock keeps its key); and **Say open** (`say open`) at a door whose name reads as a gate
    (DoorRow.is_gate()). Key actions `door.call` and `door.say_open`, unbound as every door key ships; their rules

## From section P. Performance

### Finished history of: - **P.5 Figures (B5)** (F H · U L · I M · C M). Pool built rigs per model, then bake the retarget

    Done: `ZoneModels` (per zone, the map's area, each model with a count and a last-seen day; grows from every
    figure drawn; `user://zone_models.json`, saved on its thread; `tools/merge_store.gd --kind=zones`), the seed
    `data/mobs/zone_models.json` (`tools/zone_models.gd`: 43 zones, 73 models, from the map's saved contents, MOB
    infomarks and seen rooms matched to mobs.json's room lines), `ZonePreload` and `RigPool.warm()` (the zone's 8
    best models and 4 of the zones within reach made ready in quiet frames, never in a step; 12 warm bodies at the
    most, freed on leaving). A figure new to the process had its body 50-230 ms after it came, and has it at once.

### Finished history of: - **P.12 The instance cache** (F H · U H · I H · C L) *user asked, 2026-10-01; owner: followups (arc

  2026-10-01 (`docs/instance-cache-design.md`, "As built (core)" and "As built (the window)";
  `tests/frame_cache_smoke.gd`, `tests/instance_cache_smoke.gd`): every frame and storey left is kept built and
  hidden and shown again as it was, the way out never evicted, the rest within a budget of memory (`MemoryBudget`:
  the least of 8 GB (`MUME3D_ROOM_BUDGET_GB`, `run.sh --room-budget-gb=`), half the RAM (`mume3d/memory/cache_ram_mb`,
  `--cache-ram=`) and half of what is free, read again every 5 s: it shrinks under memory pressure and grows back); rooms leaving the window rest and
  come back; invalidated by a stamp, by what Discovery mode found since, and by the frames a relayout changed
  (`FrameDiff`). Since 2026-10-02 (the long frames, `docs/tasks/igpu-rerun/TASK.md`, "followups: the long frames";
  `tests/long_frames_smoke.gd`, `tools/long_frames_probe.gd`): eviction has a low mark (over the budget it goes down
  to 85 %, `FrameCache.LOW_SHARE`), the frame about to be shown is held and the frames whose gate is in the window
  are pinned, what is evicted is freed by the clock (24 nodes a frame at most, the low-water drop too), a frame
  evicted and wanted again is built by the fill and says so ("Building Bree: 142 rooms…"), and no space or level is
  built whole in a step. The frames of 12-40 s themselves were not the cache's (it was not in that build): shaders

### Finished history of: - **P.14 The shader warm-up** (F H · U H · I H · C M) *user, 2026-10-02: "I would try to preload and

  2026-10-02 (`ShaderWarmup`, src/render/shader_warmup.gd; `docs/tasks/igpu-rerun/TASK.md`, "followups: the warm-up";
  `tests/shader_warmup_smoke.gd`, `tools/pipeline_probe.gd`): the kinds of surface the game draws (a material's
  feature combination or a shader on a vertex format; `data/render/warm_kinds.json`, 50-odd, and what play met beyond
  them, `user://warm_kinds.json`) are made out of sight while the map loads, compiled on the worker threads, and
  shown once those stand still; the load waits; after a cold pass the first view opens with the root's 3D off until
  its rooms are compiled. On by default on Mobile, off on Forward+, `--warm-up=on|off`. Measured off screen on the RTX
  card, cold: the start's worst frame 3.3 s to 1.3 s (Mobile) and 5.5 s to 0.9 s (Forward+), the walk into Bree asks

  - **Done 2026-10-02**: on by default on Mobile and Forward+, off on any Intel adapter (6dc144c5), since it hung the ThinkPad's iGPU on a cold start; `--warm-up=on|off` overrides.
  - **Done 2026-10-02** (ef480ea7): the reach waits while the start's first view is held: since the rooms built
    ahead have their plans made on the worker threads (P.13 stage 2), the held view waited for the whole reach, 25
    to 28 s after a cold pass; 4.3 s now (aza, Mobile, one run).

  - **The pipeline cache's chunk, measured 2026-10-07**: little. Run 0's freeze with the chunk at 64 MB is the 46 s
    it was with 0.25; the pass is 100 s with it against 107.6 s without. On Intel it is 64 MB while a start lasts, as
    the round ran; other GPUs keep the project's 0.25.

### Finished history of: - **R.4 The layout's findings kept as data, not found again on every load** (F H · U M · I H · C L) 

    - **Step 1 done 2026-10-10 (branch arrow-census):** `tools/arrow_census.gd` (the dump) + `tools/arrow_census.py`
      (census, finder, client check, the cut survey); docs/tasks/arrows/PROPOSALS-2026-10-10.md and proposals.json.
      498 arrows (305 lines) today; 89 candidates, checked together in the client: 498 -> 291, no new arrows. The
      Dunland village (13787-13789) as a slot miniature in (320,-202): 4 -> 0. Nothing shipped.

        `facing` rule for every up/down pair of one frame that is not stacked: one flight 0.8 wide in the lower room at
        the side or corner the upper room lies towards, climbing to it, reach = the drawn floor gap; the upper room the
        arrow alone; south runs 3 longer; outdoor pairs within 3 cells a crag at the top (one ledge); flat pairs the
        arrow alone at both ends; climbed, winding and water ways only turned. On adra.xml: 86 flights (85 moved, 27
        ledges), 44 reaches fixed by more than a unit, 96 arrows alone (3 at flat pairs' ends, 4 wrong way round), 320
        climbed or other ways turned. The Stairfalls: the hand place/reach gone, 116235 raised 2.6 (9.5 over 14975).
        Queues: exit_directions 889 -> 861 (28 exempt facing_ledge), vertical_ways 275 -> 252 (23 facing ledges).

### Finished history of: - **P.16 Render scale on integrated GPUs** (F H · U H · I H · C S) *the perf work handed to the rele

  - **Done 2026-10-09 (perf-p16):** item 1, the render scale (Game > Render scale, 75 % on an integrated GPU): field
    and Old Forest GPU time halved at 0.75, Bree unchanged. Item 3, overdraw: the transparent pass is 1-3 ms of 60-80;

  - **Item 2 done 2026-10-09 (ground-shader):** the floor shader 138,576 -> 40,348 instructions, 5-15 ms a frame
    less, the same picture. Next, proposed: a land-only floor variant (no river or shallows code) selected in
    map_terrain.gd for terrain types 0-3; it compiles to 22,207 instructions with 3 spills and would gain about 3-8 ms
    more in land rooms, at the cost of a third floor pipeline variant.

  - **Room build profile (2026-10-09, Release build):** "sides" is the bands' body (forest 32 of 43 ms, field 85 of
    91); data reading 17-43% of a build. RoomDataCache on branch `room-data-cache` (abf6d3b6, gated; 10-33% faster,
    90 of 90 rooms identical) is not for landing yet: it needs clearing on the editor's layout changes and on
    discovery, a size cap, and a home on the catalogue.

  - **Fast rooms landed 2026-10-10, off by default** (fast-rooms f4478146: native-bands 8cc68b47 + room-data-cache
    b857e47e): the user's window comparison is next (plain against --fast-rooms, same route, cable in; native/README.md,
    "Fast rooms"). If the main thread is now the limit, profile make_room next (tail, ground growth, props, node
    creation). Then decide on making it the default; the multi-second freezes are separate (a freeze catcher). Handover:
    docs/perf/handover-2026-10-10-fast-rooms.md.

### Finished history of: - **P.18 The main thread's file writes** (F H · U H · I H · C S) *found 2026-10-11, branch long-fram

  0.6-11.5 s in "before.other" (the window at rest, nothing built, 10-30 ms run, the rest "blocked"; frame 4635 of
  2026-10-10, 11.5 s, after the collector's "look south") were the main thread waiting on ext4's journal
  (`do_get_write_access`) in a file write, while the disk was busy (PSI io "some" 40-53 %: the game's own saves of
  some megabytes, other sessions' builds and tests): two live frames of 607 and 603 ms matched the wait to the
  second. The one write in that phase, the long-frame log's own flush at a frame's start, now goes on a thread
  (FrameBudget.flush_in_background()), and a long line names what the main thread waited on (`waits_ms`,

### Finished history of: - **P.19 The fill's stalls: the kits' files read on the main thread** (F H · U H · I H · C M) *the u

  (fill.warm, fill.plans, fill.wake, fill.retire; room.build, room.ground, room.dressing, room.sides, room.soil,
  room.tail, room.props; kit.load, kit.mesh); KitWarmer (src/world/kit_warmer.gd) reads every NatureKit piece and the
  props of the rooms the window builds next with load_threaded_request, and a room other than the body's waits (1.5 s
  at most) until its files are in memory; the soil skirt of a room built in steps is worked out in slices of 3 ms in
  the frames after (RoomPlans.defer_skirt()) and stood before the room is shown. Switches: MUME3D_KIT_WARM=0/1 (off
  by default under the headless display, whose dummy renderer is not safe for loading threads), MUME3D_SKIRT_DEFER=0.

## From section B. The mountain block (misty-block), the user's top priority (2026-10-02)

### Finished history of: - **B.6 Place readings** (pr-1; branch place-readings, which holds worktree-agent-af4735cc1a879ce8a 

  recommendation).** SHIPPED, ten rooms in seven places, as hand entries in `data/overlays/readings.json` (each note
  names B.6 and the sentence) taken through `found run`, review and accept: the hallway in the cliff
  (`stone-hallway-1264144`, four rooms roofed to underground: all seven rock now, so the place is a cave mouth, a
  portal, and no longer a building standing in the world), the decaying grave (found as a cave), the gate under the
  watch-tower, the lime kiln (open), the Quarters under the tower, the dungeon's Filthy Pen, and the catacombs valley's

  block 2's 17 readings, its drafts and docs/tasks/place-readings/RESULTS-2.md and DISCUSSION-BRIEF-2.md (the walk
  list); the chasm of Unqalome's third design with its note, table and scripts in
  docs/tasks/place-readings/unqalome/ (FEAT.16).

  the troll cave, the mountain path and the chasm's third design had reached main or a branch without a Godot run.
  One run of `tools/place_reading_today.gd --hold` held each layout against what was meant: the chasm 98 of 98 rooms
  by `docs/tasks/place-readings/unqalome/scripts/compare.py` and the crypt's 12 beside their door, the troll cave 9
  of 9 as its commit says, the mountain path's two high rooms 4.6 over the path and every room in its cell, no room
  outside the places moved; the layer with `"below": "shown"` loads with 0 warnings. The counts, room against room:
  elevation_smoke 1048 -> 1115 raised and 27 -> 56 over 7 (the troll cave +6, the path +1, the chasm +60 with 29
  over 7; the map-editing block then made them 1118 and 57), ledge_smoke the Pandora layer's climbs 8 -> 12.
  found.json is fresh for the six placed entries; nine stored readings were restamped, each with a `restamped` line

## From section Y. Applying the room readings (the user, 2026-10-03: ranked by effort 80%, impact 20%; sound last)

### Finished history of: - **Y.1 Heights, first step** (score 5.0; C S; I highest): a `reading` source in tools/terrain_facts

    bake's first map-wide solve (world_bake.py reading_pass(), terrain_facts.py --readings-everywhere, bake.json
    heights.readings mode "off"). Scratch results in storage/scratch-bake/2026-10-10-y1-first-solve/RESULT.md:
    off byte-identical; recommended settings W 0.5, anchor 0.1, cap 2.3; every threshold holds but three: hard
    orders broken 787 of 5,387 (<= 430 asked; 436 of them water to water, held by the water rules), 59 newly broken
    (<= 55), climb-limit steps 131 (<= 125, D itself 130). The real bake needs data/world/reading_facts.json made
    (or committed) and mode "soft".

### Finished history of: - **Y.2b The band renderer's straight runs** (from Y.2's captures, 2026-10-03): long hedge and rock 

  band (rock, hedge; built walls, fences and a town's stone are not bands and stay straight) follows a wandering line
  off the edge (RoomBands.band_line()), read off the edge's map point so both rooms and the next edge along a run find
  the same: TerrainFacts.cliff_noise() at half scale, swinging up to 1.6 either way between two rooms (0.3 into a room
  with a way up or down, less where the floors stand apart), into the band's own side by up to 2.2 where open land is
  across (half of it the floor's own edge_reach() line), 1.2 by water or a building; back to the edge at openings,
  doors and a corner's curve. The band reaches up to 4.8 from the edge (it was 2.6), its pieces' feet read the drawn
  floor (MapTerrain.drawn_height()), and at a free end its pieces stay within the cell. RoomHedges' fallback run
  follows the same line (0.8). Measured (tests/band_line_smoke.gd, 17 runs over 116654, 14649, 8570, 9814): the runs'
  largest core offset median 2.13 -> 3.38, core sd 0.59 -> 0.78, longest straight stretch (0.25 tolerance) core
  26 -> 11 and faces 17 -> 13, joint jump median 0.05 -> 0.09. Audit check a, bands (15 rounds, 301 rooms): faults
  57 of 4,760 pieces -> 59 of 4,747; over 1 unit 8 -> 3, worst 17.82 -> 2.48; 0.1-1 49 -> 56.

### Finished history of: - **Y.11 Fog per place** (3.0; M; medium): mist sheets per place. **Designed 2026-10-04 (Fable advis

  Built 2026-10-04 (CHANGELOG): the sheets, in maze_mist.gd's place mist (its own mesh and material, the maze's
  shader) from readings_mist.json's `mist` (274 of its 277 rooms under the open sky in adra.xml), light 0.15 / thick
  0.30 against the maze's 0.5, shared sides at INNER, none on the maze's own sides; faded by daylight (gone below 0.1,
  whole from 0.6) and the weather's fog (gone from light fog); Game > Ground mist on / faint / off, kept in
  map-loader.json; tests/place_mist_smoke.gd. Nothing rendered yet.

### Finished history of: - **Y.12 Particles and ground cover per place** (2.8; M; low-medium).

  Built 2026-10-10 (P4, branch readings-p4-mist-ground; CHANGELOG): src/world/place_cover.gd (cover in 16 families,
  1,594 of 1,656 entries: patches of snow, frost, puddles, mud, slime, ash, earth, dust, blood, moss, filth; strewn
  leaves, stones, bones, twigs, dry grass; one MultiMesh a family, round areas, on the found ground, none on water) and
  src/world/place_particles.gd (drips, spray, leaves, embers, motes, snow, ash; 446 of 459), capped by the Graphics
  dialog's small-prop detail (cover 20/36/60 rooms, particles 4/8/12 rooms of at most 16 dots), Discovery mode
  respected; tests/place_cover_smoke.gd. Nothing rendered yet.

### Finished history of: - **Y.13 New prop kinds** (2.8; M; low-medium): corpses, nests, roots, pools, ropes. Approved (the u

  Built 2026-10-04 (branch y13-new-props): seven kinds in data/props/rules.json, procedural in RoomObjectView, written
  only by the readings' layer (tools/readings_props.py): pool 73 (`frozen`, `murky`; none in a water room), roots 55,
  nest 44 (none in a tree or out of reach, 22), rope 37 (16 `hanging`), corpse 33 (2 the words hang go to `hanged`),
  lever 14, stove 9; the readers' words for old kinds: chains as shackles 9, a rack by what it holds (weapon_rack 4,
  tool_rack 1), stalactites as stalagmites 1. 281 props in 282 rooms (one lumber gives way to a rope at the limit).
  The poor fits went to docs/meshy-generation-list.md: carcass and corpse, tangled roots (both replace the stand-ins),
  hut, heap of broken gear, compost heap, ant-hill and mole heaps, burrow. Nothing rendered yet.

  place `wall` with `depth` 2.4 and `clears`: it stands on its side though scatter grew there, and the scatter under it
  goes, MapProps.clear_scatter()), written only by tools/readings_props.py hut_frontage() with the quote as evidence, on
  the side the words name (else the first side with no way out, else beside a way that leads to no hut). Its look by
  culture (the reading's builder for the hut, else the region's people) or the words' material: timber 3, round 4,
  lean_to 2, stone 1 = 10 rooms; procedural stand-ins in RoomObjectView.build_hut() (the town pack's hovel for timber
  where installed). Left out of 66 hut readings: 45 that are rooms (29 the room an exit leads into, 14 a hut room 1-3
  steps or cells away, 2 the room itself), 8 in the Grey Havens' region (no elven structure among them), 2
  streets (CITY), 1 indoors. tests/hut_frontage_smoke.gd, tests/test_readings_props.py. Nothing rendered.

  (data/props/rules.json: place `wall`, `clears`, max 2), written only by tools/readings_props.py frontage() by the
  hut's rules (the room it is, or a way leads into, or one 1-3 steps away named for it, is left out; streets; elven
  regions; far off). Looks: barn and stable timber or stone, a house its people's (the Shire's whitewash and round
  door in the Shire only, stone for dwarves or stone and brick words, else one of the three Meshy mannish cottages
  by a hash of the room's key), `_ruined` by the words; the town pack's cubby (barn) and woodshed (stable) where
  installed, else built stand-ins (RoomObjectView.build_frontage()). Several seen: a second of the kind on the same
  side (huts too), MapOverlay.collect_items() now keeps two of a kind from one `add` list. adra.xml: 34 readings, 7
  rooms draw one (house 6, barn 1, no stable), huts 10 -> 16 pieces in the same 10 rooms (6 seconds of several); the rest are rooms themselves
  (19), streets 4, elven regions 7, far off 1. Meshy list entry 22. tests/frontage_smoke.gd, test_readings_props.py.

### Finished history of: - **Y.15 Waterfalls** (2.8; M; low-medium): a new effect in 96 places.

  Built 2026-10-04 (CHANGELOG): tools/readings_water.py writes a `waterfall` {side, partner, role, basis} into
  readings_water.json for 123 of the 131 rooms whose quoted reading says waterfall (88 places; 3 only heard, 5 between
  storeys with no side); src/world/waterfalls.gd draws a sheet down the drawn ground's line (a cascade on a slope, a
  curtain on a cliff's face) and a few wisps of spray at its foot where it drops MIN_DROP (1.2) or more. In adra.xml
  (tests/waterfalls_smoke.gd --census) 30 falls for 34 rooms; 87 rooms draw none (35 drop under 1.2, 27 neither room
  water, 18 the partner not drawn across or under it, not built or no ground found, 7 the ground rising where the words
  say it falls).
  Nothing rendered yet.

  src/world/waterfalls.gd: (1) a fall to a room of another storey the window does not draw hangs a storey
  (Grid.LEVEL_HEIGHT) down from the lip, or falls a storey from above onto the room, no spray where its foot is not
  drawn, both rooms entered (10 entries are between storeys: 5 down, 5 up); (2) where neither room is water, the fall
  stands in the stream's channel painted in their ground at the side (channel_of(), a creek's width, STREAM_TINT), else
  between the stream's own two rooms beside them across the same side (stream_beside()); none where neither is.
  tests/waterfall_addons_smoke.gd (fast), tests/waterfalls_smoke.gd updated (11 now hangs into the storey under it).

### Finished history of: - **Y.21 Wall and floor materials per room** (3.2; M; high): the readings' walls, floors, masonry by

  layer loaded (OverlaySchema.valid_materials()); masonry by the walls' family, then the culture, over the region's
  (MaterialRule.masonry_of(), 682 rooms change); each wall face drawn as the room it looks into (RoomMaterials): timber 507,
  rough stone 156 and earth 239 rooms in pieces of their own built to the kit's module (WallPieces; no installed asset
  fitted, the wooden wall is docs/meshy-generation-list.md entry 8), 1,449 rooms' kit stone tinted by kind and tone; floors
  by terrain.gdshader's `floor_kind` under a roof (649 INDOORS rooms: planks, earth, rushes, cobbles, tiles, marble, rock,

## From section T. Tests and tooling

### Finished item: - **T.16 town_sides_smoke outgrew the suite's timeout** (F H · U M · I M · C S) *Coordinator, 2026-1

- **T.16 town_sides_smoke outgrew the suite's timeout** (F H · U M · I M · C S) *Coordinator, 2026-10-04*: after FIX.65 it
  took 576 s (cut off by the 570 s watchdog, 38 of 41 checks green) and then 749 s with TEST_TIMEOUT=1200, at a load of
  about 8. run_all.sh kills every test at TEST_TIMEOUT (600 s), so a map tier run will mark it TIMEOUT. Either a
  per-test timeout in tests/tiers.txt (a fourth word read by run_all.sh) or a faster test (fewer towns walked).
  Done 2026-10-04 (CHANGELOG): tests/tiers.txt takes a word `timeout=SECONDS` per test, read by run_all.sh as that test's
  TEST_TIMEOUT and MUME3D_TIMEOUT (the watchdog follows); town_sides_smoke has `timeout=1500`.

### Finished history of: - **T.9 `skin_binding_smoke` was relaxed with the packs** (F H · U L · I L · C S). The skirts: done 

  (CHANGELOG): a lying body's leg whose skin lies under the floor is turned up about its hip joint
  (`HipMotion.raise_leg()`, 8 to 10 degrees on the Wizard pack, whose Skirt lay 0.020-0.052 of its height under it and
  now at most 0.008; the Medieval Woman's 0.055 to 0.011), and the test has one limit for every body's legs, -0.02.

### Finished item: - **T.13 One Godot process for the fast tier** (F H · U H · I H · C M) *the user agreed, 2026-10-03*

- **T.13 One Godot process for the fast tier** (F H · U H · I H · C M) *the user agreed, 2026-10-03*. Most fast tests
  take about 4 s, mostly Godot's start and the project's load; one runner that loads once and runs them in turn
  (each test's state reset between them) takes the tier from about 5 minutes to 1.5-2. Owner: Tools and resources.
  **Built 2026-10-04** (branch t13-fast-runner): tests/shared_runner.gd runs a list of tests in one Godot (each test's
  script put on the SceneTree in turn, `end_test()` instead of `quit()`, the root cleared between them); run_all.sh packs
  the fast tier into one list fewer than the Godot slots. 137 of 137 pass; a group of 22 to 87 tests takes 69 to 98 s
  alone (0.95 GB at most), the tier 3 to 3.5 min while other sessions held slots. Three tests keep a Godot of their own
  (`own` in tiers.txt: weapon_assets, hover_card, keeper_card: state left by earlier tests).

### Finished item: - **T.14 pandora_surface_smoke red since the path rules** (F M · U M · I M · C S) *the map tier's ru

- **T.14 pandora_surface_smoke red since the path rules** (F M · U M · I M · C S) *the map tier's run, 2026-10-04*:
  tests/pandora_surface_smoke.gd:267 compares the game's drawn lines (34) with tools/pandora_place.py's numbers (73);
  since 31b59145 (the path rules on) trodden paths replace lines, which the placer does not know. Either the placer
  learns the path rules or the test counts paths. The placer's owner (Architecture, on the other machine) no longer
  runs. **Fixed 2026-10-04** (CHANGELOG): the test counts drawn lines plus trodden paths (its ExitLines with
  use_paths off), which is what the placer counts; 26 checks pass. The placer still knows no path rules.

## From section A. Assets and licences

### Finished history of: - **A.18 Replace every Standout 7 body** (F H · U H · I H · C XL) *the user, 2026-10-09: "We need to

  - `adventure/Adventurer.fbx`: players: elf, half-elf, hobbit, man; mobs: civilian, man; 1 named
  - `adventure/Healer.fbx`: players: elf, half-elf, hobbit, man
  - `adventure/Monk.fbx`: players: man; mobs: civilian, wose(stand-in); 3 named
  - `army/Army_Captain_Blue.fbx`: mobs: soldier
  - `army/Army_Captain_Red.fbx`: not used
  - `army/Army_Footman_Blue.fbx`: mobs: soldier
  - `army/Army_Footman_Red.fbx`: not used
  - `army/Army_Knight_Blue.fbx`: mobs: numenorean, soldier; 1 named
  - `army/Army_Knight_Red.fbx`: mobs: numenorean
  - `bandits/Poacher.fbx`: players: man; mobs: brigand, dunlending, easterling; 2 named
  - `bandits/Scavenger.fbx`: players: man; mobs: brigand, dunlending, easterling; 2 named
  - `bandits/Thug.fbx`: players: troll; mobs: brigand, dunlending, easterling; 3 named
  - `elf/Elf.fbx`: mobs: elf, half-elf
  - `elf/Fire_Elf.fbx`: not used
  - `elf/Ice_Elf.fbx`: not used
  - `fantasy-heroes/Dwarf_Warrior.fbx`: players: dwarf; mobs: dwarf; 11 named
  - `fantasy-heroes/Elf_Archer.fbx`: players: elf, half-elf; mobs: elf, half-elf; 21 named
  - `fantasy-heroes/Hero.fbx`: players: half-elf, man; mobs: half-elf, man
  - `fantasy-heroes/Knight.fbx`: players: numenorean; mobs: numenorean, soldier; 2 named
  - `fantasy-heroes/Necromancer.fbx`: players: numenorean; mobs: numenorean, wizard; 8 named
  - `fantasy-heroes/Paladin.fbx`: players: man, numenorean; mobs: man, numenorean, soldier; 1 named
  - `fantasy-heroes/Wizard.fbx`: players: elf, man; mobs: wizard; 3 named
  - `goblin/Basic_Goblin.glb`: players: orc; mobs: goblin, orc
  - `goblin/Goblin_Archer.glb`: players: orc; mobs: goblin, orc; 1 named
  - `goblin/Goblin_Warrior.glb`: players: orc; mobs: goblin, orc; 1 named
  - `golem/Earth_Golem.fbx`: mobs: construct
  - `golem/Iron_Golem.fbx`: mobs: construct
  - `golem/Rock_Golem.fbx`: mobs: construct; 2 named
  - `horror/Ghost.fbx`: mobs: wraith; 5 named
  - `horror/Vampire.fbx`: 1 named
  - `horror/Zombie.fbx`: mobs: undead
  - `knight/Knight_01.fbx`: players: numenorean; mobs: numenorean, soldier
  - `knight/Knight_02.fbx`: players: man; mobs: numenorean, soldier; 1 named
  - `knight/Knight_03.fbx`: players: man; mobs: numenorean, soldier
  - `orc/Ash_Walker.fbx`: players: orc; mobs: orc, uruk; 3 named
  - `orc/Bone_Whittler.fbx`: players: orc; mobs: orc, uruk; 3 named
  - `orc/Ironbound_Marauder.fbx`: players: orc, troll; mobs: orc, uruk; 9 named
  - `skeleton/Skeleton.fbx`: mobs: skeleton; 3 named
  - `skeleton/Skeleton_Archer.fbx`: mobs: skeleton
  - `troll/Stone_Troll.fbx`: mobs: troll; 1 named
  - `undead/Ghoul.glb`: mobs: undead
  - `undead/Skeleton.glb`: mobs: skeleton
  - `undead/Zombie.glb`: mobs: undead
  - `villager/Blacksmith.fbx`: players: hobbit, man; mobs: civilian, man; 5 named
  - `villager/Child.fbx`: players: hobbit; mobs: child
  - `villager/Hunter.fbx`: players: hobbit, man; mobs: civilian, man, wose(stand-in); 1 named
  - `wizard/Air_Wizard.fbx`: mobs: wizard
  - `wizard/Fire_Wizard.fbx`: mobs: wizard
  - `wizard/Wizard.fbx`: mobs: wizard; 1 named


  - **Done 2026-10-09:** the 16 player bodies (f923a279, assets/creatures/meshy/players: no Standout 7 body is offered
    to a player); 40 common bodies of the peoples (597267aa: elves, men and a child, Bert, Tom, Bill, a stone troll, an
    Olog-hai, a she-troll, goblins, orcs, hobbits, Dunlendings), in their kinds' pools. Standout 7 still draws the
    townsfolk fallback and the rest of the mob pools beside them.
  - **Later the same day:** the townsfolk fallback (222f5011, ten Bree-land bodies), 63 named mobs re-pinned and nine
    kinds off Standout 7 (cece5ccd), and shadow-bodies' 16 bodies (55ecdd3c: dwarves, brigands, Easterlings, Black
    Númenóreans, necromancer, Ringwraith, barrow-wight, skeleton, ghoul, golem). Still on Standout 7: the ghost (wraith
    pool), Tom Bombadil, the vampire, the dwarven statues, the brigand-less Easterling names that fall to thugs; A.14's
    caster and scout player bodies are still to make.

    **Tried 2026-10-09:** the animations work with the hands as they are (every weapon follows the hand bone through
    guard and swing), but open fingers lie flat on or pass through a haft; tools/blender/close_fists.py (110°, knuckles at
    0.55 of the hand, the thumb left as it is) closes Man_Warrior_Male's fingers round the grip (docs/captures/fists-2026-10-09/,
    tools/weapon_lineup.gd --columns=... --close).
    **Then** (the user, 2026-10-09: "on the screenshot neither open arms nor closed actually "hold" the weapon"): the
    weapon sat at the wrist but ran through the side of the hand, because a rig with no finger bones gives
    WeaponProps.hand_frame() no knuckle row and it guessed one. close_fists.py now also adds marker bones (weighted to
    nothing) at the knuckles and the thumb under the names it reads (RightMiddleProximal, ...): the great axe and the
    swung sword now pass through the fists (docs/captures/fists-2026-10-09/game-grip-open-vs-fists-markers.jpg). The
    one-handed guard holds the blade low and back, as on the Standout 7 bodies.

  - **Asked 2026-10-10** (the user, on the weapons: "Only the ones that have only standout 7 and known
    descriptions"): Meshy weapons for the kits that have nothing but Standout 7 (spear/stab, mace, flail, crush, club,
    rapier, crossbow), and only where MUME has a known description of such an item (MumeDB, the items and things
    databases, the wiki); the list with each description's source and price (about 18 credits each, picture 3 +
    meshy-t2 textured 15; balance 658) goes to the user before any generation. Also: data/mobs/zone_models.json still
    names 287 Standout 7 bodies (the zone preload would load bodies no longer drawn); rebuilt from today's mob-to-body
    tables, no credits. **Done 2026-10-10** (zone-models-rebuild, eac3c52c): 0 Standout 7 paths, 43 zones, 119 models.
    **Yes 2026-10-10** (the user): nine weapons, about 162 credits, from MumeDB's examine texts: a longspear (200), an
    iron-shod mace (348), a morningstar (408), the flail (402), a heavy warhammer (565), a maul (559), a cudgel (196), a
    rapier (205), a crossbow (683).
    **Done 2026-10-10** (branch weapons-mumedb; 171 credits): the eight kits that had only Standout 7 draw them (the
    flail kit the morningstar; the threshing flail and the maul by name only; the hammer kit gains the heavy warhammer),
    each recorded in data/things/item/ with its MumeDB source. Sheet: docs/captures/mumedb-weapons-2026-10-10.jpg. Both with "Generate mume3d models, retire Standout 7".

  - **Asked 2026-10-10** (the user: "I've added a few new downloaded CC0 models in manual_downloads. One of them would
    be a great fit for the bree tower at the east gate."): the Timberstone Tower House over Bree's guard tower (the
    stack north of the East Gate, 120219), and three Meshy community blacksmiths. **The user, 2026-10-10:** rig the
    blacksmiths with Meshy (5 credits each) and draw the smiths with them (Bree's blacksmith, the towns' smiths).
    **Done 2026-10-10** (branch bree-tower): the tower is the guard tower's model (28 high, its door to the gate, off
    inside; a space's new `model_height`); the weaponsmiths, armourers and the two blacksmiths of Men draw the three
    rigged blacksmiths (15 credits).
    Then: "Added ruin catacom, may be a great entrance to underground 'ruin' places. Exit down."

  - **The moss (fairy-tale) cottage taken off the three garden cottages, done 2026-10-11** (moss-off; the user: "Meh,
    i think the cottage is way over the top. May be unless we know there is alchemist or elf sage somewher out in the
    wild, do not use it"): 108327, 110005 and 113409 have their ordinary house looks; the model is in no pool.
    **Placed 2026-10-11** (silglin; the user: "Silglin's only"): at Silglin's Laboratory (103028), a room
    `house_model`; not at the Old Druid's House (117524).

### Finished item: - **The Standout 7 packs removed, done 2026-10-10** (drop-standout7 7931a76a; the user: "remove the 

- **The Standout 7 packs removed, done 2026-10-10** (drop-standout7 7931a76a; the user: "remove the standout 7 pack
  files"). Weapon kits down to one model: slash, pierce, stab, cleave, missile, curved, rapier, axe, mace, flail, club,
  spear, crossbow, shield (whip and staff empty, as before).
  - CLAUDE.md's character line now says "Meshy and Quaternius as the base" (the user's yes, 2026-10-10).

### Finished history of: - **A.15 The Meshy community batch's follow-ups** (F H · U M · I M · C M) *the user, 2026-10-06/07: 

  - (Done 2026-10-08, branch models: `tools/images/img.py` merges the index, a record whose picture is not in this
    machine's store is kept as it is; tests/test_image_library.py.)

  - **Measured 2026-10-08** (the user: "all the new props imported, new kits, the hanging props, new mobs - are they
    all assigned and in use?"; `tools/model_usage.gd` builds every room of the map and counts the meshes drawn): of
    the 451 imported pieces 232 are drawn in a room or as an entrance, 22 are assigned and drawn nowhere (the 15
    trial trees, off as shipped; the two huorn trees, which are a mob's body; two lumber logs that only stand where
    the town pack is not installed; the ruined arch, the second orc lantern and the first urn, which the hash did
    not pick on this map), 197 have no kind (the 15 light trees among them). Put to use that day, where the item's
    own `what` named a kind: the wooden trough (`trough`, 170 rooms, in place of the built one), the open book on its
    stand (`lectern`, 42), the low potion shelf and the cabinet with jars (`apothecary_shelf`, 6 rooms, now held to
    2.0 wide: the long shelf stood 4.9 wide), the straw bundle beside the hay bale (`hay`, 365 rooms, about half),
    the arched stele as a grave's middle stone (`graves`, 143, about half), the mossy pedestal (`ruins`), the pair
    of crates (`crate`), the second ribs (`bones`), the white-flowered plant as white `flowers`. Held by
    tests/meshy_looks_smoke.gd; the items' ids did not change (props_golden_smoke unchanged).

### Finished history of: - **A.12 Prompt fixes from the 2026-10-06 audit** (F H · U M · I M · C S) *the user, 2026-10-06*. **

  - **One family.** One family file for every preamble (props, weapons, Moria, elven, socials), with a culture and age slot:
    Dúnadan, Bree, Rohirrim, Dunlending, orc, elven Havens, elven Silvan (Lórien, wood), elven ruin (Ost-in-Edhil),
    dwarven, and hobbit in the Shire only. Every entry names its MUME zone and the `areas/<zone>.jpg` it takes as
    reference (A.11).
  - **`tools/meshy/prompt.py`:**
    - The blind cut at 600 characters loses the examine text's tail. Budget the examine text instead.
    - "side view" should be three-quarter (docs/meshy.md:51). `art_style "realistic"` fights the low-poly preamble.
    - There is no T2/smart-topology switch.
    - The fixed iron/wood colours override the culture.
    - "gleaming" names pass through, against "no glow".
    - The ban on "gems" is wrong for jewelled items.
  - **Picture-only prompts.** The `docs/meshy_moria.md` pieces run 740 to 1,250 characters and the
    storage/meshy PROMPTS*/WALL-PACK blocks 1,500 and more. Mark them as picture-only and keep a short variant under 600
    for text3d.
  - **Sizes.** One size table for the dwarven wall thickness (0.6, 0.8 and 1.0 in different docs), the doorway
    opening (2.7×3.4, 1.8×2.6 and 1.44×2.75), the dwarf-scale furniture and the elven door leaf.
  - **Stale references:**
    - `assets/props/meshy/` (the folder is `meshy-elven`)
    - job `dwarven-door-leaf-stone`
    - "Nothing here has been sent" in the generation list
    - storage/meshy/HANDOVER.md's `meshy_api.py`, `profile.py` and the 200-credit limit
    - `meshy.py --model` help without `meshy-t2`
  - **Colours** (docs/model-fit-audit.md):
    - M18 hobbit (mustard and olive-brown, not yellow and green)
    - M23 and M30 "dull" gold and silver
    - M22 Dunlending "plaid kilt"
    - M32 balrog "no glow"
  - **Contradictions:**
    - PROMPTS-2's elven-urn shrub against its own "no plants"
    - elven-kit "thin columns" (thin parts shatter)
    - ranger-t2 "empty open hands"

### Finished history of: - **A.13 One size table for models** (F H · U H · I H · C S) *the user, 2026-10-06: "double check th

  - **Landed 2026-10-06 (466b0c7f):**
    - Per-kit leaves: `own_leaf: {file, size, pair}` in `WallKitRule.KITS`, hung at true size, a pair mirrored. A leaf
      is modelled with its hinge at +X and its foot at y 0.
    - The table and anvil native heights.
    - Dwarf-size furniture by resizing the same models: table 0.62, chair 0.70, bench 0.66, chest 0.55, bed ×0.735.

## From section U. Decisions waiting for the user

### Finished history of: - **The White Ship's decks (FIX.77, FIX.74; 2026-10-08, pictures /home/aza/mume/captures-2026-10-08/

  - (Answered 2026-10-08, done on branch havens.) The decks at the Grey Havens as one straight line: "About the
    white ship - yes. The idea is that the ship is docked in different direction." The hull lies north-south across
    the pier's end: the Aftdeck north of midships (where 1708's way north leads), the Foredeck south, Below Decks
    under the Aftdeck, the gangway east; at Avallone it lies east-west. One way cannot meet in a line: the map gives
    1708 its way to the Foredeck as east, the gangway's side (the map's exits are the ship's at both moorings in one).
    Pictures /home/aza/mume/captures-2026-10-08/havens/SHIPLINE-1708-wide-before.png / -after.png.
  - (Answered 2026-10-08, done on branch havens.) Should anything of Avallone show from the ship while it lies at the
    Grey Havens: "no". A space's entry takes `outside`: "none" (no model and no ground at its way in; the place is
    entered as before); patch:mume:6007578 has it and its footprint line of FIX.77 is gone. From the deck only the sea
    shows; on the Lamplit Quays Avallone is built with the ship at its own quay
    (/home/aza/mume/captures-2026-10-08/havens/AVALLONE-1708-wide-before.png / -after.png, AVALLONE-1802-after.png).
