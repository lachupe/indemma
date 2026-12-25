---
id: "FEAT.67"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.67"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.67 — Room borders: land-shaped edges, gaps at exits, density, terrain bands, accents
Renumbered 2026-10-18: FEAT.62 on height/step4 until main gave FEAT.62 to another task (the 2026-10-14 dressing requests); code comments say FEAT.67 now.

## Goal and scope

Rooms read as separate places again, with their edges natural and their ways out visible. Next after the height-field
refactor (FEAT.55, the user 2026-10-18: "We will tackle this next after this big topic"). The old edge dressing hung on
the side pieces the one-ground refactor deleted, so rooms now run into each other with no border (8209 High Pass,
114495). One rule for the whole map, no placement by hand. In order of strength:

1. The land shapes the border: a low ridge, a gully, a step or a stream bed along a side with no exit (a bake rule in
   tools/surface_bake.py; wandering, never on the cell line).
2. Gaps only at exits: a pass between rocks, a gap in a hedge, a gate in a wall, a ford. The player sees where to go.
3. Vegetation density rising toward borders, thinning toward the room's centre and its exits.
4. Mixed terrain bands where neighbouring rooms' kinds differ (ground paint, paint.bin).
5. Accents by place kind and the room's words, varied per edge with irregular spacing: mountains boulders, outcrops,
   crags and a rock lip at drops; hills dry-stone walls, cairns; fields hedgerows, fences; forest tree lines, fallen
   logs; swamp reeds, pools; towns walls and the buildings. A wall, hedge or fence in the room's words is used as said.

Placed through the one placement API (refactor part C), on GroundHeight.at.

## Acceptance

- Every room side without an exit has a border by 1-5; every exit side has a gap.
- No border piece on a cell line; none floating or buried (placement contract).
- The user's look at 8209, 114495 and a town, a forest and a swamp.

## Validation

A borders smoke (sides without exits bordered, exits open, pieces on at()); architecture_smoke; the user's look.

## What's left (2026-11-09)

Only these open pieces remain; everything else of this record has landed:
- FEAT.217: the bake decides each door's look, the game only its state (bake half done by P2.2, client half on feat/217-client;
  one package, one edge + side bake).
