---
id: "FEAT.217"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/exits"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.217 — The bake decides each door's look (kind, frame, material, size); the game decides only its state
## Goal and scope

The user, 2026-11-09: "Bake should decide how the door looks, which frame etc it is, which material. This might be part of the
study data etc. Game and runtime decide the STATE of the door. open, closed, locked, bashed, broken whatever". With the
user's principle (FEAT.216): "the bake decides once; after-bake logic may move, hide, reshape or open what the bake laid, but
never decides again from the room words."

Today doors are split. The bake (bake/side_compose.py, side_frame.py) lays the opening (gap, posts, frame, recess) and writes
each entrance's type, width and leaf state (closed, locked, secret). The game then decides the leaf's look again from the room
words every time a room is built: EdgeWays (door_on/look_on/door_named/family_on), MapPresentation.door_look(), RoomDoors
(made_on, leaf_family), WallKitRule.LOOK_LEAVES, GrowthDoorway.look_of(), BarrierOpening.hidden_cover(), CaveKit.leaf_fit().
Seen on 2026-11-09: in S4c's field-gate posts through low stone walls the game hung a tall dark slab (10151 west, 117222
north, 107213 east). A client-side fix was written and dropped for this record.

The move:
- The bake writes, per entrance, the door's look: leaf kind (field gate, plank door, iron gate, curtain, slab, bars, natural
  leaf of branches or rock for a secret per D4...), material, frame (none, posts, posts and lintel, arch, recess), and size fitted
  to the opening (never taller than its posts or course). Inputs: the room words, the exits' door names, the course family,
  the readings and study data (the door-names study, D1, D4, D5 rules, FEAT.144 T1-T14).
- The game builds exactly the recorded leaf and frame, and decides only the door's state: open, closed, locked, bashed,
  broken, hidden until found.
- The client's look choice above is deleted, not kept beside the bake's (one system), with a contract test forbidding a
  door-look read of room words in src/runtime.

## Acceptance

- Every door's look comes from the bake's entrance record; no runtime code reads room words for a door's kind, material,
  frame or size (a forbid-check over src/runtime, ratchet to 0).
- Field gates in low walls and hedges fit between their posts; building doors keep their kit's door; secrets keep D4.
- Door state (open/closed/locked/broken, found) stays the game's and changes nothing the bake decided.
- Rule tests on synthetic entrances in the bake; a census of door looks before/after with the changes listed.

## Validation

Bake side tests; the doors smokes; an edge bake and census; off-screen pictures of one door per kind.

## Decisions and evidence

- The user's answer above (2026-11-09, asked when the low-wall leaf fix was written client-side).
- The bake's side files are P2.2's (FEAT.67): plan the record's new fields with P2.2; the client half (reading the record,
  deleting the old choice) is the openings track's.

- The plan: storage-notes/discussions/FEAT217-PLAN-door-look-in-bake-2026-11-09.md (§6 decisions). Coordinator 2026-11-09:
  reach ceiling +1 for door_look.gd with its reason; materials are the kits' own list.
- The user, 2026-11-09: (b) an exit with no baked look shows a plain plank door, counted "unbaked" in the census; never an
  open gap and never a door guessed from the words. (a) A hand door edit re-bakes the touched doors at once: BAKE.120 step 3
  (the quick re-bake), scheduled right after this record lands, as P2.2's bake job.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: landed on main 23a130e8c (bake + client A) and 9964c95d0 (client B/C: arches, natural mouths, stone slabs; ratchet 0)
Implemented: bake-A (P2.2): src/shared/rooms/door_look.gd, DoorLook.of(facts), pure, one function a field with its `by`; the edge step
  (EdgeTable.build()/patch() -> EdgeWays.look_facts()/look_of_face()) lays it over every side door in edges.json.gz `doors[face]` and on
  the edge record's `door` (the face the door is read from). Fields: leaf (exactly DoorLeafDispatch.LEAVES; +kit, +model), material
  (timber, iron, stone, marble, granite, rock, growth, cloth, earth; "" for leaf none), growth, log {length, thick}, faces, walled, cover,
  found_leaf (branches, boulder, rock, stonedoor) + found_material, secret, hidden, named, by. Ways up/down: `doors[id:up|down]` with a
  lid leaf (hatch, trapdoor, carpet, growth, boulder, coffin, altar). Edge records: `portal` + {front, leaf (iron, timber, roots, stone),
  ramp}, `arch` {kind ruin|timber|elven_open|kit|growth, kit, bars, face, by}, `home` {face, doorway, by}. The old doors[face].leaf (a
  hand's door_leaves word) is now `leaf_said` (bake/side_frames.py reads it). DoorLook.door_named()/says_made() moved out of EdgeWays.
  The runtime deciders stay until the client half deletes them; the MapPresentation/EdgeRules/RoomFacts deciders DoorLook calls stay
  shared until then (plan section 3 moves them into door_look.gd). Reach ceiling 120 -> 121 (door_look.gd, plan section 6).
Client half prepared (feat/217-client, follow-up session), 2026-11-09: tests/test_no_client_door_look.py + tests/client_door_look_ratchet.json (ratchet, 103 lines in 23 src/runtime files today, to 0 when the client half lands; `python3 tests/test_no_client_door_look.py --counts`), src/runtime/rooms/door_leaf_dispatch.gd (DoorLeafDispatch.hang(): match on the record's `leaf` onto the existing hangers, plank placeholder counted `unbaked`; not in the build path; smoke tests/door_leaf_dispatch_smoke.gd), tools/edge_ways_census.gd `--door-look` (tools/lib/door_look_census.gd). Waits for the bake half: the record's `leaf`/`material`/`frame`/`leaf_size` (note: today's `leaf` is EdgeTable's stated_leaf word, e.g. "irongate", a different thing: the bake half renames or replaces it), then RoomDoors.build_doorway() calls the dispatch, the A-list runtime code is deleted and the ratchet falls to 0; `portcullis` and `iron_gate` share the bars leaf (no portcullis hanger), `timber_gate` is the timber look's gate pair. (the client-side low-wall leaf fix, 589a54094 on the unpushed local branch feat/144-low-wall-leaf, is dropped)
Validation: tests/door_look_smoke.gd (127 checks), edge_kinds, edge_ways, doors, outdoor_doors, architecture smokes; unit tests. Scratch
  edge bake (storage/feat217-bake): 4326 side door faces + 1325 lids, file 1.57 -> 1.93 MB. Census --door-look (live edges, after = DoorLook):
  4276 faces, 0 unbaked (before: all 4276 unbaked), 2459 leaves differ from the census's made_on() mapping, mostly "" -> the kit's leaf in
  an arch (1222 kit, 193 timber_gate, 81 pair) and walls' flush slabs (613 plank -> slab, 134 boulder -> slab).
Client half job A (feat/217-client, 2026-11-09): EdgeWays.door() keeps the baked record across stamp changes; door_on()/lid_on() give the record (looked(): baked table, else the in-process EdgeTable.door_of() once); RoomDoors.build_doorway() and WayOpenings.hang_way_door() hang through DoorLeafDispatch.hang() (cover until found, found_leaf once found; no record = plank, counted unbaked in DoorLeafDispatch.counts); lids through RoomExits.hang_lid() by the lid's leaf. Deleted: made_on/made_of/leaf_family/dressed_side/look_leaf/leaf_name/door_model/heap_named/log_size/plug_side/hang_arch_leaf. Ratchet 89 -> 37. Left for job B: arches/portals/homes readers (room_arches, place_fronts, portal_icon, cave_mouth, cave_hole, burrow_door, fence_doors, barrier_opening, growth_doorway, model_footing, room_dossier, map_room_view, room_sides door_faces) and the ratchet to 0. Needs from P2.2: leaf_size and frame; a record `palisade` (the dispatch still asks Settlements.palisade_gate() for the ring gate and its towers).
Job A state at hand-back: passing doors smokes: door_leaf_dispatch (66 checks, lids added), outdoor_doors, door_leaf_kits; edge_ways_smoke fails one check, "both faces of 30:east|31:west hang one leaf" (boulder / heap): DoorLook.leaf_of() reads heap_named(own_name), this face's own door name, so the two faces of one edge differ (P2.2: use the edge's `named`). Not yet run after the rewrite (slot queue): doors, door_words, growth_doors, barrier_openings, inlay_door, timber_doorway, discovery, door_state, quick_gate, handover_check. Removed checks: made_on/made_of/dressed_side/heap_named/door_model smoke lines (they test deleted deciders), edge_ways T5 ask count.
Bake facts for the last client deciders (feat/217-bake-2, 2026-11-09; the client deletes its copies, ratchet 3 -> 0): edge `arch` kind `elven_open` (kind, kit = the side's kit, bars false, face, by) on every open way RoomArches.elven_wanted() accepts (rule moved to DoorLook.elven_open(), gathered by EdgeWays._elven_open(): a side in a kit with a `gate_open` piece of the face's family; in a city every open way, outside one only with an exit on either face; none over water, where a clause names the side open or railed, in a door, a mouth, a way that climbs, or a way half the side wide (DoorLook is given `wide`, MapRoomView.open_wide() less a vast place's joined envelope, which stays at draw time); a words' arch (arch_of) keeps its kind first); `portal.natural` (bool, DoorLook.natural_mouth(): a cave place entered from a room not INDOORS/CAVERN/TUNNEL, the two rooms' names and both exits' door names clear of cave_mouth.NOT_WORDS; the land's rise stays with the client's CaveMouth.rises()); `portal.slab` (bool: a hand's `door_looks` "stone" on the way, the old PortalIcon.hand_stone). Needs an edge bake.
Implemented: bake-B (P2.2): bake/side_frame.py frame_of(etype, family, state, flank, kind) (pure: none, posts, posts_lintel, arch, arch_open, recess;
  flush and kit_doorway are the kit passes'), frame_pieces() lays from it; entrance_look() writes on each sides.json entrance (side_compose.with_look(),
  end of plan_openings, the land's and the frames' plans): `frame`, `leaf`, `material` (copied from the edge's baked door, DoorLook; on field-gate
  posts a built leaf -- plank, pair, slab, kit, timber_gate... -- is `field_gate`, `palisade_gate` in a palisade; a gate's or a natural leaf is kept),
  `leaf_size` [w, h] ([] = the leaf's own size: no frame, an arch, a portal) and `opening` [w, h] (the frame's clear gap: posts' height, lintel 2.4, mouth
  2.2, a kit doorway's clear opening); a secret gets frame none, no size, `found_leaf` + `found_material` (D4). Fit: under posts or a lintel w = gap -
  0.06, h = top - 0.1 (field gate 1.3 under 1.4 posts; palisade 2.9); a kit doorway's and a plank's flush leaf fill their opening exactly. Kit ways:
  side_kits.kit_look() (frame kit_doorway where a doorway piece stands, else none; opening from CaveKit's clears or the kit table's new `gate_clear`,
  written by KitFace.table()); side_frames' plank doors: flush. The old entrance `leaf` (what hangs: closed, locked, secret, none) is now `state`.
  Header row entrances[key] = [along, width, type, mesh, {frame, leaf, material, leaf_size}] (side_frame.header_look()); SidePieces reads rows by
  index, so 4-element bins still read. Sides with reason kit_client, local_space or diagonal: no entrance, only the edges' door record.
  Refit (BAKE.120 3d): `python3 -m bake.side_compose refit --sides=KEPT --doors=PATCH.json --edges=K1,K2 --out=OUT.json` (bake/side_refit.py; run as a module from the
  project root: test_bake_layering forbids the sys.path edit `python3 bake/side_compose.py` would need):
  OUT = {schema, base (the patch's), sides (sha256 of KEPT), edges: {key: {entrance (the full entrance record with state and look, as the bake
  writes it), header (the 5th element; null for a secret), relay (frame changed: pieces stand as the last full bake laid them)}}, skipped: {key:
  why}}. RECORDS ONLY, no pieces. Type, width and place stay the kept plan's. It reaches only the land's sides.json (a local frame's plan is not
  kept on disk: those keys are skipped "no entrance in the kept plan").
  DoorLook (coordinator, from the client half): heap or boulder is one answer an edge (heap_of(): any of the door's names, both faces and the
  cave arch's face alike; own_name is no longer a fact); every door record carries `palisade` (Settlements.palisade_gate(): 0, 1, 2, 3 the ring
  gate between towers) so the client stops asking at runtime. found_leaf names stay branches, boulder, rock, stonedoor.
  Natural leaf, no posts (doors track R1 / D5 answer 1 / D4): frame_of(..., leaf) gives frame none for thicket, branches, log, boulder, heap, plug,
  burrow, rockdoor in a hedge, fence or wood (leaf_size []); a hung leaf keeps field-gate posts. Scratch c: posts/thicket 76 -> none/thicket, posts/branches 1, posts/log 1 likewise.
Validation (bake-B): rule tests test_side_frame (Look), test_side_compose (EntranceLook, Refit), test_side_kits, test_side_frames; scratch edge bake +
  side pass in storage/feat217-bake/b (failures 0, unlisted 0, listing as S4c's; 0 edges split heap/boulder; palisade 1 x2, 2 x4): 5590 header rows all with the look; 0 leaves over their gap or
  frame; the low-wall gates 10151 W, 117222 N, 107213 E: field_gate 1.34x1.3, 1.34x1.3, 2.34x1.3 between 1.4 stone posts.
Client half job B (feat/217-client, 2026-11-09): the record is read, the word deciders of the arches/portals/homes readers are deleted. RoomArches.choice(edge.arch)
  and stand() (RoomBuild.edge_at()); PlaceFronts.look_at(edge.portal.front); CaveMouth.leaf_of and ModelFooting.inset_leaf_of read edge.portal.leaf (EdgeWays.portal_on());
  CaveHole.ramp_wanted reads portal.ramp (the drop of the land stays geometry); BarrierOpening.door_class reads the door's `cover`, growth_barrier_at is gone;
  map_room_view and room_sides take `faces` from the door record; the dispatch hangs at the header row's leaf_size (SidePieces.look_of(), RoomBuild.entrance_look()) and
  at the record's `palisade` (no Settlements call); the dossier shows the record and its `by`. PortalIcon.stone_door is now hand_stone (it reads a hand's door_looks "stone", not a word).
  EdgeWays.record() carries the baked arch, home and portal looks across a stamp change and, on a map with no baked table, lays them with the bake's own code (lay_looks).
  Door counts live on EdgeWays.hung (DoorLeafDispatch.counts(view)). Refit: tools/door_rebake.sh calls `python3 -m bake.side_compose refit` (--sides=KEPT, default
  data/world/sides.json; skipped with a note when it is absent) and lays OUT as PATCH.refit.json beside the patch; EdgeWays.lay_refit()/refit_header() and DoorRebake.poll()
  read it, SidePieces.look_of() serves the refit header before the bin's row. Ratchet 37 -> 3 (89 at job A's start).
  Left (3 lines, 2 files): room_arches.gd elven_wanted (a description-words read deciding the elven kit's open archway on any open way: the bake's arch record covers only
  ways whose words name an arch, so P2.2 should add arch kind elven_open for the open ways elven_wanted accepts, then it goes), cave_mouth.gd natural() reads the exits'
  door_name for NOT_WORDS (is the cave mouth natural: a cave-kind question, no record field). LegendHomeWay.is_doorway/back_door still run in shared MapPresentation.door_entry/boundary
  (the edge build itself calls them: reading the record there is circular); the record's home.doorway is laid for the readers that come later.
  Smokes: growth_doors 1552 east (a secret branches door, flank checks) waits for the landing bake (the secret's course runs whole in the pieces); real-map doors read the
  shipped edges.json.gz, which has no `leaf` until the bake lands (the placeholder plank, counted unbaked).
Next action: the user's look at doors in play, or a verifier pass
Blockers / unverified: arch kind "growth" did not occur on the map (the closure accent may not carry it on open ways): check in step 3
  (not checked in step B). Open (bake-B): 76 growth doors (thicket) in hedges still stand on field-gate posts, as today (C3 "hedge as is"); a
  natural leaf on posts is a question for the user. The frame of a coarse town wall's palisade is re-read where side_pieces lays it (as_laid()),
  so sides.json on disk may say posts at field-gate height there (the header is right).

Capture rooms: 10151, 117222, 107213 (the field gates in the user's words: 10151 west, 117222 north, 107213 east)

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Only 117222 shows the field gate: the north low stone wall has stone posts with a low leaf no taller than the posts, and no tall dark slab. At 10151 no low stone wall, posts or gate stand on the west side: the road ends at a bare dirt patch by a house with only a dark shrub, so the gate the user named cannot be seen. At 107213 no field gate shows on the east side: a house roof and dark tree crowns fill the east, and the only low wall runs south of the room with no gate seen. The fit is confirmed in 1 of 3 rooms.

Look at: room 10151 west side (are the low stone wall and its field-gate posts drawn at all? what is the dark shrub at the west edge?) and room 107213 east side (a capture that shows the east wall and its gate; the house and tree crowns hide it); then check that each gate's leaf is a low field gate between 1.4 m posts

Pictures:
- <storage>/tmp/shots-1128b/FEAT.217/10151-play-north.png
- <storage>/tmp/shots-1128b/FEAT.217/10151-play-south.png
- <storage>/tmp/shots-1128b/FEAT.217/10151-overview.png
- <storage>/tmp/shots-1128b/FEAT.217/10151-close.png
- <storage>/tmp/shots-1128b/FEAT.217/117222-play-north.png
- <storage>/tmp/shots-1128b/FEAT.217/117222-play-south.png
- <storage>/tmp/shots-1128b/FEAT.217/117222-overview.png
- <storage>/tmp/shots-1128b/FEAT.217/117222-close.png
- <storage>/tmp/shots-1128b/FEAT.217/107213-play-north.png
- <storage>/tmp/shots-1128b/FEAT.217/107213-play-south.png
- <storage>/tmp/shots-1128b/FEAT.217/107213-overview.png
- <storage>/tmp/shots-1128b/FEAT.217/107213-close.png

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 107213 east at eye level (frontE, eyes90): no field gate at all on the east side: no low stone wall, no posts, no leaf (and no tall slab); only a plain dark house wall, big tree trunks and a stump. With 10151 west (no wall, posts or gate) two of the three named gates are not drawn; 117222 north looks right.

Look at: room 107213 east and 10151 west: is the field-gate opening laid by the bake at all (sides.json, the entrance's recorded look), before judging the leaf

Pictures:
- <storage>/ticket-shots/shots-1128c/FEAT.217/107213-frontE.png (on arch; taken on the laptop iGPU, render_capture_set CAPTURE_VIEWS=frontE,eyes90)
- <storage>/ticket-shots/shots-1128c/FEAT.217/107213-eyes90.png

## Diagnosis 2026-11-28 (laptop, L-JOB 1128d): two causes, neither a leaf choice; a design call before a fix

Read from main's bake (edges.json.gz, a preview bake's sides.json and decoded side_pieces.bin); no code changed.

- **117222 north: right.** Ruined wall (words), entrance frame posts, leaf field_gate 1.34 x 1.3 m, laid and drawn.
- **107213 east: works as the user decided, the ticket's expectation is stale.** found.json `space:escape-passage` has a
  hand portal `107213 east` with look `model` (MAPEDIT.1067/1068, the user 2026-11-18, layout_hand.json: "east too"): the
  instance's kitchen door drawn as a crude hut. bake/side_bodies.py model_sides() (383-398) takes the side, side_pieces.py
  (916, `under_model`) lays no frame, the entrance row is typed `model` (side_bodies.py 418), and the client hangs no leaf
  (side_pieces.gd 576 entrance_of()). The "house wall" in the eye-level pictures is that hut. Leftover, cosmetic: side_compose
  still writes a field-gate look and a hedgerow enclosure for this model-held side (never drawn; the hedgerow pieces stand
  beside the hut) -> worth its own small ticket: a side a model holds gets no look of its own. This room should leave
  FEAT.217's acceptance.
- **10151 west: held for a house miniature, so nobody draws it.** side_pieces.bin has 0 pieces for 10151:west|10341:east,
  header held `miniature`, and so do the yard's two hedge joins (10181:north|10341:south, 10182:south|10341:north): no hedge,
  no gate, only the bare dirt patch (the lone shrub is a land prop). Cause: `space:inside-a-house` (a house portal
  miniature) has the hand footprint [[498,-39],[499,-39]] in data/overlays/found.json, which covers cell (499,-39), the own
  cell of room 10341, the house's FRONT room, a land room. bake/side_miniature.py held_keys() (141-163) then holds every land
  side whose line lies on the footprint, explicitly "a way between two rooms of the land there (the miniature's own sides
  frame its gates)", per FEAT.216 rule 3 (decided by Fable 2026-11-26: neighbouring rooms lay only terrain toward a
  miniature, never sides). side_pieces.py 760/771 skips it; the client (side_pieces.gd 476-478) reads `held` as shown
  elsewhere. But a way between two LAND rooms has no miniature face, so no miniature side ever frames it: such a way loses
  frame, leaf and its hedge. Today 6 land-to-land ways with an entrance are held this way: 10151|10341, 10236|10343,
  105751|105885, 106434|106435, 7135|7136, 90|264 (26 land-to-land sides held in all).

**Design call (for Fable or the user):**
- (a) Code: held_keys() never holds a way between two land rooms (both faces land rooms, an exit on it); it goes back to the
  land pass, which lays its enclosure run, posts and entrance row. Closed sides along the footprint stay held (rule 3's
  intent). Changes FEAT.216 rule 3's wording for ways; needs a bake. Test in tests/test_side_miniature.py (seated() world):
  such a way on the footprint is not held, a closed side on the same line is.
- (b) Data: a miniature's footprint never covers a land room's own cell (here the inside-a-house footprint over front room
  10341), checked map-wide by a rule; rule 3 stays as written. Needs found.json's writer and a bake.
Recommendation (laptop): (a), since a land-to-land way is the land's by definition, plus (b)'s check as a warning.

## Triage 2026-11-30

Verdict c (failed verification, still open): Landed 23a130e8c + 9964c95d0 (bake and client look decisions); re-verified 2026-11-28 (336e713f1, 39c3507a2): field gates 107213 E and 10151 W still undrawn (diagnosis 7a066cbec: 107213 E is the user's hut, 10151 W held for a house miniature). Acceptance 'field gates fit between their posts' unproven. Owner: doors/openings. Table: docs/tasks/triage-stale-1130.md.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