- FEAT.210: small rooms and miniature villages take their sides from the bake (S3.4 step E).
- FEAT.211: 92 open ways between two open-land stone faces get no kit record from side_compose.
- FIX.417: wide rooms' frame walls stand off the shared stretch (114 edges).
- FIX.418: the Ost-in-Edhil falls frames have no water or pit floor.
- FIX.420: Rocky Crag 1618/1619 draws a flat plate.
- FIX.424: a growth way's gap has no bake growth either side (1552 east).
- FIX.425: a cave entered from water shows no entrance (a mouth at the water's edge, after FEAT.217).

## Decisions and evidence

- The user, 2026-11-08 (D4, secrets; via the coordinator): a found secret on a natural face opens as a natural door with a leaf
  of the surround's own material (branches, a rock or boulder, sometimes a stone door); before it is found the leaf is
  invisible and the surround looks whole. Never a built frame on a natural face. Verbatim: "It should still be natural, but a
  door with a leaf. Branches, rock, boulder, sometimes a stonedoor, which was invisible before."
The user liked this order on 2026-10-18 ("I like your ideas about connections. Can we try this out later?").
Review: /home/aza/mume/storage/height-field/knots/review-2026-10-18.md (points 1, 13 and "Later").

- 2026-10-28: the exits study's packages 3 (no closed side over a through-way, no border where none is named) and
  4 (one gap, both paths; gate-in-barrier generator) are tracked in FEAT.141; rules R1, R2, R6 in its CONCEPT.md §1.3.

- 2026-11-03: the borders and edges design (storage/borders-design-2026-11-03/DESIGN.md, §12): the user said yes to
  D1-D16. In short: one edge record per side, of kind closed, open, opening or drawn on the wall; a coarse pass over
  chains of closed sides (92.5% of closed sides are in chains of 3 or more), then a fine pass; the bake decides and
  places, the client draws; procedural stand-ins first (slice A2, src/runtime/rooms/stand_ins.gd, landed 2026-11-03), looks
  later. The user on D15 (a big body between two mapped rooms only where the gap is 6+ units): the test is 3D. Two rooms
  close together may stand at very different heights (a cliff, a canyon floor, up a tree, on a castle wall or a
  building), so the drop across the side and the rooms' storeys count, not only the horizontal space; a side between
  very different heights is closed by the drop itself, and no body fills the air between a canyon floor and the rim
  above it or blocks an upper storey.

- 2026-11-07, P2.2 plan (coordinator approved; the user wants old rules retired faster): ONE drawer, the bake (SideDraw), for every
  closed side, local spaces and instances included. Each slice is its own hand-over (sha, gate, census before|after, CHANGELOG text) and
  deletes the client path of the kinds it moves; S4 is only the last sweep.
  - S1 (done, feat/67-p22-one-drawer-main): `SidePieces.drawer_of()` (the one classification), tools/side_drawer_census.gd,
    tests/side_one_drawer_smoke.gd (red on purpose until S3.3: kit walls and the aloft canopy ignore the bake). Census on main 557b53e1a,
    closed sides by drawer (land/small/local): bake 13734 (12127/591/1016), no_record 18852 (2625/725/15502), city 2966 (856/159/1951),
    opening 2844, aloft 530, door 29, ring 12. sides.json edges: 3988 kit (2478 rock_wall, 1510 building_wall), 952 local_space.
  - S2 openings and doors (after FIX.381, with openings-models): SideDraw draws an opening side's course (enclosure, frame, lintel);
    the door leaf stays the door code's. Retires build_side's opening/door course and the client's opening decision.
    Done on the branch (2026-11-07): SidePieces draws every piece's edge (no open-role split; MAPEDIT.523's empty-edge rule kept) and the
    OPENING/DRAWN edges where SidePieces.framed_here() (both rooms full-size land, no kit wall: kit_side()); the bake writes `entrances`
    {key: [along, width, type]} (side_bodies.entrances_of(), type "model" under a way-in model: no client leaf); build_side stands down on
    every course builder there and hangs the leaf alone in the bake's gap (RoomDoors.build_doorway `baked_frame`, FenceDoors/RoomHedges/
    GrowthDoorway leaf-only, box leaf the gap's width); SideDraw draws lintel/recess as thin boxes (THIN). A closed side carrying an
    opening's pieces (a gate's join: `joined`) is drawn only where framed_here() too, so S2 adds no kit-wall double (side_one_drawer_smoke:
    the same 16 doubles as at 9037b0a97, the S1 kit/aloft class). Census `kit` added. Census on the old bin: client_drawn_sides 25233 ->
    23440 (opening 2844 -> 1049, door 29 -> 0, kit 31); exit sides drawn by the bake 6389, 0 with an old opening builder's course. Left in
    `opening`: 263 empty closed edges (MAPEDIT.523), 294 `open` floor with no wall (nothing to draw: S4 should count them apart), the rest
    gate-side and opening sides of small rooms (202), kit faces and palisade faces. Ratchet tests/side_drawer_ratchet.json +
    side_drawer_ratchet_smoke (map); contract: side_one_drawer_smoke (c). Still on the old path until their slice: kit arches and plank
    doors (S3.3), small rooms' and local spaces' doorways (S3.4), ring gates (S3.1).
  - S3.1 ring and aloft: the bake lays palisade pieces and an aloft room's canopy at the platform's height (record z). Retires
    LowWallRun's ring path and RoomTrees.build_canopy_boundary.
    State 2026-11-08: aloft landed in 2fe5e4e61 (canopy bake half + SideDraw crown/limb, build_canopy_boundary deleted, FIX.392
    frame colours); its pieces need found.json `bake.aloft`, refreshed and baked by package s31-found. Ring palisades moved to S3.4.
  - S3.2 city sides (revised 2026-11-08, option (a), the user's rule of 2026-11-05): the city is the one drawer of its edges, the bake lays
    nothing there. State 2026-11-08 (feat/67-p22-s32): drawer_of() `city` is final, Census.OWNED = bake + city, ratchet 0.605 -> 0.528
    (0.523 measured). Diagnosis: of 2901 closed `city` sides, 2198 are the city's own (1958 in its space, an instance: Bree, Tharbad,
    Fornost Erain, the Grey Havens ...; 240 on the land or small) and drawn by that city's rooms alone (RoomSides.build_side: masonry,
    LowWallRun low_wall/town_wall/earth_wall/parapet, hedges); the town icon (TownModel) stands on its own cell outside, never on them;
    703 are the interface, drawn by nobody on purpose. Doubles found: 0, so no builder deleted. S4 must NOT delete build_side's builders
    for city rooms unless S3.4 gives a city space another drawer: they are the city's walls.
  - S3.3 kit sides: the bake lays kit modules (wall, corner, door frame, cave masonry, mouth) with the kits' mesh names; a side with a
    building face is the building's wall (no land course). Retires build_cave_boundary and the room kit walls. Format note first.
    The user's answers (2026-11-08; plan storage-notes/p22/S33-PLAN.md): Q1 the world's land only (local spaces, instances and city masonry
    stay on build_cave_boundary until S3.4/S4); Q2 a stone side between two outdoor rooms is the low field wall, the room-high kit wall only
    where one side is a building or a cave (B2); Q3 bake-drawn cave and house walls between the camera and the player fade as room walls do;
    Q4 kit facts through the edge bake, no found.json (a landing needs a bake, no found refresh); Q5 bake-seeded variants and shades are fine.
    - B1 (feat/67-p22-s33b1, NOT landed; needs the landing's bake): the cave kit's rock walls on the land are the bake's.
      tools/found_gd/edges/kit_face.gd (KitFace.of(): a face's cave kit facts, as build_side reads them: family, hewn, plain, built, palette) is
      written by bake/steps/bake_edges.gd as `kit_a`/`kit_b` on closed and void edges; bake/side_kits.py: rock_wall() lays where every face is
      on the land and plain (else `kit_client`: no piece, the room's kit draws it alone, B2), in side_compose's chain loop (neighbours' courses
      unchanged) and under coarse bodies; four back-to-back wall segments, broken wall 35 %, mirror 50 % as a ":m" mesh, natural lean and
      spurs, shades 0-4; over a drop stretched from the lowest ground to the module height over the higher floor up to 1.5x, past it on each
      built floor (higher floor where neither is), no spur there; an edge whose modules would stand in an exit's way is left to the room
      (`kit_left_for_ways`). side_pieces.bin: mesh "kit:<pack>/<file>[:m]", roles kit_wall/kit_seam, rgb = look (r<<8|g) and shade (b),
      header `kits` {meshes {path,width,height,depth,mirror}, looks [[palette, saturation]]}. Client: SidePieces.kit_edges/kit_drawn(),
      RoomBuild.kit_by_bake(), build_side's `stood_down` (no kit wall, face walled), SideKitDraw (one MultiMesh per edge/mesh/look/shade
      under an edge node, palette materials, faded by Chamber.fades(), the one rule now shared with room walls; WallFade.last_camera/focus),
      SidePieces.PATH_ENV (INDEMMA_SIDE_PIECES) for a scratch bin. Retired: nothing deleted (build_cave_boundary stays for local, city and
      non-plain faces); no architecture pattern added.
      Scratch bake (kept release 20261108-114913, --from-stage fine_field --force, storage/tmp/s33b1-bake): 82 kit edges composed, 73 laid
      (7 left for ways, 2 city), 31 kit_client; census (storage/p22-s33/b1/census-{before,after}.json): cave sides drawer bake 47 -> 89,
      no_record 108 -> 84, opening 18 -> 0; cave doubles 47 -> 4; bake kit 85 sides. Expected after the landing's bake: client_drawn about
      21200 -> 21158 (share 0.5441 -> ~0.543). 29 cave-fact edges are rooms the bake's land_floors leaves out but the client lays on the land
      full size (16155, 17874, 99388, 107351, 111042 ...): still the room's kit, a FIX.397 follow-up. Main's side_drawer_ratchet_smoke is red
      before B1 (0.5441 > 0.528 since FIX.397); the user said yes (13:15) to raising it once to 0.549 (524b3e835, reason in the ratchet file).
    - B2a (feat/67-p22-s33b2, NOT landed; needs the landing's bake, no found refresh): the bake side of buildings and dressed stone on the land.
      KitFace.of() now also reads dressed stone (build_side's rule: a "stone" side, or a closed "rock" side of a room indoors, in the room's
      masonry): `cause` cave / building (MapPresentation.built_room()) / stone (open land), and per face `kit` (wall_kit, the roofed one under a
      roof), `roofed`, `look` (MaterialRule.wall_look), `tint` [r,g,b]; annotate() adds each face's `face_kit` (WallKitRule.face_kit), a lone
      wall's `outside_kit`/`outside_bare`, the edge's `side_kit`; bake_edges writes `kit_table` (KitFace.table(): per kit base, files wall /
      wall_detail / corner, variants, share, own colour). bake/side_kits.py: decide() 'lay' (every face has facts, one is a cave's or a
      building's; a face not `plain` now lays too), 'field' (all faces stone: side_compose lays drystone_wall, by "stone_side", Q2), 'client'
      (a face without facts: kit_client), None. Each face is built of its look's piece ("kit:look/<look>/<wall|wall_detail>", no path: the
      client builds it with WallPieces.mesh), else its face kit's file ("kit:wallkits/<kit file>": broken wall = a variant by the kit's share,
      bare outer face the plain wall), else the family module; lay_posts(): one "kit_post" per corner and storey of the laid sides whose side
      kit has a corner (dwarven*, elven, mannish), by the post's middle, squat to 4.4, variant by corner. Look rows are now [palette,
      saturation, look, tint]; mesh rows may carry `own` [r,g,b] (own colours) or `look`/`piece`. Roles + kit_post (client COURSE_ROLES and
      KIT_ROLES too). Python run over the shipped land with a scratch edge bake (storage/tmp/s33b2): 910 edges with facts (faces: building
      704, stone 317, cave 180); 775 kit edges composed, 610 laid (122 city/interface: no piece, 3 left for ways), 73 field walls, 14
      kit_client; 26 posts; 45 kit meshes (68 in all, < 256); T0/T1/T3/T7/T8/T9 failures 0. Tests: tests/test_side_kits.py Buildings.
      For B2b (the client): SideKitDraw must draw `look` meshes with WallPieces.mesh(piece, look) and WallPieces.material (path ""; today
      they load nothing, so a side with a look shows no wall), `own` meshes in WallKitRule's own colours (own tint * shade * the look's tint),
      family pieces in the face palette times `tint`; build_side stands down on every baked closed side (the field walls and the building
      walls: kit_drawn() already stands down where a kit piece lies); side_one_drawer_smoke (a)/(b) become checks. Known left: a corner a
      bake kit side shares with a doorway side the client still builds (drawer `kit`, sub-step C) gets the client's end post too.
    - B2b (feat/67-p22-s33b2, NOT landed; needs the landing's bake, no found refresh): the client side. SideKitDraw builds a `look` mesh with
      WallPieces.mesh(piece, look) and WallPieces.material(), an `own` mesh in its own tint x shade x the look's tint (saturation 1), any other piece in
      palette x shade x the look's tint. build_side's `stood_down` is now `baked` (every closed side the bake draws: kit walls, dressed stone, field
      walls); RoomBuild.kit_by_bake deleted. side_one_drawer_smoke (a)/(b) fail (0 doubles on the scratch bin: storage/tmp/s33b2/side_pieces.bin; 0 on
      main's too). The listed land-room smokes (wall_kits, room_materials, tent_walls, door_leaf_kits, doors, outdoor_doors, cave_wall_foot) pass with the
      scratch bin unchanged. Captures storage/tmp/s33b2/captures/{before,after}. Known: a corner shared with a client doorway side gets two pillars (C).
    - C (feat/67-p22-s33c, NOT landed; needs the landing's bake, no found refresh): ways through kit walls on the land are the bake's. KitFace.annotate()
      now also annotates opening, open and drawn edges and writes `doorway` {piece, file, family, kit} (KitFace.doorway(), build_cave_boundary()'s
      choice: "gate" a door's arch (the side kit's), "gate_rock" a mouth, "gate_open" the elven open archway, "" a bare gap (a door that is a piece
      of the wall, a hanging: T1b's words), "client" a doorway that swaps its own meshes) and `narrows` (R4b: a TUNNEL-CAVERN way is walled as the
      cave's, its way the rock's mouth). side_compose.plan_openings(): an opening, drawn or open edge whose sk.decide() is 'lay' becomes the kit's
      record (side_kits.way_through(): walls at each end, half walls either side, the piece in the middle; entrance at the middle, width 4, no joins
      on the neighbours); 'client' is kit_client; 'field' (two open-land stone faces) keeps the land's frame (Q2). side_kits.doorless(): an open
      way with no door whose closure is "stone" is the arch with no leaf (FEAT.144 T11/T12), but a way with a doorway prop (`doorway_prop`, an
      archway) is a bare gap round the prop. A secret's wall runs whole, not framed (D4). Roles kit_door, kit_mouth (NONBLOCK: the way's hole);
      the entrances row's 4th element is the piece's mesh (side_bodies.entrances_of(), side_kits.door_mesh(); a face's look's gate where the family's
      arch would be dressed, a ruin's variant by the edge); kit_table now lists wall_half, gate, gate_open. Client: SidePieces.kit_side(), the `kit`
      drawer and framed_here()'s kit test deleted (pattern `kit_side` in architecture_smoke, 0); SidePieces.of() draws an open edge that has kit
      pieces; SidePieces.kit_way()/RoomBuild.kit_way(); DoorArch.hold() puts a hidden "DoorArch" holder (CaveKit.mesh() of the piece, for the
      rays) where the bake's doorway stands and returns the wall's family, so RoomDoors.build_doorway() hangs the leaf as in an arch the room built.
      Posts: one per corner (lay_posts() sees the doorway sides too): the double pillar is gone. Census (scratch bin from main's edges with the kit
      keys of a scratch edge bake copied in, storage/tmp/s33c/{edges-merged.json.gz,side_pieces.bin,census-after.json}): drawer kit 31 -> gone
      (land 7 -> bake; local 24 -> door/opening, S3.4's); ways kit 4809 -> gone (ways bake 6408 -> 6873, door 169 -> 2656, opening 68390 -> 70264,
      the local ones S3.4's); kit-walled land ways the client still draws 522 -> 130 (kit_client faces: small rooms, rooms up a tree, eased slopes,
      which KitFace leaves out; and open ways between two open-land stone faces, 92 sides, which side_compose plans no record for: a follow-up);
      client_drawn 20742 -> 20261 of 38967 (share 0.532 -> 0.520; ratchet ceiling 0.537 left for the integrator to lower after the bake). Side pass
      T0/T1/T3/T7/T8/T9 0. Smokes with the scratch bin pass (side_draw, side_one_drawer, side_drawer_ratchet, edge_kinds, architecture, wall_kits,
      room_materials, tent_walls, door_leaf_kits, doors, outdoor_doors, cave_wall_foot, timber_doorway, door_words, way_kit, side_kinds).
      Captures storage/tmp/s33c/captures/{before,after,pair_*} (117467 foyer unchanged). Seen: the bake's cave rock is lighter than the rock the
      room built (1966's north side, B1's palette, now one look round the room). Known left: a door's arch over a big drop is not stretched with the
      walls (it stands at its size on the built room's floor); `wide` ways (a gap half the side) are laid as a doorway's gap.
    - A measured (census tools/kit_census.gd, run on origin/main 91cf4d945): land sides (tools/kit_census.gd, origin/main 0f2166a54): kit-walled closed sides 1206 = stone 470 + building 557 + cave 179 (by drawer: bake 313, no_record 498, city 197, opening 191, kit 7). Doubles 313 sides = 188 edges (stone 158, building 108, cave 47 sides). Plate-to-plate edges with no bake record 473 sides = 455 edges (INDOORS 404, CAVERN 40, TUNNEL 29 sides). Ways in a kit wall on the land 524 (stone 253, building 211, cave 60). Client-drawn share 0.5184 now -> 0.5156 after B1 (108 cave sides), 0.5056 after B2 (390), 0.5055 after C; the ratchet is not changed in A. Plan's guess 0.49-0.50 was too low. Raw JSON: storage/p22-s33/census-A.json.
  - Entrance rules, the user's D5 answers (2026-11-08, `storage-notes/discussions/ENTRANCE-RULES-2026-11-08.md`), owner the P2.2 developer, after S3.3 B2 (agreed with the
    openings session, which owns the doors, doorways and mouths in FEAT.144 T10-T14):
    - R1: a way through a hedge or into a wood is a gap with a worn path, the trees thinning and the undergrowth trodden back; a field
      gate (posts in the hedge) or a stile only where the words name one.
    - R2-walls: a named archway gets an enclosure added either side ("Archway whenever named, wall ADDED if freestanding. Unless extra
      stated, that archway is freestanding."); it stands alone only where the words say so. The arch piece is FEAT.144 T10's.
    - R7: a lone gate's hedge or fence runs on to meet it (566 south today: a timber gate frame alone on grass).
    - State (branch feat/67-entrances, not landed, needs a bake): side_compose.entrance_rule() types every non-secret entrance outside a kit wall:
      R1 a gap, gate, doorway or stile in a hedge, fence or wood (and an unnamed gate in rock, bank or wood) is a `gap` (a door keeps its leaf,
      the leaf's look is FEAT.144's); the words (door names, side sentences) naming a gate or stile make it one. R7 a named gate whose family is
      rock, bank or wood gets a hedge (a fence where the words or closure say fence), `by` "gate". R2 an archway or gateway gets
      `enclosure.flank` {kind, units 2.5} (town_wall; ruined_wall or palisade by its words) unless its family is wall, ruin, front, rock, water,
      or a hedge or fence the words or closure name, or the words say it stands free; an arch stands at the side's middle (no jitter), where
      T10's piece stands. Pieces (moved from side_pieces.py to side_frame.py: lay_enclosure, frame_pieces): a gap outside wall/ruin/front is
      no posts (the worn-path patches were removed in s33b2: stepping stones on a slope; the path is FIX.412, painted on the land); a closed or locked door leaf in hedge/fence/wood gets field-gate posts to hang on; a gate in hedge/fence/wood is
      a field gate (two 1.4 posts, no lintel) with the path; an archway and a flanked gateway get no bake frame (the arch is the client's: T10
      or the doorway prop); the flank is a wall run either side of the gap, the family's course beyond. Scratch census (main's edges, this
      code; storage/tmp/s33b2-ent): hedge doorway->gap 62, fence doorway->gap 17 / ->gate 11, wood doorway->gap 11, hedge gate->gap 8,
      rock gate->gap 5; path on 115 ways (10 lose every patch to footing); flanks 0 on main's edges (R2 needs T10's way_kind arch: with
      563 south set to arch in a scratch edge table, palisade runs meet the prop arch); R7 lone gates 0 (no named gate stands in rock, bank
      or wood today). Side pass T0/T1/T3/T7/T8/T9 0. Left: the worn path should be the land's paint through the gap (paint_ways), the slabs
      read as stepping stones; edge_rules OF_ACCENT still makes a hedge accent a `gate` way (the client's barrier openings) - the bake now
      overrides it; a T10 `gateway` in a wall keeps the bake's timber frame and gets T10's arch too.
    - R4b, folded into S3.3 C (doorways in kit walls on the land; S3.4 C1 inside instances): a tunnel opening into a cavern narrows to a
      mouth on the cavern's side, the kit wall meeting the opening. (The coordinator had proposed the landform field's phase 3; the P2.2
      developer took it as S3.3 C's, the kit walls being the bake's since B1.)
  - S3.4 local spaces and instances: a world per space from found.json `bake.spaces` (rects in the space's frame, miniature_levels
    offsets), compose + pieces on flat ground at each floor, a frame table in side_pieces.bin, SideDraw per frame under the space's root.
    Format note first.
    User's decisions 2026-11-08 13:15 (storage-notes/p22/S34-PLAN.md DECISIONS): split; steps 0 (done, FIX.397), A and B
    approved after S3.3 lands; C1/C2 re-estimated after S3.3 as "S3.3's code, other frame"; D stays; E (small rooms / miniature
    villages) moved out as FEAT.210; Q1, Q3-Q7 accepted as written.
    - A measured (tools/frame_census.gd, `frames` block of tools/side_drawer_census.gd; one run on the shipped map, a design input for B,
      not a per-slice measure; raw JSON storage/p22-s34/census-A.json). 8589 rooms stand in frames of their own, 800 are small rooms of the
      world. Closed sides in frames: 18810 = cave kit 9878, building kit 6083, stone kit 993, course (forest, field, road, hills, water ...)
      1542, up a tree 232, ring 82. Of the 1542 course sides: field 329, forest 308, mountains 237, hills 151, road 102, brush 79, water
      (underwater, shallow, water, rapids) 206, the rest (indoor, city, cave rooms) 130. By frame kind (course / cave / building / stone):
      instance 1181 / 7811 / 3832 / 757, a miniature realised into an instance 236 / 1911 / 1309 / 112, a legend's home 18 / 67 / 760 / 46,
      a hidden place 107 / 89 / 182 / 78. Up a tree: instance 93, miniature 135, legend's home 4. By drawer: nobody has a record for 16605,
      a city draws 1916, aloft 224, opening 47, door 18, the bake none (step 0 took them out). Small rooms of the world: 1701 closed sides
      = course 914, building 608, cave 87, stone 68, up a tree 24 (drawers: bake 590, nobody 727, opening 211, city 154, aloft 19).
      Doors: 2680 exit sides with a door in frames (instance 1982, miniature 443, legend's home 215, hidden 40; by wall: building 998,
      cave 1149, stone 400, course 101, ring 11, up a tree 21), plus 272 in small rooms; a door in a closed side only 18. Ways in a kit wall
      (an exit through a wall the kit builds, the bake not drawing it): 4744 in frames (348 of them the city's), 394 in small rooms. Exits
      in frames by class: course 10720, building 2146, cave 1842, stone 706, up a tree 116, ring 16. Rings: 82 closed sides, 64 in
      instances and 18 in miniatures realised into one (the census also counts the palisade round a miniature's footprint; the earlier
      "12" was the instances' own run). Stretches (a side against several rooms): only 86 closed sides in frames (cave 34, building 36,
      stone 12, course 4) and 15 in small rooms: rare, B need not make stretches a first-class case. Faces (the room across stands higher
      or lower than this one): 246 closed sides in instances (31 of 0.5-1.5 m, 94 up to a storey, 121 a storey or more), 27 in
      miniatures in instances, 649 in small rooms (152 under 0.5 m): raised/sunk faces are real in instances, so SideDraw per frame needs
      the step mesh. Way-in models standing inside frames: only 5 sides (Tharbad, Dunlending hut, the glacier, a broken-road space, one
      miniature) and 7 in small rooms: `frames[f].models` can be a short list. Storeys: 703 frames are one storey, 167 two, 49 three, 23
      four; Moria 25 (-9..15), Dunland 15, Dol Guldur 10, the Troll Warrens 9, the Trollshaws and the Old Castle 8; storey 0 is not the
      lowest in most big frames (Emyn-nu-Fuin -1..2, Elven village 2 -1..0). Capture rooms: forest instance Emyn-nu-Fuin 111483
      (space:emyn-nu-fuin, 107 rooms, 224 closed), Paddock 1589 (space:elven-village-2, 30 rooms, 63 closed), an instance's water shore:
      space:lorien 21973 east or space:angmar 102782 west (only 1-2 sides each: shores in instances are few, none is a sea; the Grey
      Havens is a city), a ring palisade village: space:in-a-small-village 13963 west (12 ring sides) or space:dunlending-hut 13227 west
      (13), a miniature village: space:a-space-in-fornost-1 3933 (52 rooms, 79 closed sides) or space:fields-of-combe 118073 (23 rooms).
      B's scope (course sides in instances, 1542) is under a twelfth of the 18810; the kit walls (C1/C2, 16954) are the bulk.
    - B1 (feat/67-entrances, NOT landed; needs the landing's bake, no found refresh; B2 must land with it): the bake lays the course sides of
      local frames, each frame in its own coordinates. src/shared/map/frame_geometry.gd: FrameGeometry.of() is written by bake/steps/bake_edges.gd
      as edges.json.gz `frames` {frame: {kind, rooms: {id: [west, south, width, height, storey, floor, scale, walls]}}} (rect in cells of the frame,
      floor = GroundHeight.room_floor() off the storey's level, walls one letter a side in Grid.SIDES order: "-" course, "k" kit, "a" aloft, "r"
      ring: FrameGeometry.wall_of(), which the census now shares; KitCensus.cause_of moved to FrameGeometry.cause_of). bake/side_frames.py: a world
      per (frame, storey) of the rooms at full size (rect corners via coarse_bodies.corners_of's `rect`), flat ground (each room's floor under its
      rect, the lower floor spreading 2 cells past it), side_compose.compose() + side_pieces.run()/verify() unchanged; laid: closed/void edges whose
      every face is "-" (openings composed for their ways but given no frame or piece); failures T0 (a composed course with no piece) / T1 / T3 / T9
      stop the bake as on the land. side_pieces.bin: encode moved to side_frames.encode(); header `frames` ["", space ids...], every `tiles` row
      [tx, ty, first, count, frame, storey], records sorted (frame, storey, tile), frame pieces' z off the storey's level; the land's part is
      unchanged (frame 0, storey 0). Client (only so a new file reads): SidePieces keeps a frame's rows in `frame_tiles` {Vector4i(frame, storey,
      tx, ty): Vector2i(first, count)} and `frames`; `tiles` stays the world's; nothing draws them, and step 0's guard in of() (off_land) still
      hands every local side to the rooms. Scratch (storage/tmp/s34b: edge bake + main's edges with its frames merged in, side pass in Python):
      139 frames, 169 storeys; 1422 course edges, 1238 laid (33128 pieces: bank 216, shore 121, bramble 102, fence 89 ...), 146 a city's (CITY
      rooms, already listed by the land), 35 left to the rooms (plate-to-plate: the kit draws them, as on the land); failures 0; 1589:west
      Paddock now a stream bed in space:elven-village-2 at (1542, -1335). Reach ceiling 117 -> 118 (frame_geometry.gd). Tests: tests/test_side_frames.py.
      Not laid in B1, left to the rooms (unlisted): rooms smaller than their cell in a frame (a miniature realised into an instance: their pieces
      would need scaling, as FEAT.210's small rooms), kit sides (C1/C2: about a day each; KitFace.of()'s frame guard, kit facts per local face
      in the edge bake, side_kits.lay() on the flat ground), aloft, rings, doors and openings (D). `frames[f].models` not exported (D).
    - B2 (Sonnet, the client; with B1's scratch bin INDEMMA_SIDE_PIECES=storage/tmp/s34b/side_pieces.bin): (1) MapWindow.storeys_drawn() ->
      Array[int]: horizon.level, a miniature's shown_storeys(), `below: shown/seen`: the one place SideDraw asks. (2) SideDraw: drop the
      `active_frame == WORLD` condition in _process (side_draw.gd 96); key built tiles by Vector4i(frame, storey, tx, ty) (frame = the index of
      str(window.active_frame) in pieces.frames, 0 the world; storey 0 for the world); build_near() over pieces.tiles when the frame is 0, else
      over pieces.frame_tiles rows of (frame, each storey of storeys_drawn()); tile_position() adds storey * Grid.LEVEL_HEIGHT to y in a frame
      (z in the file is off the storey's level; the world's stays absolute); poses_of()/shown_count() read the span from the right table. (3) The
      frame cache: on switch_frame() hide (not free) the tiles of the frame put away and show them again on return (FrameCache.put/released);
      free a frame's tiles when FrameCache.released names it; measure a flee in/out of Moria-sized frames (FrameBudget side_draw). (4)
      SidePieces.of(): lift step 0's guard (the off_land branch) for edges that have pieces (closed[edge] == 1) or a city/interface listing;
      a local edge with no piece stays the rooms'. (5) Checks: side_draw_smoke (a frame's tiles built only in its frame and storey, a frame
      switch keeps them), side_one_drawer_smoke (no RoomBorders/hedge node on a local `bake` side), side_drawer_ratchet_smoke (no_record local
      falls by the laid edges' sides, about 1200-1500: lower the ratchet to the measured share + 0.005), frame_state_smoke, edge_kinds_smoke, architecture_smoke; census
      (tools/side_drawer_census.gd `frames`). Captures (ask): Emyn-nu-Fuin 111483, Paddock 1589 (space:elven-village-2), space:lorien 21973 east.
    - B2 done (feat/67-entrances, with B1, needs the landing's bake): MapWindow.storeys_drawn() (lowest_storey up to horizon.level; a miniature's own
      shown_storeys() not asked: its rooms are rooms of the frame they are realised into); SideDraw keys built tiles by Vector4i(frame, storey, tx, ty)
      (SideDraw.key_of() for the world's), shows only the active frame's and its drawn storeys' tiles, keeps those of a frame put away built and hidden and
      frees a frame's on FrameCache.released; tile_position() adds the storey; SideKitDraw.build() takes the span. SidePieces.of(): the local-room guard
      stays only for an edge with closed[edge] != 1. Scratch bin: side_draw/one_drawer (1589 added to its places)/frame_state/edge_kinds/architecture
      smokes green, client_drawn_sides 0.4906 (ceiling 0.536 not moved, no census). SideDraw's share of a switch into the largest laid frame (Emyn-nu-Fuin,
      3288 pieces, 13 tiles): 0.005 ms out and back kept; 9 ms built cold. No captures. Next: C1/C2 kit sides, D doors and openings.
    - C1 (feat/67-block3, NOT landed; needs the landing's bake, no found refresh; cave AND building kits, one path): the bake lays the kit walls of
      local frames. KitFace.of() reads a local frame's faces too (only a room smaller than its cell stays out), so the edge bake writes kit_a/kit_b
      (and doorway, side_kit, outside_kit) on local edges. bake/side_frames.py lay_storey(): per frame and storey on the flat ground, side_kits.decide()
      as on the land: 'lay' (closed sides and ways through them) is laid by side_kits (walls back to back, corner posts once a corner and storey,
      looks, kit_door/kit_mouth in a way with its `entrances` row, now merged from every frame into the header); 'field' (stone between open rooms) is
      the low field wall, a course; 'client' (a face with no facts, a room of another storey) stays the room's. A city's sides stay out (sf.lay()
      takes the land pass's city + interface keys; side_pieces.run() lists the frame's own CITY rooms' edges). verify() now runs on the kept pieces
      only (T3 over every way; T7/T8 for the ways the frame lays). Rooms smaller than their cell in a frame: left to the rooms, 753 kit sides
      (small_kit_sides()). Scratch (storage/tmp/s34c1: edge bake of this branch, its kit facts and frames merged into main's edges, Python side pass;
      side_pieces.bin 8.29 MB, main's 6.20 MB; 618602 records, 125 mesh names, 262 looks, 905 frames with pieces): kit edges 15946, laid 14956
      (136637 pieces, 1224 ways framed), left to the rooms in another way's line 317, kit-faced edges the rooms keep 943, a city's 740 (with the
      courses); courses unchanged (1258 laid); failures T0/T1/T3/T7/T8/T9 0 on the land and in frames. Smokes with the scratch bin
      (INDEMMA_SIDE_PIECES): architecture, side_draw, side_one_drawer, frame_state, edge_kinds, wall_kits, doors, door_leaf_kits, outdoor_doors,
      side_drawer_ratchet green; client_drawn_sides 0.4906 -> 0.1104 (ceiling 0.536 not moved: the integrator lowers it after the bake).
      Client part done here (one line): SidePieces.of() keeps a local way through a kit wall that has kit pieces (framed_here() refused every local
      opening), so the room hangs its leaf in the bake's doorway (DoorArch.hold(), entrance_of()) as on the land. SideDraw/SideKitDraw needed nothing:
      frame tiles, storeys and the fade (SideKitDraw.fade() reads the built tiles' global positions) already hold kit pieces.
      C1b (Sonnet, small; no new drawing code expected): captures with the scratch bin (ask): The Troll Caves, Goblin-town, Narrow Passage (caves),
      Moria (dwarven), Rivendell (elven), 117467 Farm House foyer (east plank door must be UNCHANGED: it is D's), a tent; check a door leaf in a local
      kit doorway hangs in the arch, the fade of a hall's near wall, roofs and lids over baked local sides (freed_sides from the kit's height, plan
      3.3), murals and wall props (PropWallArt.wall_stretches, RoomSides.walled()) on baked local kit sides; FrameBudget side_draw on a switch into
      Moria (most pieces of any frame). Known: rooms stacked on the same cells in one storey (raised, e.g. Rivendell 105225/110119) each get their
      walls on the shared line at their own floor; their ways cross, so those ways are left to the rooms (the 317).
    - C1b state (2026-11-09, feat/67-block3, NOT landed, needs the landing's bake): fresh scratch bin (storage/tmp/s34c1b: this branch's edge bake merged into
      main's edges, Python side pass; 8.26 MB, failures T0/T1/T3/T7/T8/T9 0, as w2-final.txt). Smokes with INDEMMA_SIDE_PIECES: side_draw (438 checks),
      side_one_drawer (--map needed; 11 local `bake` sides all SideDraw alone), frame_state, edge_kinds, wall_kits, doors, door_leaf_kits, outdoor_doors,
      architecture all green. FrameBudget side_draw into Moria (25196 pieces, 21 tiles): 23-27 ms built cold, 0.006 ms out and back kept. Probe
      (storage/tmp/s34c1b/c1b_probe.gd, not committed: the architecture ratchets refuse a new tools script that loads world.tscn): (a) leaves hang in
      their kit doorways, 10 of 10 in a Rivendell house arch, Moria 3 of 4 piece doors (the other doorways are bare gaps, kit_way "-": a leaf, no arch);
      (b) the near wall fades (SideKitDraw.fade: the holder between camera and subject faded in every room); (c) freed_sides is NOT what carries lids over
      baked sides (it only records copies RoomSides.free_side() frees): side_top()/roof read the room's own, empty, wall group for a kit-drawn side (0.0 and
      -INF on nearly all of them, Moria 567 of 608), so any lid or ceiling that measures a baked side's height gets none: to look at (roofs show in the
      captures); (d) wall_stretches() still finds the room's own pieces on 16 Moria / 10 Rivendell sides (doorway frames and leaves), walled() is true on
      most kit sides; murals on a side that is only the bake's have no room wall to stand on (stretches empty there). Captures (xvfb, before = shipped bin,
      after = scratch bin): storage/p22-s34/c1b/{before,after} (+ extra/). Seen: Troll caves, Narrow Passage, Moria halls, Rivendell, farm house get
      baked walls and the near wall fades; 762 In a Tree-top is hedged all round by leaves (before: a loose heap on two sides); farm house east door
      view unchanged (588 pixels differ of 1M). Problems left (not fixed): in the Commander's Tent (18808) from one angle the two far walls are not
      drawn (yaw 30 after.png; from yaw 200 extra/tent-200.png they stand) and the raised wooden platform at the Curving Bridge / Ivy-draped Balcony
      (105229/110070) beside 110119 lost its north, west and east walls (after/riv2.png) while every kit side there has a built tile (tile_missing 0):
      probably culling (the MultiMesh bounds) or a stacked-room line; Goblin-town (119252) shows a flat orange cave-wall stretch with a gate beside
      dwarf stone (after/goblin.png).
    - C1b fix (2026-11-09, feat/67-block3, NOT landed, needs the landing's bake): the tent's far walls and the Rivendell platform's walls were one cause:
      rooms stacked in one cell and storey of a frame a wall's height apart (110120 over 119851; the Commander's Tent 18808 over 18829 below its
      hatch) are decks (coarse_bodies.decks_of()), but side_frames.flat_ground() gave the cell the lower floor, so the upper room's kit walls stood
      4.6 under its floor. lay_frames() now lays each deck of a storey with its own ground (that deck's rooms win under their rectangles) and only
      that deck's edges (edge_deck()); test_side_frames KitWalls.test_a_room_stacked_over_another_has_its_walls_on_its_own_floor. Scratch bin
      rebuilt after merging main fa88a14b1 (failures 0; kit sides laid 15030 -> 15062, left in a way 314 -> 282); side_draw, side_one_drawer,
      wall_kits green; captures storage/p22-s34/c1b/fixed (tent yaw 30 and 200, riv2, goblin). Left: in the tent at yaw 30 a tall dark shelf
      stands opaque along the faded west wall where the shipped bin shows the tent's cabinet (not a SideDraw node nor a room view's node on that
      line: the tent's furniture, probably a wall prop with no room wall to stand on, C1b (d)); Goblin-town 119252 and 119268 have no wall_kit in
      their overlay (their neighbours are orcish), so their faces get the plain cave kit in the room's sand palette (afab98): a data fix (wall_kit
      orcish on those rooms) or a rule that a cave room takes its neighbours' kit, not a one-liner. (c) lids: no lid, ceiling or cap visibly wrong
      in the captures (riv1, rivshop, moria the same as before).
    - D1 (2026-11-09, feat/67-block4, NOT landed; needs the landing's bake AND the edge bake: edges.json.gz gains `frames[f].models` and a door's
      stated `leaf`): (1) ways through a frame's courses are framed by the land's code (side_frames.course_way(): opening/drawn, both faces COURSE
      rooms of the storey) with their `entrances` row in the room's units (test: |along| + width/2 <= the room's half side); SidePieces.framed_here()
      now takes any key whose rooms are full size and in ONE frame (a Portal's way between frames stays the rooms'). (2) Way-in models inside frames:
      FrameGeometry.models_of() (MapLayout.portals_from(), look "model") as `frames[f].models`; side_bodies.model_of()/under_model() and
      side_kits.door_mesh() take them per frame (found.json's portals name none in frames: 36 model faces now), entrance type "model", no kit doorway
      piece. (3) The plank door 117467 east: side_frames.plank_pieces(), keyed by the frame room's face alone ("117467:east|", face_key(); SidePieces.key_of()
      finds it before the edge's key, so the world's face 117459 west is untouched): three boxes of the kit's stone, 0.6 deep, 4.4 tall, round a
      2.4 gap with its head at 2.5 (role kit_plain, mesh "kit:<wall file>:box", SideKitDraw.plain_box(): a box at the wall's own atlas swatch); the room
      hangs its leaf there as before: the door the words call plank is a slab of the wall (doors_smoke's table, the user's 2026-11-02 approval), NOT a
      post-and-lintel plank leaf as the plan said; no frame was ever shown. plank_door()/PLANK_WALL deleted (RoomSides). (4) Kit doorways: every shown
      copy hangs its leaf in the DoorArch holder; C1b's "3 of 4" was 37202 east, the copy the window frees (ARCH.15), whose door stands on 34288 west.
      side_one_drawer_smoke (e): a door in a bake kit doorway hangs its leaf in it, over Moria (DOOR_PLACES 34062, its closed sides not counted:
      with them (a)/(b) are red, 8 Moria sides SideDraw+room and 63 room only: rooms of Moria still put nodes of their own on sides the bake draws,
      for D2/D3 to look at). (5) Walls and props: RoomSides.walled() for a bake-drawn side is the bake's record (SidePieces.wall_drawn(): kit modules
      or kit_plain), PropWallArt.wall_stretches() on such a side is baked_stretches() (the kit's segments, the way's gap), side_top() takes the bake's
      wall height (SidePieces.wall_top(): 4.15 kit, 4.4 plain), so a lid or ceiling no longer comes down to a door leaf's top. Tent 18808: the tall
      dark thing along the faded west wall is in main's shipped bin too; it is not the edge's SideDraw pieces (canvas only), nor any room-view node
      or MultiMesh within 4 units of the line (scratch probe): not found, left open. Scratch (storage/tmp/b4d1: this branch's edge bake merged into
      main da4edd700's edges, Python side pass): failures 0; ways through courses 43, framed 19; plank walls 1. Smokes with the scratch bin:
      architecture, side_draw (441), side_one_drawer, doors (one timer flake, green on rerun), door_leaf_kits, outdoor_doors, wall_kits green.
      Captures storage/p22-s34/d1/{after,before}-{shut,open} (before = main's bin with this branch's client: the farm's east door is gone until
      the bake). Left for D2/D3: rings, aloft in frames, the client ring paths; Moria's room nodes on baked sides; the tent.
    - D2a (2026-11-09, feat/67-block4, NOT landed; client and tests only, the bake unchanged, D1's scratch bin): (1) Moria's "room nodes on
      baked sides" (8 sides SideDraw+room, 63 room only, with Moria counted) were all the room's face (RoomFaces' Face holder, its ground
      twin): Moria's halls stand raised or sunk off their storey's floor (34062 at 4.6, 34355 at 9.2, 34379 at -9.2), and each draws the
      rock from its floor down to the floor across, under the side's foot; the bake lays the wall from the floor up and no face in a frame.
      Not two drawers: side_one_drawer_smoke leaves the face out of the room's nodes (wall_nodes(), with its reason) and counts Moria
      (34062 in PLACES, DOOR_PLACES gone); the 63 "room only" had bake records in tiles past SideDraw's reach. (b) now also fails a `bake`
      side shown by none within reach (SideDraw.waiting()/within_reach()/drawn_keys(); the land's bare edges, `land` and `interface`, are
      the land's cut); Moria after: SideDraw alone on every closed side in reach, 0 twice, 0 room-only, the rest past reach. (2) The tent's
      tall dark thing (18808 yaw 30, main's bin too) was the walls of the North Tower 18806 and the Northern Battlements 18807: the
      miniature's upper floors over the Mustering Grounds (18810) beside the tent, which the window leaves out with the body on the ground
      floor (Storeys.drawn_with()), while SideDraw drew every deck of the storey: their walls stood in the air with no floor. SidePieces
      .drawn_with() and SideDraw.shows()/follow_body() leave out the walls of rooms the window leaves out, rebuilt when the body changes
      floor; the cellar 18829 under the hatch likewise. side_one_drawer_smoke (f) at 18808 (27 such walls before the fix). The `--hide=bake`
      of tools/world_capture.gd now hides SideDraw (it set its own visibility each frame); --dump-near marks faded kit walls.
      Captures storage/p22-s34/d2a/after (moria-hall unchanged, tent, tent-200).
    - D2b (2026-11-09, feat/67-block4, NOT landed; needs the landing's bake AND the edge bake: edges.json.gz `frames[f].rings` and the
      aloft letter): (1) Palisade rings. Settlements.palisade_ring() (a ring per room side) answers no side of today's map: every palisaded
      settlement is an instance, a portal or a miniature (ring_on_footprint()), whose ring PalisadeRing.inside() stood round its rooms (the
      census's 82 "ring" sides are palisade_inner(): open fields inside the ring and huts' walls). So the bake lays THAT ring: Settlements
      .ring_inside() (the one shape, PalisadeRing.inside() now reads it) is exported per frame and storey by FrameGeometry.rings_of() as
      `frames[f].rings` (rect, gate side and room, floor, the gate model Settlements.ring_gate_model(): the gate tables moved there from
      LowWallRun), and side_frames.ring_pieces() lays the village palisade run, the four ring corners and the gate as kit-table models
      (side_kits.PROPS: their own colours and depth), keyed "ring:<space>/<room>#<storey>" (SidePieces.is_ring(), shown with its room);
      PalisadeRing.inside() stands down where side_pieces.bin has the key. 6 rings, 354 pieces. SideKitDraw gives no fade line to an edge
      with no wall (a ring's posts and gate). (2) Rooms up a tree in frames: FrameGeometry.wall_of() asks RoomFacts.canopy_of() (the one
      rule); side_frames lays a closed side of letter "a" as the land does (world `aloft`, side_compose's canopy, side_canopy.lay() on the
      frame's flat floor): 165 sides laid; the client's leaves stand down by drawer_of() (`bake`). Still the client's (`aloft`): ways out of a
      tree room (opening/drawn/open, ~116 faces), tree rooms smaller than their cell in a frame, the land's 19 small tree rooms (FEAT.210).
      (3) Goblin-town: cave rooms with no wall kit whose every cave neighbour wears one kit: 188 (cut_rock 109, dwarven 33, orcish 18,
      orcish_hewn 10, dwarven_ruined 9, dwarven_cut 7, elven_house 2): too many for hand lines, a rule is proposed (report); only 119252
      (layout_hand `culture: orcish`: its readings name no builders) and 119268 (layout_hand `materials` without the readings' `walls
      living_rock`, which WallKitRule.UNCUT_WALLS keeps the orcs' kit off) set; props.json.gz re-baked. Their walls are the orcs' now; the
      way north to 119279 keeps the cave kit's sand gate_rock arch (the orcish kit has no gate_rock piece: a model request, not data).
      Scratch storage/tmp/b4d2b (this branch's edge bake merged into main's edges, Python side pass): failures 0. Smokes with the scratch bin:
      architecture, side_draw (456), side_one_drawer, wall_kits green. Captures storage/p22-s34/d2b/{after,before,after-nobake}: the ring the
      same as before, gone with --hide=bake (one drawer); tree rooms leaf-walled all round (before: the near leaves faded, now they stand opaque,
      as the land's tree rooms); Goblin Junction's walls orcish. Left for D3: see the report's list (ring paths, palisade_ring per side).
    - D3 (2026-11-09, feat/67-block4, NOT landed; client and tests only; needs D2b's bake to show the rings): the client's old ring and plank paths
      are deleted: SidePieces.of()'s ring branch, ring_across(), halves_b(), drawer `ring` (DRAWERS, drawer_of()); RoomSides' ring/build_gate use;
      MapRoomView.ring_sides/ring_culture (and Settlements.ring_culture(), PALISADE_RING_EVIDENCE); LowWallRun.build_gate()/gate_of()/gate_for(), the GATE*
      aliases and build()'s `gap`; MapPresentation's per-side ring kind and side_style "palisade"; PalisadeRing.inside()/baked() and its call in
      InstanceSurround (stand() stays, palisade_inner/faces_ring stay); RoomDoors' towers rule no longer asks the ring gate's culture (palisade_ring answers no
      side, so a ring gate (3) never arises). plank_door()/PLANK_WALL: none left in src/runtime. Architecture kind retired_ring_plank (src/runtime, allowlist
      0) forbids them and the ring/gate paths; `aloft` stays. No test only tested a deleted path (none removed). Captures storage/p22-s34/d3: ring-village
      13964 and ring-dobac 18798 look the same as D2b's after (the bake's ring and gate).
    - D3b (2026-11-09, feat/67-block4, NOT landed; needs the landing's bake only, the edge facts are unchanged): Goblin Junction 119252 north (119279) was the
      plain cave arch because that way is a tunnel into a cavern (KitFace.narrows(): piece gate_rock, the cave's mouth) and the orcish kit has no
      gate_rock, so the edge kept cavekit/gate-rock. bake/side_kits.py doorless() now gives a gate_rock way in a kit with its own `gate` (same base
      family) that kit's gate file (orcish 28 edges; orcish_hewn is worked-based, so its 4 mouths in natural rock stay the cave's). Kits with no gate of their
      own keep the cave arch: cut_rock and dwarven_cut. The client's live CaveKit.mesh(gate_rock, natural, orcish) is unchanged (wall_kits_smoke). Test:
      test_a_kit_with_its_own_doorway_never_gets_the_plain_arch_in_a_mouth. Captures storage/p22-s34/d3b.
    - D4 (2026-11-09, feat/67-block4, NOT landed; block 4 summary; needs the landing's bake AND the edge bake): what the bake now
      lays inside instances (D1-D3b): doorways in the kit's own arch with the leaf hung in it, the farm house's plank door 117467 east as a stone door wall,
      nested way-in models per frame, palisade rings with their gates (6 rings) and tree rooms' leaves in frames (165 sides); walls of upper floors the window
      leaves out are no longer drawn in the air (the tent's tall dark thing); Goblin-town's walls and its north gate are the orcs'. The client's ring, ring gate
      and plank paths are deleted (architecture kind retired_ring_plank). Census on main 9518d00b7 (block 3, no INDEMMA_SIDE_PIECES): client_drawn_sides 4244 of
      38967 closed = 0.1089; tests/side_drawer_ratchet.json lowered 0.507 -> 0.114. Gallery after-pictures of main's bin: storage/gallery-block3. Final scratch
      (storage/tmp/b4d4: this branch's edge bake merged into main's edges, Python side pass): failures 0; the scratch census share is 0.1010 (3936). Smokes with
      the scratch bin all green (none removed): side_draw (456), side_one_drawer, side_drawer_ratchet, frame_state, edge_kinds, wall_kits, doors,
      door_leaf_kits, outdoor_doors, architecture, room_materials, tent_walls, cave_wall_foot, big_places. room_sides.gd's private_reach allowance 22 -> 18.
      Left: the aloft drawer (`aloft`) for ways out of tree rooms in frames (~116 faces) and tree rooms smaller than their cell in frames and on the land
      (19; FEAT.210); the S4 sweep below.
  - S4 sweep: room_borders, room_sides' side builders, room_bands' side paths, room_hedges, LowWallRun.build, EdgeLayer's barriers and
    the bake's second chooser surface_borders.border_kind.
  - Ratchets: tests/architecture_allowlist.json `runtime_edge_deciders` (3, only falls, to 0); `client_drawn_sides` (the census's
    non-bake closed sides, only falls, to 0: a contract check over the census JSON); per slice, an architecture pattern that forbids
    the retired call. Not baked by design: door leaves, discovery's lighting of an edge, a live editor edit (FEAT.205's recheck rebakes
    the touched edges).

## Handoff / resume

Updated: 2026-11-04 (Europe)
Wander (2026-11-04): land bodies (ridge, escarpment, ravine) get `wander` per room in bake/coarse_bodies.py (WANDER_ACROSS 1.5 units, WANDER_WAVE 4 rooms, 0 at run ends over WANDER_ENDS 1.5 rooms; limits ROOM_HALF/REACH_IN 6/CLEAR_HALF 4); ridge_areas() moves the strip end by it. Needs a bake to show.
Branch: feat/borders-p1 (off origin/main; pushed, not landed). Design: storage/borders-design-2026-11-03/DESIGN.md (D1-D16 yes; D15's gap test is 3D).
State: the stand-ins (src/runtime/rooms/stand_ins.gd, slice P1.3) are on main. Slice P1.1 is on the branch: `EdgeWay.kind_from` (src/shared/map/edge_way.gd,
the one kind function: hand, vertical, drawn, void, through, opening, exit, no exit), `EdgeWay.kind/kind_by/through`, `EdgeWays.sides()` (every
side of every room once, the sides with no way as CLOSED), `EdgeTable` (build, write, the T10 checker, the closed-looks-open report), the bake
step `bake/steps/bake_edges.gd` (`tools/edges_bake.sh`, about 50 s, no land bytes) and `data/world/edges.json.gz`; the client's EdgeWays reads
the file (`use_baked()`, 1.1 s) in place of computing, until an edit or relayout moves its stamp (then it computes live, the editor path).
Tests: tests/edge_kinds_smoke.gd (T10, T11 baked door once), tests/test_edge_kinds.py (T10 on the shipped file).
Not yet: the step is not in bake/release.sh or bake/manifest.py (wire it with the next bake slice); the land (coarse bodies P1.2, pieces P1.5)
reads edges.json.gz; the old client deciders stay until P2.2.
T0 report (closed reads closed), first numbers: the boundary-kind proxy only (no geometric gap test yet, that is P1.5): see the P1.1 report.
P1.2 (2026-11-04): bake/coarse_bodies.py done and wired, NOT baked. Chains (closed sides sharing a corner and storey, split at T/crossings), shapes, the read
behind (free depth, mapped room, 3D drop >= DROP_CLOSES 3.0 and plate gap < GAP_LEAST 6.0 hand the edge to the fine pass), the chooser (hand, town_wall,
ruin, forest, marsh, ravine, escarpment, ridge, none), land bodies as `ridges` records appended to land_extras in world_bake.fine_field_stage (ridge_areas
takes them; `trench` = a ravine, a min area), masses.json (ForestBand's band rule plus chain forest/marsh cells), `coarse`/`coarse_why` on the edges
(written to the out folder's edges.json.gz). Wired: `--edges` of world_bake, recipe.inputs step 4 (tools/edges_bake.sh --out), release.sh, manifest
(ARGUMENT_INPUTS, GODOT_CODE, OUTPUTS). Tests: tests/test_coarse_bodies.py (C1-C5, D15 3D gap, band vote). Scratch report over today's edges:
storage/borders-p1/coarse-report.txt. town_wall and ruin are record-only bodies (a coarse mark; their wall run is P1.5's pieces); settlement enclosure
gates are the OPENING edges already.
Unverified (first full bake will show): room-id keys of world_bake's `height` match the map's ids; ridge/escarpment strips on mapped gaps use cells 0.75;
masses ignore the mountain/steep factor (no land_at in the Python step); coarse bodies do not yet keep 3 units off corridors (C2 is by no mapped
room/road/water on the band; the solve keeps plates and corridors hard). Game side: ForestBand stays ON until P1.6 draws masses.json; delete it then.
Next action: the full release bake (own job), then P1.4 (side_compose).
P1.2 fixes after the first full bake (2026-11-04): a ridge/escarpment crest is per room (`crests`: the room's own floor plus a rise that wanders
along the run, never above RAISE[1]) so a climbing run no longer rises 50-100 over its valley; no land body over a mapped water room or within
BANK_REACH (3, bake/mountain.py) cells of one (handed on, why "water bank"); a ravine's `trenches` never go below sea level or the water beside it,
under RAVINE_LEAST (1.0) it is handed on ("ravine under water"). Not re-baked: the next bake checks the water ratchets and verify "open-water sides".
bake_edges.gd is NOT in GODOT_CODE: adding it reaches 114 files against the ceiling 112 (it pulls two files, not one).

## Older handoff (2026-10-18, height/borders A, B, C)

Updated: 2026-10-18 (Europe)
Branch: height/borders (from height/step4 8137e0240). Commits: c98ade99c (A), cbe9ce8a7 + a78571643 (B), 483c77d23 (C).
Implemented:
- A, the land: tools/surface_bake.py border_relief() after the solve (ridge, step lip, bank, gully, stream bed; crest >= 1.6 off the
  cell line; let down at plates, corridors, cuts, wet ground, 6 units round water plates; exit sides open). surface.json `borders`
  holds a letter per side. Release bake: 9719 sides by the land, 181 too tight; walked cliffs, steep walks, cones, plates and
  corridors unchanged against bake2; fins 2 -> 66 by design; affinity 1.03 -> 1.05. Grid sha256 832b5159b454537a...
  (storage/height-field/borders/height_fine.bin).
- B, density and bands: TerrainDressing.border_weight() (growth toward closed sides, thin at the middle and exits); the shader mixes
  paint_classes in patches across the band between kinds.
- C, accents: RoomBands.build_land_border() by place and words (ACCENTS), gaps at exits (ACCENT_GAP 5.6 in the room's frame),
  Placement SLOPE/LEVEL, off every cell line.
Validation: tests/borders_smoke.gd (5 places, 961 views, 0 bad), architecture_smoke ok; height_invariants and placement_contract:
see the branch's last commit.
Next action: the user's look at 8209, 114495, 11602 (Tharbad South Gate), 114296 (Densely Forested Corner), 12407 (Marshy Ground).
Blockers / unverified: shader change not seen in Forward+/Compatibility (no captures); marsh (SHALLOW) sides get no relief (water
class in the bake), only reeds and paint; a bent corridor may still pass near an exit side's flank pieces.

Update 2026-11-04 (borders-p1, look 1, A Valley 15239): coarse strips (ridge, escarpment) carry per-room `avoid` rects and `caps`
(bake/coarse_bodies.clear_of): never lift a mapped room's plate or its 1-cell skirt, an exit side keeps a 2-cell gap (3 cells out), the crest
near a room is capped at its floor + RAISE[1] over 2 cells, and the walls lean back (SLOPE 1, a toe of RAISE[1] outside the strip;
surface_window.raster_areas); where two strips meet the higher wins. Needs a bake. Tests: tests/test_coarse_bodies.py ValleyRing.

Update 2026-11-04 (borders-p1, ravine parked): the chooser no longer picks `ravine` (coordinator decision): those chains go to the fine pass with
coarse_why "ravine parked (water-blind)" (bake/coarse_bodies.py RAVINE_PARKED). Reason: the coarse water guard (wet_near, ravine_depth) sees only MAPPED
water rooms; baked streams and ponds come later in the bake, so bake 3's trenches cut dry pits beside them (4 clusters, R1/R2/R8 ratchet points). The
ravine code (fit_edge, ravine_depth, land_records `trench`) and its tests stay and are tested directly. Ravines come back once the coarse pass can see
baked water (water.json reaches/levels), or as P1.8's fine gully/bed cuts. Test: test_chooser_never_yields_ravine. Needs a bake.

S4 K0 (2026-11-09, feat/67-s4): a closed side whose baked edge kind is `open` (the room across has the exit, this room none: open floor, nothing to close)
now has census drawer `open` (SidePieces.drawer_of(), DRAWERS), owned like `bake` and `city`, so it is not counted as client-drawn. Shipped map
(block 4, main 2a9aafac3): 431 sides moved (land 309, small 16, local 106); client_drawn_sides 3939 -> 3508 of 38967 (0.0900), ratchet ceiling 0.114 -> 0.095.
The planner's 690 "O" faces were 675 distinct sides; about 244 have an exit of their own that way (a one-way exit leading elsewhere), so they are
sides with an exit and stay in `ways`. side_one_drawer_smoke (g): nothing is built on an `open` side (no bake piece, no old builder's node); a cliff top's
SeaCliffs face (room-owned ground down to the sea, like RoomFaces) is the one node found there and is not a course. Plan: storage-notes/p22/S4-PLAN.md.

S4 K1 (2026-11-09, feat/67-s4): no code change; the plan's premise did not hold. Of the 129 L5 sides, 123 are in the header's `faceless` (bake/side_pieces.py:
the raised land closes them by steepness alone, no cut face: MAPEDIT.523, kept out of `land` and so out of the bake's, until P1.8 gives them a face): 78 under a
ridge, 45 under an escarpment. They are `bodies` keys but have no listed edge (no piece), so relabelling them `bake` would make the old builders stand down on
sides the user saw missing. No double drawer: side_one_drawer_smoke on 549:south and 1473:east shows `no_record` with no node of any drawer (nothing is
built). The other 6: three `hand` ridge sides (8211, 8238, 8258), one forest side (110852:east), two more with no body. Real fix is P1.8 (a face for a
faceless side) or the owner deciding that steepness alone is the land's; the ratchet stays 0.095 (3508 of 38967 = 0.0900).

S4 K2 (2026-11-09, feat/67-s4; needs the bake): a composed side whose pieces all fall is no longer dropped silently. bake/side_pieces.run(): a
twin edge (two rooms on one line, `same_as`) and a side a town wall empties go to the header's new `held` {key: twin|wall}, which SidePieces
marks closed (the old builders stood a second border over the twin's pieces); a side steep land closes after footing dropped every piece, and a
hand-layer ridge side, are `land` where a cut face shows them, else `faceless`; a tree room's side keeps its canopy. The rest get a named reason
(`why`). T0's listing (side_checks.listing(), side_frames.listing_of()): every closed side, land and frames, not city/interface, by pieces, a
list or a reason; reported in the bake log and the header `listing`, held by tests/test_side_listing.py against tests/side_unlisted_ratchet.json
(each reason only falls, `unlisted` 0; not a bake failure yet). Scratch pass on block 4's inputs: unlisted 0; census 3505 -> 3385 client-drawn
(-120: twins 101, land 15, wall 4). Causes and the S4b leftovers (B7): storage-notes/p22/S4-PLAN.md "K2 result".

S4 B1 (2026-11-09, feat/67-s4; needs the bake): no composed side is dropped any more. Cause: side_compose plans the sides before the planes stage;
closed_sides (the last letter pass, on the final land) then took the cliff letter C off sides where the land shows no face (752 sides: no point of the
profile steps), where a side fact's height is not held (170), where rule 4 sees a walked exit between the two rooms (174) or a boulder slope (23), and
side_pieces dropped every such key (opened_dropped): no exit crosses them, so the client's old land border drew rocks or a hedge there. Now
side_pieces.run() re-composes those keys (`flat`, side_compose.on_flat(): the candidates with no drop and no face kind, FACE_KINDS cliff_face/earth_bank/
ledge; a face kind's secondary goes, a ridge's `fine` and an opening's enclosure take a kind with no face) and lays them like any other side; T0 holds
(0 failures). The listing reason `opened_dropped` is gone (ratchet row 0); 88 body sides once listed `land` with nothing closing them are now laid.
Scratch pass on block 4's inputs (storage/tmp/s4b1): 1028 keys laid (cliff_face 193 -> 0 off the city: bank 299, steep_hillside 171, bramble 75,
drystone 41 ...), failures 0; census on the scratch bin 3385 -> 1669 client-drawn (0.0428 of 38967). side_draw_smoke and side_one_drawer_smoke
learnt K2's `held` (a twin is drawn by its twin's pieces; SidePieces.held). Captures storage/p22-s4/b1/{before,after,pairs}.

S4 B2 (2026-11-09, feat/67-s4; needs the bake, not the edge bake): the world's rooms off storey 0 (cellars, caves under the land, attics, upper
floors: FIX.411 keeps them off the land) get their kit walls from the bake: side_frames.world_storeys() lays each storey and deck as a frame's storey
(lay_storey(): side_kits' walls back to back on the rooms' own floors, corner posts, the looks table, a way through with its doorway), in the world's
frame at that storey (tile rows [tx, ty, first, count, 0, storey], z off the storey's level); SideDraw shows the world's land at storey 0 always
and a world storey off it while the window draws it (MapWindow.storeys_drawn()), and SideKitDraw judges a wall's fade at its foot (a cellar's walls
stood a storey under the tile's level and never faded). A kit side whose one face is a full room with facts and whose other is not
(side_kits.lone_face(): a room with no facts across, a room drawn smaller than its cell, another storey or frame) gets that face's wall alone, its
outer face plain: under the edge's key where the room across is a full room (it closes both), else the face's own key (the small room keeps its own
side). New listing reason `small_room` (a side of a room drawn smaller than its cell: FEAT.210's, by design until then); `indoor_body` (8) were all
such rooms (the ruin cellars 105509-105511, 17758/17759 are drawn smaller than their cell). Scratch pass on block 4's inputs (storage/tmp/s4b2):
failures 0; 140 storey kit sides laid (storey -1 97, storey 1 43), 11 lone walls on the land (9 laid, 2 in a way); listing kit_client 51 -> 0,
indoor_body 8 -> 0, plate 853 -> 54 (left: frame rooms with no kit facts, B4; ~33 sides of storey-0 INDOORS/HILLS rooms whose composed course is
refused as plate and have no kit facts), small_room 742. Census on the scratch bin 1669 -> 1482 client-drawn (0.0380). side_one_drawer_smoke reads
a face's own key (SidePieces.key_of()) and visits 761 (a storey under) and 11350 (an Attic). Captures storage/p22-s4/b2/{before,after}.
S4 B3 (2026-11-09, feat/67-s4; needs the bake, not the edge bake): the premise (a world room's side with its other face in an instance) did not hold: no
such edge exists (none of the 131 `local_space` sides has a face in an instance). They were 102 plain closed sides (no kit facts) of the world's rooms off
storey 0 (dips and pools below the land, an upper floor), which the land's compose does not take (off_land) and B2's world_storeys() laid only kit walls
for (storey letter "kkkk"), plus 22 sides of frame rooms a village's palisade ring stands on (letter "r": the ring's pieces are the side) and 7 sides of
the rooms of a tree-top space. Now side_frames.world_storeys() gives those rooms the course letter (STOREY_SIDES): a side with kit facts keeps its kit
wall (kit_edge()), the rest gets the land's course at its storey under its own face key, one drawer; the client stands down by the key as B2. The ring's
sides are listed as `ring` (owned, ringed_sides()). Scratch pass (storage/tmp/s4b3): failures 0; local_space 131 -> 7 (the tree-top space's, FEAT.210),
ring 28 (22 + 6 from plate), plate 54 -> 48; census on the scratch bin share 0.0380 -> 0.0356 (1389 of 38967). Ratchet rows: local_space 8, plate 51,
`ring` owned. Captures storage/p22-s4/b3/{before,after}: 6923 Dark Dip (boulder row and bramble for the loose brush), 12825 (field fence and a stone wall for
boulders and hedge); no double seen.
S4 B4 (2026-11-09, feat/67-s4; needs the edge bake AND the bake): the plan's F4/F1 (frames' faces with no kit facts) were by then the T0 rows `plate`
(48) and `frame_left` (51). Causes: (1) a room MMapper calls INDOORS that the game draws under the open sky (MapPresentation.is_indoor() false: the
deathtraps' falls, Above the Clouds 38006-38008, A Valley FAR down 8547, Ost-in-Edhil's 119439-119442; rooms the overlay gives the sky, 5812, 113247)
has no kit facts (a "rock" side not under a roof is no building's), and side_compose called its side a plate's by terrain alone, so side_pieces and
side_frames refused the course: the room's old rock band drew it. Now the edge bake writes `outdoors_a`/`outdoors_b` (KitFace.outdoors(): one reading
of the room's sky for bake and game) and side_compose.plate_pair() is false there: the land's course is laid (a dry-stone wall and fence round Above
the Clouds, boulders by Ost-in-Edhil's falls, a dry-stone wall round 5812). (2) twins in frames (two rooms of a frame on one cell line) were not
`held` as on the land (K2): lay_storey() lists them and the header carries them. (3) a land room on a cell line with a small room's plate side
(the small room keeps its own walls) had only that twin's record: side_pieces.small_twin() lays it with its own key. (4) the rest are by design and
named: `no_destination` (an exit to a room the map lacks: the room's way out) and `eased` (the edge bake's `eased`: the ground eases across, the
map's opening; the windmill 113703/113704). Scratch pass (storage/tmp/s4b4, edge bake merged into block 4's edges): failures 0; plate 48 -> 0,
frame_left 51 -> 0, no_destination 20, eased 2; census on the scratch bin 1389 -> 1282 client-drawn (0.0356 -> 0.0329; tree rooms of frames
under the sky now the bake's canopy, 16). Found, not changed: a deathtrap whose side reads "stone" gets a building's room-high kit wall (built_room()
by terrain): Q2 would make it a field wall. Captures storage/p22-s4/b4/{before,after} (clouds, catacombs, ostinedhil, dunland, windmill unchanged).
S4 B5 (2026-11-09, feat/67-s4; needs the edge bake AND the bake): (1) `kit_in_way`: a kit wall whose whole run stood in another room's way (two rooms on one
cell line: the Trollshaws tower 17767-17770 stacked in the Old Kitchen 5994, its east wall on the kitchen's doorway to the Livingroom 5995; 6562, 37909 ...)
was left to the room, which drew it whole across the doorway. side_kits.lay() now leaves the way clear: a gap where the way crosses the line (crossing(),
snapped to the half wall), half walls against it as a kit doorway's but no doorway piece (gapped_slots()), widened until T3 holds; [] only for a bridge's
way, a way off the line or along it (gaps over half the side, GAP_MOST), or a side that is itself a way through. 21 such walls laid, listing kit_in_way
23 -> 0 (ratchet row 0); the two "Under the Causeway" rooms and the two canyons went to (2); 13669:west (Mountain Bridge, a bridge's way) is the land's.
(2) Q2 for rooms MMapper calls INDOORS under the open sky: KitFace.of()'s `built` honours outdoors() (the edge bake: 394 edges, cause building -> stone
on 394 faces, nothing else), so their stone side between open rooms, or to nobody, is the low field wall; side_kits.grounded() keeps the building's wall
where the field wall cannot stand (a tower's top or battlements over another room: a deck or storey off 0, a plate; a room under a coarse body). 269 sides
change from the room-high kit wall to the land's course (dry-stone wall 260, bramble, shore, a little cliff face: the deathtraps' Canyons 6584/119703,
Under the Causeway 95762/99350), 8 ways through such a side lose the kit's arch (open floor or a gap, as any stone way between open rooms).
(3) Frame residue (plan F2/F3/F5/F9) in the closed-side listing: kit_in_way 0, frame_left 0; left by design no_destination 19, eased 2, local_space 7
(FEAT.210's tree tops). Not closed sides: ~270 ways through kit walls in frames lay nothing (the room's arch or gap; census `ways` opening), a later step.
Scratch pass (storage/tmp/s4b5, edge bake merged into block 4's edges): failures 0; census on the scratch bin 1282 -> 1260 client-drawn (0.0329 -> 0.0323).
Captures storage/p22-s4/b5/{before,after}: tower-west (the kitchen's doorway now open through the tower's wall), canyon6584, canyon119703 (battlements ->
S4 B7 (2026-11-09, feat/67-s4; needs the bake; side_compose gives hand/forest/marsh body sides their own `fine` kind): (1) `emptied` (110852:east, a forest band
wholly under the river Celebrant; 8479:south was already laid by B4/B5): when every piece of a forest or marsh band falls, the side is laid again with its own
course (side_compose's `fine`, the shore for a water room) as a ridge that stands back is (side_bodies.body_of() "stands_back"), the dry bank beyond taking it
(counts emptied_made_fine 1). (2) `hand_open` (8211:south): a hand ridge the land does not close gets its own course (bank) the same way. Both ratchet rows 0.
Scratch pass (storage/tmp/s4b7, B5's edges): failures 0, listing without emptied/hand_open, census 1260 -> 1258 client-drawn (0.0323). Captures storage/p22-s4/b7
{before,after}: 8211 (a short stone line on the bank), 110852 (the east bank is out of the view). (3) Ost-in-Edhil falls 119439-119442: NOT fixed, diagnosed. T9's
sampler is the world's water sheet (Ground.sheet); the sheet has no water anywhere within 20 cells of them (the dark strip is no sheet water: it stays with
--hide=water, and with the rooms hidden it is the hole in the land under the miniature, the undrawn deathtrap cells), and the frame's flat_ground
(side_frames.flat_ground) has no sheet at all, so no piece of any frame or storey is checked against water or a pit. Needs the facts of which frame rooms are
falls/water (fall_cells are not in the bake's inputs) before a rule can keep the rim's pieces on the dry rim.
dry-stone wall and bramble on the rim).

S4 B8 (2026-11-09, feat/67-s4; client only, no bake): standing in a cave a storey below the land (99388 under 99384), the land's hedges, trees and banks floated in the
dark round the cave: SideDraw.follow_frame() added storey 0 to the world's storeys drawn whatever the window said (the fault is on main too). It now shows exactly
MapWindow.storeys_drawn(), the rule the land and rooms use; tiles are only hidden/shown (switch 0.004 ms, none rebuilt). An attic (11350) keeps the land as before
(captures identical). Rule in side_draw_smoke check_land_hidden: player storey -1 under the land, no storey-0 tile visible; back on 0, all show. Captures
storage/p22-s4/b8/{before,after}.

S4 B9 (2026-11-09, feat/67-s4; needs the bake): round the courtyard miniature of the ruin 105508-105512 (drawn in cell 476,-126) the banks read as a
pale snake with fingers across its floor. Cause: the three land sides round that cell (105507:east, 105495:south, 105483:west) are a ridge body's sides
where the ridge stands back (the land does not close them), so side_pieces laid the side's own fine course (bank, ditch) on the BODY's frame: a band
-0.5..6.5 units deep (side_bodies.BAND_DEPTH, the mass of a forest or ridge) with a wander of 0.35 of it, so the mounds strayed up to 6 units off the
line and the bank mesh linked them into strands across the cell. Now side_bodies.fine_geo() gives such a side a fine course's band
(side_compose.band_depth(), the one rule the composed sides use: 3-6 units, split across the line) on the same line and chain wander; T0 holds.
World-wide 905 such sides re-laid (17454 -> 17239 pieces; 6490 bank/ditch mounds on 505 sides); listing and census unchanged (0.0323), failures 0.
Rule: test_side_pieces StandsBack (every piece of a ridge side laid with its own course lies inside a band no deeper than DEPTH[1]). Left: the
banks now ring the miniature along its cell's edges; whether a land side facing a miniature's footprint should lay anything (as round a town's) is
open. 17758: no bank there today (only 5 nearby sides re-laid). Scratch note: S4's scratch passes never loaded the wall kits' table
(side_kits.use()), so frames' kit walls fell back to looks and side_draw_smoke counted 270-272 checks (one per kit mesh named) where the store's bin
gives 456; with the table it counts 448. Captures storage/p22-s4/b9/{before,after}.
S4 B10 (2026-11-09, feat/67-s4; needs the bake): the census's "bake pieces but client-drawn" sides were 296 (181 edges), not 33 (the count had grown with
B5-B9). Cause: SidePieces.of() leaves a whole edge out when it carries a non-course role (`join`, `enclosure`) and a room of it is not framed_here()
(drawn smaller than its cell, or placed off the plan cell); the bake laid gate joins on closed sides beside such a room (214 sides of small rooms, 77 of
full ones across from them). Now lay_side(plain_joins) lays those joins in the course's own role (core) when a room of the edge is in world["unframed"]
(side_frames.unframed_rooms(): small rooms, and rooms the table places neither in the world nor in a frame), and an opening/drawn edge touching a small
room (whose doorway is on the room's own side) is not laid, listed small_room. Census 1258 -> 970 of 38967 (0.0323 -> 0.0249); small_room row 745 -> 709.
Left (10 sides, 6 edges): 7530|7611 and 8260:east (rooms the table draws full size, the client's layout smaller: stale edge table vs overlay scale),
and two Portal ways (8640|77002, 2136|116135) between frames whose enclosure the client leaves to the rooms. Scratch recipe: B4_EDGES=storage/tmp/s4b5/edges.json.gz
B5_KITS=1 with run_full2.py (world["unframed"] set; copy in storage/tmp/s4b10/run_roles.py).
S4 B11 (2026-11-09, feat/67-s4; needs the bake, the edge bake unchanged): the ~270 ways through kit walls in frames that laid nothing were all rooms of
MUME's CITY sector inside instances (halls, kitchens, bedrooms of Rivendell, the Grey Havens, Bree...: 208) or within the city margin of one (59). The
frame's pass took the land's city rule: a CITY room's ways were skipped as the city's but never listed (the header's `city` kept only closed/void/opening
kinds), and the margin (`interface`: nothing drawn) took the kit walls of buildings beside a CITY room: 541 frame walls drawn by nobody (Angmar's
Ceremonial Hall 102815 stood with no south wall, sky under its ceiling). Now (1) the margin never takes a kit edge (side_pieces.run(): a building's wall
and its way are laid; the margin stays the land's courses'); (2) a way through a CITY room's kit wall is listed `city` whatever its kind (the S3.2 rule:
the city's own rooms draw their walls and ways in its space; laying them would be the user's call, Q for the morning); (3) a way EdgeWays calls through
(R2: a road, water) in a kit wall of a frame is laid as on the land (side_frames.kit_edge(): `through` refuses only closed/void); (4) a gate in a frame's
low field wall (decide() 'field') is framed by the land's code (side_frames.field_way()); (5) a way through one face's kit wall onto a full room with no
facts on the same line (a house's door onto a street, a cave's mouth onto a platform) is that room's wall alone with its doorway and entrance row
(side_kits.lone_face(way=True), planned so in side_compose.plan_openings(), side_pieces.run()). Secrets stay unframed (D4). Scratch (storage/tmp/s4b11,
B5's edges): failures 0; frames' kit ways laid 1695 -> 1834, the 274 "left in a way" -> 7 (closed: 4 faces with no composed record, 3 void plates);
census: closed city 3667 -> 2954 (713 to the bake), client_drawn 970 -> 965 (0.0248), kit ways in frames drawer `opening` 1037 -> 516 faces. Left in
`opening` (by design): ways to a room of another frame, storey or the world (Portals, instance doors, stairs: ~650 edges, D1), to a room drawn smaller
than its cell (FEAT.210), one-face ways off the line (16), open ways in a field wall (open floor). Rules: test_side_frames KitWalls (through way, lone door,
city margin, field gate), test_side_kits Lone. Captures storage/p22-s4/b11/{before,after,after-open}: angmar-hall (wall now), angmar-door, moria-hall-way
(the room's arch -> the kit's gap), moria-door (a secret: wall whole), rivendell-door (unchanged, leaf opens in the arch), cave-passage (752: wall and mouth).
S4b B11b (2026-11-09, needs the bake): a leafless way (a road, water, plain, even with the words' archway prop) through a kit wall is the KIT's doorway piece when the kit has one (side_kits.doorless()), not the bare gap B11 left (Moria 37228 east: the defiled kit's gate); a kit with no doorway of its own keeps the gap. Scratch: failures 0, 37 frame ways changed (Moria 25, Bree 7, 5 others), the land pass unchanged; capture storage/p22-s4/b11b/moria-hall-way.png.
S4b B6 (2026-11-09, feat/67-s4; needs the bake, the edge bake unchanged; the user 2026-11-09: "in general all sides are decided and drawn in bake"):
a city keeps only its OUTER walls, gates and entrances (bake/side_city.py own_keys()): every edge of a town_wall chain; a way between two frames (the
edge table's frames_of(): an instance's way out); a city room's side under the open sky facing no room or a room of the open land (neither a city's nor
built: CITY, INDOORS, KitFace `roofed`), with its gates (Bree's wooden gate 117094 west, capture unchanged); and a CITY room's side where its area
states the town's edge (regions.json `town_edge`, town_edges(): MapPresentation.outer_side()'s rule, under a roof too: Rivendell's and Valinor's low
garden walls stay LowWallRun's). Every other side touching a city is the bake's, laid as anywhere else: between two city rooms (Fornost's and the Grey
Havens' inner walls, a settlement's hedges and rocks), a roofed city room's walls (halls, kitchens, bedrooms), a side towards a built room (Bree's
houses on its lanes), with their doorways (DoorArch holder, entrance rows; leaves the room's, D4 secrets whole). The interface is unchanged
(near_keys() minus every edge touching a city). A frame's storey keeps its own answer only where the land pass agrees (world["city_own"]; a landmark
room the frames laid before stays laid). The client needs no change (the header's `city` shrinks; build_side() stands down where SideDraw draws).
Scratch (storage/tmp/s4b6/f, B5's edges, B5_KITS): failures 0; 1266 more keys laid (frames 1209), none lost; census `city` 2954 -> 1751 (land 692,
small 145, local 914); client_drawn 965 -> 1045 (0.0248 -> 0.0268): 80 sides of rooms drawn smaller than their cell (FEAT.210's class, their own
builders as before, no longer listed as the city's) and 1618:west|1619:east (Rocky Crag, natural_city: KitFace gives it no facts; listed `plate`).
Smokes with the scratch bin green: side_one_drawer, side_draw, side_drawer_ratchet, doors, door_leaf_kits, wall_kits, fornost_ruins, town_sides,
barrier_openings, big_places, architecture, buildings. Removed as outdated (they measured the room's own meshes on sides now the bake's):
town_sides' Lighthouse 1648 west/north wall check and its FIX.65 named-opening cases 102568 W, 3902 E, 1686 S, 1685 N; tests/roof_fit.gd takes the
bake's wall top (SidePieces.wall_top()) as the roof does. Rules: test_side_pieces SecondLook (a city keeps only its outer walls, gates and entrances;
a stated town edge; a hedge between a settlement's rooms is laid), test_side_frames KitWalls (a building's wall and way beside a city room are laid;
B11's "the city's way is listed" removed as outdated). Captures storage/p22-s4/b6/{before,after}: fornost-ruins, barracks (Bree), greyhavens-room,
laboratory, lighthouse (kit walls and arched doorways where bare gaps or the old walls stood), bree-gate (unchanged), rivendell-hall. Left (pre-existing,
ticket): the bake lays a frame edge along room a's whole side (side_pieces.geo_of()), so where a room wider than a cell meets several rooms across
(114 laid frame edges, 19 of them new here: Rivendell 8037:south|8040:north) the wall and its doorway stand off the shared stretch; clipping to the
shared stretch broke T3/T7 (kit walls and entrance rows assume the whole side), so it is its own step.

S4 fix after the s4-1109 release bake (2026-11-09, feat/67-s4): its listing failed the ratchet on `plate` 1 and `small_room` 767. The plate side was
1618:west|1619:east (Rocky Crag beside the Fishing Pier): FrameGeometry gives both faces the rock kit's letter "k" (cave_masonry(): a town's natural
ground, MAPEDIT.37) while KitFace.of() gave natural ground no facts (an S3.2 exclusion from when the city drew its sides; B6 made this side the bake's),
so neither the frame's course nor its kit laid it. KitFace.of() now gives natural ground its facts (cause "cave", the rock kit's face): the edge bake
changes 6 edges (the crag's, Small Cove's, Small Pond's; their outer sides stay the city's), the side is laid (11 kit pieces), plate 0. small_room
set to the bake's measure, 767 (B6's city sides of rooms drawn smaller than their cell). Rule: waterfront_smoke (both faces' rock kit facts).
Scratch storage/tmp/s4fix (B6's recipe on a fresh edge bake): failures 0, listing plate 0, small_room 767.

S4 D1 (2026-11-09, feat/67-d1; client and tests only, no bake): the deletions found almost every old builder path still drawing a side the bake
does not. Census on main c3228eaf5's shipped bin: client_drawn 1043 of 38967 (0.0268; ratchet 0.095 -> 0.0318); the listing rows lowered to the
header's (local_space 7, aloft_unlaid 5, no_destination 19). Each room with a non-bake side built alone, build_side()'s branch recorded per side
(scratch: storage/p22-d1/D1-USERS.txt; the probe needs temporary metas in RoomSides.build_side() and RoomBorders.lay_plan()). Who still draws:
(1) small rooms (FEAT.210): 826 closed sides (kit walls 789, land border, inline runs, LowWallRun, leaves) and ~1000 of their ways;
(2) a city's outer sides (1751): kit walls ~520, LowWallRun ~200, the natural sides' every plan (land 85, hedge_run 20, band 16, fence 9, inline 2);
(3) not small, not a city's, so blocking the rest: a side the land closes by steepness alone (`faceless`, 129: the land border lays accents on 58,
P1.8), a Portal's way in (a way between two frames the bake frames by neither: ~1000 exit sides, kit 674, land border 204, band 108, the free door's
plain box 25; 14 closed), ways through kit walls with nothing on the line or an R2 through-way (~130), a named door or enclosure kept open (~70),
tree rooms on the land with no bake canopy (25, leaves), sides facing a small room (13). So build_side()'s non-city, non-small reach, RoomBorders'
land border and plans, RoomBands' side paths, RoomHedges.hedge_run, EdgeLayer's barrier half, LowWallRun.build, FaceDressing.dress and
border_kind all keep users and stay (comments unchanged); none has a function without a caller. Deleted: the sphere blobs build_side() stood on a
rock or hedge side with no nature pack (no side reached them; architecture `retired_side_blobs` 0). side_one_drawer_smoke: (h) no node of the
room's own builders on a `bake` side wherever the room is drawn; (i) a closed side no final drawer owns is a small room's or faces one, else a
`faceless` side (SidePieces.faceless, read from the header) or a way between frames. Captures storage/p22-d1/{before,after} (hedge 2964 east,
Bree's gate 117094 west, Fornost 3967, the small room 2227, Moria 34062): identical. Next for the deletions: the bake's step for (3) (frame
Portal ways in; P1.8 faces for faceless sides; tree rooms' canopy on the land), then FEAT.210, then the city's outer natural sides (if baked).

S4c C1 (2026-11-09, feat/67-s4c; needs the landing's bake, the edge bake unchanged): Portal ways in. A way between two frames (an instance's door
onto the world, one instance into another) has its faces in two places; the land pass laid the world's face under the pair's key, which the client
drops (SidePieces.framed_here(): no frame holds both), the frames skipped it (way_edge(): both rooms in the storey), and lone_face() refused a way to
another frame (D1's "ways to another storey, frame or the world stay the rooms'"), so the old builders drew every face. Now bake/side_portals.py
split() makes each such way two ways of one face (keyed "room:dir|", side_frames.face_key(), with that face's facts; `across` names the room across),
used by side_compose.extras()/main(), side_pieces.extras()/main() and side_frames.lay_all() (lay()/lay_frames() take `edges`): each face is laid by
its own frame's code, the land pass on the land, lay_storey() in an instance or a world storey off 0. A kit face is its kit wall with its doorway
or mouth and the entrance row (DoorArch hangs the leaf); a face without kit facts the course with the gap (a portal lays no frame, D5 answer 6);
a way-in model's face keeps its model (entrance "model"); a secret's wall is whole (D4). In a frame, a ROAD/water way (`through`) and a stone side's
field way of one face are framed too (course_way()/field_way()), and an open room's stone face whose other face is a building's or a cave's wall is
that wall, room high (side_kits.across_of(): the pair's verdict; in frames only: on the land an open field keeps its course with the gap, a wall
there stood alone in the field). Not split: a way touching a small room (FEAT.210) or a city room (the city's entrance). Scratch
(storage/tmp/s4c1/{base,d}: the store's edges, side_pieces.main's recipe, run.py): failures 0, listing unchanged (unlisted 0); 562 split ways,
1124 faces: 1059 laid (608 in frames, 451 on the land), 65 left: 24 world faces in a city's margin (interface, C5), 18 ways out of tree rooms in
frames (`aloft`), 11 open R2 through-ways (C2), 7 courses whose pieces fell (water rooms, Tharbad), 3 Rivendell-2 lower-storey faces of rooms wider
than a cell (kit in another way), 2 ring gates. Census (INDEMMA_SIDE_PIECES, closed): client_drawn 1043 -> 1022 (0.0268 -> 0.0262), no_record
1019 -> 996; 3 closed sides of rooms the client draws smaller than the table says (8231 S, 8257 N, 8321 S, the stale-table area of 8260) now carry
a framed portal face's join and turn `opening`. Exit sides: bake 11632 -> 12662, door 1073 -> 636, no_record 365 -> 191, opening 67336 -> 66917.
Smokes with the scratch bin green: side_one_drawer, side_draw, side_drawer_ratchet, doors, door_leaf_kits, outdoor_doors, wall_kits, edge_kinds,
architecture. Rules: tests/test_side_portals.py. Captures storage/p22-s4c/c1/{before,after}/{shut,open}: the Roadside Alehouse (157 east on the land:
its model; 778 west inside: the bake's kit wall and arch, the leaf opens in it), Silglin's laboratory from Rivendell's garden (101336 north: the
building's wall and arch as before) and inside (103028 south), the Muddy Pool's cave mouth (637 west: model; 638 east: the cave kit's mouth), the
road door 2125 north (the low wall now has the way's gap). Seen, for FEAT.144: 32 doors in a portal face that is a course (23 in frames, 9 on the
land) hang their leaf in the course's gap with nothing round it.

S4c C2 (2026-11-09, feat/67-s4c; needs the landing's bake, the edge bake unchanged): ways through kit walls with nothing laid on the line, and
R2 through-ways. Of D1's open ways the bake left (102 edges: a face with kit facts or a side the rooms drew), by why: (1) the two faces stand in two
STOREYS of one frame (59: a stair's base beside the hall a storey down, Moria's levels, the Last Bridge's tower), neither storey holding the other's
room, so both were the rooms' kit walls (some walled shut); (2) a LONG way through one kit face (11: the room across a cell or more off, which
side_kits.lone_face() refused); (3) an open way through a stone side between two open rooms (8: decide() 'field', open kind skipped: the
orc outpost's trail); (4) a through-way (EdgeWays R2) across a face whose closure is rock or hedge (13 on the land, with C1's open R2 faces):
open kind, so no plan, and the land border drew rocks round a gap. Now bake/side_portals.py splits (1) and (2) into two ways of one face as C1's
(apart(): two frames, two storeys of a frame, a long way through one kit face; never on a side another way of the room shares, never a small room's,
a long way never a city's), each laid by its own storey's code: the kit wall with the kit's doorway or mouth (B11b) and the entrance row, a secret's
wall whole (D4), the other face its course with the gap where it has one. side_compose.open_framed() frames an open way through a field wall
('field': the low wall's gap) or across a face's course (R2: the course with the way's gap, kept open; named arches flanked by entrance_rule() R2),
on the land and in frames (side_frames.way_edge()/course_way()/field_way()); T7/T8 hold them as any way; SidePieces.of() keeps an open way the bake
framed with an entrance row. Scratch (storage/tmp/s4c2: the store's edges, run.py): failures 0, listing unchanged (unlisted 0); 79 of the 102 laid;
203 keys newly laid (also 48 door/named-opening and 16 Portal faces between storeys, C3's and C1's class). Census (INDEMMA_SIDE_PIECES): exit sides
bake 12662 -> 12855, opening 66917 -> 66774, door 636 -> 609, no_record 191 -> 170; closed client_drawn 1022 -> 1021 (0.0262). Left (23): ways of
tree rooms (7, C4/aloft), a side with no facts and nothing on the line where the room's kit builder still stands pieces (5: 14428, 38030, 111192;
the client deciding again, for D1), one side met by two ways (5: 2024, 2094, 41092, 60814: the whole-side ticket of S4b B6), a city's margin (2:
Bree 117626, Lorien 21973, C5), a small room (17782, FEAT.210), open floor nobody draws (2), the river bottom 11800 south (rock closure on a line the
edge bake calls empty, not a through-way). Rules: test_side_portals ApartInOneFrame and OpenFramed, test_side_frames KitWalls field open way.
Smokes with the scratch bin green: side_one_drawer, side_draw, side_drawer_ratchet, doors, door_leaf_kits, outdoor_doors, wall_kits, architecture.
Captures storage/p22-s4c/c2/{before,after}: cave-mouth-7582-south (walled shut -> the cave kit's mouth), building-arch-5587-north (whole wall ->
the arch; the room across is a storey up, so the arch looks out on the sky: the frame's layout), r2-crack-8290-east and r2-stile-116797-south
(the rooms' rock stacks -> the bake's course with the way's gap), r2-gateway-8298-north (over the crest, little to see).

S4c C3 (2026-11-09, feat/67-s4c; needs the landing's bake, the edge bake unchanged): named doors and enclosures, and FEAT.144's answer for doors
through a low wall or hedge. Counted first on C2's scratch: of D1's ~70 named-door/opening sides the old builders drew, 16 edges were left (C2 had
laid 48). Cause of most: in a frame, a door, gap or ford the words name that the edge bake also calls a through-way was refused by
side_frames.course_way()/field_way() (only open ways got C2's course rule). Now a through-way is framed where a face's closure is a course
(side_compose.coursed(): rock, hedge, stone, fence); through open ground on both faces it stays open floor. Frame rule (bake/side_frame.py):
posts and a lintel only in a built wall (BUILT_WALLS "front"); a doorway, gate or gateway in a hedge, fence, wood or low stone wall (FIELD_GATE
now with "wall" and "ruin") is a field gate, two posts of FIELD_GATE_H and no lintel: timber in a green course, square stones (mesh "block", the
wall's own tint, wall_tint()) in a dry-stone or ruined wall, logs above the stakes in a palisade (PALISADE_POST_H; no palisade course carries a
door today); a door in a rock face is its mouth (the recess, no frame: D5 answer 5); a secret is never framed (D4). side_compose: a door or gate
in a low wall is the wall's gap with the leaf (entrance_rule(), LOW_WALLS; a gate or stile the words name stands in it), and a Portal's way in with
a door whose face is a field course (no kit wall) is entrance type "gap" carrying the door's leaf (door_leaf()), so the leaf hangs on field-gate
posts. Scratch (storage/tmp/s4c3: the store's edges, run.py): failures 0, listing unchanged (unlisted 0); 7 edges newly laid (Lorien's hedge gate
21955, Angmar's fords 102781/102782, the reed doors of Rising Ridge 116058/116059 and 113329, the rotten tree's door 121459), 61 changed: 32 Portal
doors in a course got field-gate posts (27 dry-stone, 3 hedge, 1 fence, 1 ruin; 23 in frames, 9 on the land; 15279 east in a rock face keeps its
gap), 15 lintels gone (7 dry-stone doorways, 3 ruin gates, 4 hedge gateways, 1 fence gateway), 11 rock doorways and the gateway 8298 lost posts and lintel (the mouth kept).
Census (INDEMMA_SIDE_PIECES): closed client_drawn 1021 -> 1019 (0.0262); exit sides bake 12855 -> 12867, door 609 -> 599, opening 66774 -> 66770.
Left of the 16 (9): a city's (5: 13228, 117630, 120214 kit doors, 8013's arch, 115198: C5), Green Street's secret door 2020 (now the city's
interface), 11568 (The Inner Yard: a secret's whole kit wall would stand in another way, kit_in_way, B5's), two ways between two storeys of the
world's land (106063/106065, 107351/108136: side_portals.apart() splits storeys of frames only; a ticket). Seen for FEAT.144: the leaf the door
rules hang in a low wall's gap is a plain slab taller than the wall and its posts (107213, 117222), not a field gate. Rules: test_side_frame
FieldGates, test_side_compose c3 tests, test_side_portals (field face on field-gate posts; a named through-way in a frame's course); removed as
outdated: a doorway in a "plant" family has a frame (2), a door in a wall is not judged, a Portal's field face has no posts. Smokes with the
scratch bin green: side_one_drawer, side_draw, side_drawer_ratchet, doors, door_leaf_kits, outdoor_doors, wall_kits, architecture. Captures
storage/p22-s4c/c3/{before,after}/{shut,open}: hedge-door-98301-north (a growth leaf alone in the hedge -> on two timber posts),
drystone-door-10151-west (posts and lintel -> stone posts), drystone-portal-107213-east and frame-drystone-portal-111710-east (a leaf alone in
the wall's gap -> stone posts), ruin-gate-117222-north (lintel -> stone posts), lorien-hedge-gate-21955-north (the room's bushes -> the bake's
hedge with gate posts on the road).

S4c C4 (2026-11-09, feat/67-s4c; needs the landing's bake, the edge bake unchanged): tree rooms on the land. The one rule stays (RoomFacts.canopy_of()
-> found.json bake.aloft -> bake/side_canopy.py; test_one_canopy_rule green). Of the tree rooms' faces the old leafy builder still drew (scratch
storage/tmp/s4c4, run.py of s4c3), by reason: (1) the composed canopy fell whole in stand()/out_of_water() (2734/2735, 14631/14702, 106098/106099,
17804, and the small 3165, 9212, 110296): a cliff cut under the ring, or water under the leaves, dropped pieces that hang at the platform; now
canopy pieces skip the cut and water tests and are lifted over the highest ground under them (MIN_LIFT, top_of()); (2) a tree room sharing its line
with another edge (`same_as`: 2202/116139, 20942, stacked tops) showed the twin's course or nothing: side_compose.canopy_twin() gives it its own canopy
record; (3) beside a city (1379, 18823: 13 closed sides and 1379's way): the city keeps only walls, gates, entrances, so a canopy is no interface
(side_pieces: interface minus CANOPY); (4) ways out of tree rooms (21 open, 5 opening/drawn on the land; the leaves were the client's, or an enclosure
on the ground): side_compose.canopy_way()/canopy_gap() records the canopy with the way's gap at the side's middle (type "gap", no leaf; a secret keeps
it whole), cn.lay() leaves WAY_GAP clear; T8 does not run on a canopy. Scratch: failures 0; listing aloft_unlaid 5 -> 0, small_room 767 -> 763.
Census (INDEMMA_SIDE_PIECES, closed): aloft 14 -> 4, client_drawn 1019 -> 1006 (0.0258; ratchet ceiling left at 0.0318 for the coordinator), city 1751 -> 1698;
ways: aloft 139 -> 108 (the rest in frames/miniatures). Remainder: 118070 Tree Top (4 sides: no floor in heights.json, the story holds no room for it;
needs the heights step), the small rooms 9212, 17171, 22618 and their kind (FEAT.210: the 4 small sides of 3165/9212/110296 that fell are now laid like
their siblings', 22 already were), 1379's way west to 110034 (the city's entrance), 21924/21925 (a way whose first face is not on the land), and the
13 sides facing a small room (the miniature ticket). Captures storage/p22-s4c/c4/{before,after}: city-tree-1379-north, city-tree-18823-west,
tree-way-20942-south, tree-closed-14631-west, tree-twin-2734-east, tree-way-17221-north: leaves round the platform at its height, gaps at ways.

S4c C5 (2026-11-09, feat/67-s4c, its own commit; needs the landing's bake, the edge bake unchanged): a city keeps ONLY its walls, gates and entrances
(the user 2026-11-09: "in general all sides are decided and drawn in bake"). side_city.own_keys(): a town_wall chain, a stated town wall
(regions.json town_edge "town_wall": Tharbad), a door, gate or gateway in the town's outer edge (outer_faces(), MapPresentation.outer_side()'s rule:
Bree's West Gate 117094 and East Gate 120214, a way through a stated town wall), a way between frames, a way out to a room the table lacks. Every
other side touching a city is the bake's: an open street's side facing nothing or the open land is composed as anywhere (the kit's wall, the land's
course); a stated town edge on an open-air CITY room is side_compose.town_courses()'s course where the edge bake's closure is the one the statement
restyles (Bree's hedge on a hedge closure: side_bodies.lay_hedge(), the town wall's dense hedge on its bank; the Shire's fence on a hedge; Rivendell's
and Valinor's low wall on stone: drystone_wall), never a plate; a roofed room on the edge (a hall, the General Store) keeps its kit wall, and a stone
wall a fenced town keeps stays the kit's. A tree room's canopy is never a plate (a CITY talan of Lorien's). A frame's storey knows its settlements'
rooms (world["city_rooms"], the base's landmarks: a hobbit village's hedge in a frame is no interface). The interface is unchanged (nothing drawn
beside a city, 617 edges), with a twin on an interface side's line joining it (22047 north). Scratch (storage/tmp/s4c5, C3's run.py): failures 0,
listing unlisted 0; the land pass's own 968 -> 198 edges (Tharbad's wall 137, town wall chains 21, gates 9, ways to rooms the table lacks 31) and 7
in frames; of the 770 left, 629 laid (501 in frames: 430 kit walls, 66 low walls, 44 hedges, 9 fences among the courses; 128 on the land), 123 sides of
rooms drawn smaller than their cell (FEAT.210: their own builders as before, listing small_room 763 -> 885, ratchet raised with the reason), 12 water
ways and fords (nothing closes them), 6 twins held by their twin's pieces. Census (INDEMMA_SIDE_PIECES): city 1698 -> 942 (the interface's faces and
the own ones), client_drawn 1006 -> 1130 (0.0258 -> 0.0290, ceiling 0.0318: the FEAT.210 sides above, no longer listed as the city's). Left for
the coordinator: the 24 world faces of C1 in a city's margin and Green Street's secret door 2020 west stay the interface (nothing drawn); 13228,
117630, 120214 and 115198 stay the city's as gates; 8013's arch is the bake's (laid in Rivendell's frame); 117626 south (Bree's fields) is a way the
frame leaves to its room. Seen: the bake's low wall is rough dry-stone, not the pale dressed garden wall LowWallRun drew (a ticket for its tint).
Rules: test_side_pieces SecondLook (a city keeps only its walls, gates and entrances; a town's stated hedge, fence and low wall are the bake's
course, a roofed room's side and a kept stone wall are not); removed as outdated: CoarseBodies' "a city draws its own walls and sides", test_side_kits'
"no kit piece on a city edge", the city-own half of "no side piece near a city". Smokes with the scratch bin green: side_one_drawer, side_draw,
side_drawer_ratchet, fornost_ruins, town_sides, barrier_openings, big_places, doors, architecture; town_sides lost its checks of the rooms' own
builders on sides now the bake's: Southwind Lane's towering hedge, the fenced sides built as fence runs or border accents, the low wall sides built
as LowWallRun rows (the map's statements are still checked). Captures storage/p22-s4c/c5/{before,after}: Bree's gate 117094 west and Fornost's
small-room wall 3870 north identical, Fornost's wall 3851 south the same wall (shadows), Bree's hedge 117089/117630 (the rooms' towering leaves ->
the bake's dense hedge on its bank), the open-air low walls 7989 east and 1794 north (pale dressed -> rough dry-stone), the Shire's fence 1918 south,
the halls 7990 east and 1805 north and the General Store 17233 west (the room's wall -> the bake's kit wall), 1925 north (the stone wall kept).

S4c D1 (2026-11-09, feat/67-s4c; needs the landing's bake, the edge bake unchanged): the deletions. The user's principle: the bake DECIDES a side
once; what runs after it may move, hide, reshape or open what the bake laid, never decide a side again from the room's words. One gate now says
who may still: SidePieces.old_builder() (FEAT.210: a room drawn smaller than its cell by scale or by its rectangle, or facing one, or the edge's
other room so; P1.8: a `faceless` side; a city's own walls, gates and entrances: drawer `city`, or a way between frames touching a CITY room;
`no_bake` with no file: a synthetic fast test's world). RoomSides.build_side() runs its deciders (kit walls, LowWallRun, the natural plans,
a free door's frame) only for those; every other side the bake drew or nothing stands there (the door's leaf and label, the faces, the climbs
stay). Probe (each room built alone, every side, storage/tmp/s4cd1: probe.sh, other.py): before, ~370 sides of no leftover still got an old
builder (Portal ways of city rooms 180, ways with nothing on the line ~60, ways out of tree rooms in frames 28 leafy/box, R2 ways, named doors);
after, none but what old_builder() names. Deleted (no leftover's side reached them): a tree room's leafy side (RoomTrees.build_canopy_boundary,
its helpers), a plain stone side's boxes with no kit, the free stone gate (RoomSides.free_gate, RoomDoors.dress_free_gate,
CaveKit.free_gate_segments, build_cave_boundary's free_at), a town's towering hedge (RoomHedges.TOWERING, its band skip). Bake: the header's
`interface` also lists a way-between-frames face (kind drawn) in a city's margin (47 keys: 104381 east...), so the client reads them as the
city's and nothing of the room's stands there. Ratchets: architecture `retired_side_deciders` 0 (the deleted calls), `runtime_edge_deciders`
3 -> 2 in room_sides.gd with the leftovers as its reason; tests/side_drawer_ratchet.json `old_builder_share_max` 0.0305 (census
old_share_count(): 3652 of 119964 sides, closed and ways, FEAT.210 3526, P1.8 126; city 1581 not counted); side_one_drawer_smoke (i) now
only FEAT.210 or P1.8 (no "way between two frames"), new (j) no old builder's node where old_builder() says none. Stays, and for whom: the
land border, inline runs, hedge_run, fence_run, BarrierRocks, FaceDressing.dress, EdgeLayer's barrier half (FEAT.210's runs, P1.8's accent
rocks); LowWallRun (a city's town walls and parapets, FEAT.210); the band (SidePlan.BAND, RoomBands.build_band: faceless 38006 east,
117614 west facing a small room, two city ways, eight city entrances; the band subsystem, RoomBands/BandGrowth/SideKindBands/RoomPlans' band
half/the native bands, ~4000 lines, goes with FEAT.210 and P1.8 in its own job); WayOpenings.plan in a kit wall (reached only in no_bake worlds);
surface_borders.border_kind (the bake's own relief: decided once, in the bake). Drawn by nobody now (were old builders'): 7927 N/7928 S and
113703 N/113704 S (the listing's `eased`: the map's opening, a slope), 118070 Tree Top's four sides (no floor in heights.json: C4's remainder,
the heights step). Removed tests (of deleted code): outdoor_doors_smoke's free marble gate (rooms 180/182). Census (INDEMMA_SIDE_PIECES):
client_drawn 1129 of 38967 (0.0290), city 943, ways city 433. Smokes with the scratch bin green: side_one_drawer, side_draw,
side_drawer_ratchet, architecture, doors, door_leaf_kits, outdoor_doors, wall_kits, fornost_ruins, town_sides, barrier_openings, big_places,
buildings, waterfront, tree_leaves. Captures storage/p22-s4c/d1/{before,after} (hedge 2964 east, Bree's gate 117094 west, Fornost's wall
3851 south, the small room 2227, faceless 549 south and 563 north, Moria 34062, the tree room 762): identical (at most 38 pixels of noise).

Small-faults S2 (2026-11-09, fix/67-small-faults; needs the landing's bake: world_bake's fine_field and write stages, then side_pieces): 118070 Tree Top and
118069 High in a Tree (the space `high-in-a-tree`, a rope bridge's far tree, realised on MMapper storey 1 over 118068) had no row in heights.json: the fine
grid stamps only storey 0, the planes' solve (so write_levels) only the stamped, and the story only the world's rooms, so a realised room on another storey was
nobody's. No floor -> the side passes had no room on the land to lay a canopy at (118070's four sides, 118069's three: `local_space` 7) and the client had no
baked floor. Fix at the source: miniature_levels.off_storey_rows() gives each such room a row in the client's terms (floor/level = the ground under it,
stand = that + its offset, realised_storey), written by the fine_field stage into the side plan's floors and by write_stage into heights.json;
spaces.drawn_floors() adds the storeys the client adds. 118070 is aloft (bake.aloft), so its sides are the canopy at its platform by the one canopy rule;
118069 carries a rope bridge prop (not aloft): its sides are the land pass's like any room's. No second decider. Rule test tests/test_off_storey_rows.py.
Scratch side pass on the shipped inputs plus the two rows: failures 0; listing local_space 7 -> 0, pieces 29653 -> 29660. Captures
storage/p22-faults/s2/{before,after}: the tree top had a bare platform; now leaves round it at its height and bushes at 118069's bridge end.

## Update 2026-11-15

feat/224-entrances-joint 8f5a23949 is closed out with nothing carried (each commit's reason: FEAT.224's update of the same day); TW11's removal of the hand place of 543's mine is not applied.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
