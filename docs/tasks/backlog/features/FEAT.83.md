---
id: "FEAT.83"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.83"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.83 — Space model: a space is a local frame with members and Portals, not an anchored room (ADR 0002)
## Goal and scope

ADR 0002 (docs/adr/0002-space-is-a-local-frame.md), the user's model of 2026-10-21: "an instance is nothing but a local coordinate system. It contains rooms ... we do not have to make a dedicated room 'anchor'. We can freely remove rooms, add rooms." Spaces may have several Portals ("a village takes 1 room space, with entrances from the west and from the south"), placed automatically and "editable, movable, stretchable". Rooms keep only a world position and the position in their current space. Space ids are their own, named or made up ("some village in dunland #32"), nested (Moria with sub instances).
Steps: (1) an Opus design pass mapping every use of the anchor today (layout_placement, space_nesting, storeys, found rules/found.json, overlay schema and ops, bake/spaces.py, tests) with a migration plan and an adviser review; (2) the rebuild with a rekey tool; the shipped map looks the same (tests guard it); (3) then FEAT.80 and FEAT.84 on the new model.

## Acceptance

Design: [docs/tasks/archive/space-model/DESIGN.md](../../archive/space-model/DESIGN.md) (2026-10-22; adviser "ready with changes",
changes applied; the user's decisions A-D in its section 4).
- No space record, overlay space entry or bake answer carries `anchor`, `entrance(s)` or a footprint measured from a
  room; spaces have `space:<slug>` ids, names, `family`, a stored `parent`, `frame` numbers, members and Portals (one
  per way in); rooms have a world `position` and a `local` one in their current space (contract test, DESIGN 2.6).
- No stored room defines a frame: deleting, removing or moving any member, the former seed included, leaves every
  other member where it is (`space_portals_smoke`, DESIGN 2.3).
- The shipped map looks the same through steps P-6: the layout fingerprint of every space (`tools/space_dump.gd
  --all`) and `tools/room_fingerprint.gd --against` show 0 differences; discovery and walker fixtures unchanged; the
  bake answer byte-identical through step 3 and `surface_entrances()` through step 4 (B0 baseline); the rekey report
  maps every old id and position, none dropped.
- Every way in gets a drawn Portal (one-way exits out none) in step 8, after the user's visual check.
- Step 9's display rule ("2-3 rooms in one cell" a Miniature, else an Instance) is FEAT.92.
- The bake reads the new shape (coordinated with mume-00, DESIGN 1.4 and step 4).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

- 2026-10-22 design: [DESIGN.md](../../archive/space-model/DESIGN.md). Section 1 maps today's anchor uses (about 435 code
  sites, decisions A1-A16, the data census, bake readers, files naming space ids, tests); section 2 the schema-4 model;
  section 3 the steps P, 1a-1c, 2-9 with the proof per step, the file groups and the edit freeze; section 4 the
  decisions and what is open.
- The user, 2026-10-22: (A) "If this member is only used once for initialization - ok. If it becomes reincarnation of
  the anchor under another name - not ok. This room should be possible to delete right after the space with it was
  created. Delete, remove, move - anything." -> the frame is stored as numbers (DESIGN 2.3). (B) Discovery keeps the
  main way. (C) "Every way in, not one-ways out though." -> step 8. (D) A short space-structure edit freeze from the
  rekey to the editor step.
- Adviser review 2026-10-22, "ready with changes": all required changes applied; the optional cuts are defaults (no
  rule Portal sets in found.json, one Portal per way, group is not a Space, `sportal`/`sfront` to FEAT.84,
  deterministic ids, FEAT.80 "beside the front Portal").
- R8 (optimize/PLAN.md) is folded into DESIGN step 6.
- Names (the user, 2026-10-22): made-up names such as "a cave #12" are ok; rename with `sname`, and players' nicknames
  ("vellum" for the troll place west of the Slag Pit, where the vellum scroll loads) are kept as `aliases`, matched by
  every space lookup (DESIGN 4.3, step 6).

- Step 1a (2026-10-22): Portal read model landed (SpaceEntries.list_portals, MapLayout portals_of/portal/front_portal/
  portals_from/window_of; bake answer from Portals); entrances_of deleted. Proof 0 differences (space_dump --all,
  fingerprints, discovery and walker fixtures, bake-input bytes). Left: seat_vertical() re-seats six up/down spaces
  after their Portals are listed (old look/footprint kept, bake answer unchanged); relisting changes the bake answer
  for those six, so it goes with step 1b/4 and mume-00. Side doors are `look: model`, legend-home ways `door`.

- Step 1c (2026-10-22): walking, discovery, the window and instance_surround read `MapLayout.front_way(id)` (the
  adapter records each space's main way; 19 spaces' main way is a one-way out, so they have no front Portal). Discovery
  stays on the main way. Proof 0 differences (walker 3796 crossings, discovery, space_dump --all, fingerprints). Left:
  A11 (hold a space by all its Portals' outside rooms; SpaceNesting.spaces_held_by) with 1b; `_by_anchor`,
  `spaces_from`, `space_streamed`'s way until step 5.

- Step 1b (2026-10-22, branch feat83/1b-drawing): drawing reads the Portal read model. LocalSpaceRoot keeps `entry`
  (front_way() for a space's root; the side Portal, `MapLayout.side_portal()`, for the model at another way) and one
  model path, `stand_model()`; `configure_portal(portal)` replaces configure_side_door() and its made-up record
  (`anchor = room`). Ground, palette, rock, seat floor, region, words and the cave door go by the way's rooms
  (`outside_room()`, PortalIcon.way_in(), EntranceModels.way_of(), GroundEdges.ground_terrain(..., outside),
  ModelFooting); great gates by `MapLayout.sized_portals()` (sized_side_doors() deleted). Contract:
  tests/portal_drawing_smoke.gd. Proof against 47705edbc: space_dump --all, --discovery, --walker and the new --nodes
  (869 space roots, 41 side doors round the fixture walk) 0 differences; room_fingerprint 0 of 3094. Left: A11 (window
  holding by every Portal's outside room) not widened, because it changes which roots the window builds, which no
  fixture covers. The roots' transforms and display still come from the space record (frame, step 2). The six
  seat_vertical spaces stay as 1a left them. MapHorizon (the distant tiles, map_horizon.gd:927) still reads the anchor's storey.

- Step 2 (2026-10-22, branch feat83/2-layout): the layout comes from the record, fed by schema 3 through the adapter.
  `frame` numbers (`LayoutPlacement.frame_numbers()`): {"base": MMapper cell [x, y, z]} (a perch adds `toward`),
  stored by snew/ssquash/sinto (seeded once from the room the way leads into) and by sadd/sremove where an entry has
  none; else seeded at load from the records' entrance (the identity). Storey 0 = the storey with a room on `base`,
  else the nearest on its level (DESIGN 2.3 "as built": the "largest group at z" rule moved ~170 spaces). Stored
  `parent` (`SpaceEntries.parent_of()`; derived from the main way where none). The main way is settled once the
  spaces hold their rooms (`SpaceEntries.settle_front()`): a way whose room left or is gone gives way to the next way in;
  the space stays. Layout reads `MapLayout.front_way()`; `entrance_level` became `front_level` (the front Portal's
  level). sremove takes the entrance too (`would_dissolve` gone); a membership op lays the space out before and after
  and pins each other room that would move as its `local` (new room field, OverlaySchema; read over `position` while
  its space holds the room, else stale). Contract: tests/space_portals_smoke.gd (remove, delete from the map with and
  without a stored frame, move). architecture_smoke kind `space_anchor` (record anchor/entrance/way/side reads in src/):
  the four layout files 35 -> 8 (the adapter). Proof against fa61652f6: space_dump --all, --nodes, --walker,
  --discovery 0 differences; room_fingerprint 0 of 3094; bake-input bytes identical. Left: `_by_anchor`/`spaces_from`
  and the adapter fields (step 5); groups still take their parent from their first room; a room moved in MMapper's map
  under a stored frame moves the rooms stacked over it, as before.

- Step 3 (2026-10-22, branch feat83/3-rekey): the rekey. tools/space_rekey.gd (rerunnable on a copy: --from the old
  files, --to or --write) wrote data/overlays/layout_hand.json (spaces.json renamed, overlay schema 4), found.json's
  spaces in schema 4, data/overlays/space_ids.json (old id -> new, and `was`) and docs/tasks/archive/space-model/rekey-map.tsv
  and rekey-report.md: 1399 spaces minted `space:<slug>` (20 names made up), 49 rejections of unstored finds kept under
  the rules' ids, every position and size mapped, no pins. src/shared/map/space_schema.gd reads schema 4 back into the
  layout's shape and a schema-3 layer through the table (readers accept 3 and 4; pandora.json, readings_ways.json and
  the user's world_overlay.json stay as written). The file groups of DESIGN 3.3 rekeyed (543 place readings and their
  bundle hashes restamped, pandora_areas.json, kit_styles.json, places_accept.json, the drafts and the place_by_hand
  specs in schema 4, the cloud batches); readings_places.json regenerated by its tool. The space-structure freeze
  (GeometryOps.FROZEN, the footprint drag, place_by_hand.py apply, the shipped hand layer not saved over). The found
  tool reads and writes schema 4 (`found run` proposes nothing after the rekey). Tests name spaces by a member room
  (TestSupport.space_holding()); consts that cannot call it name the new ids. Ties of the placing order and the looks a
  space seeds go by the old id (SpaceSchema.order_key()) until step 5. bake/room_heights.py and story.py read
  layout_hand.json (mume-00 agreed). DESIGN 3.2 "As built in step 3". Left: pandora.json and readings_ways.json carry
  the old ids until their tools run again; consts in tests name new ids; place_by_hand.py writes schema 4 in step 6.
- Step 4 (2026-10-22, branch feat83/4-found): the found rules emit the new shape. `SpaceRules.emit()` hands on `name`
  (made up where the rules find none), `family`, `members`, `front`, `frame` (seeded from the room the way leads into)
  and `into` only where needed; no anchor, entrance, way or Portal set; ids `space:<slug>` minted from the name (sorted
  member order). found.json and a run share that shape; the layout reads both back in one place
  (`SpaceEntries.rules_entries()`, `SpaceSchema.read_front()`). `FoundLayer.match_ids()` by members (exact = same front
  way and family; FRONT_SHARE/FRONT_BONUS replace the anchor and entrance bonuses). A stored frame keeps the room inside
  (`SpaceSchema.reframe()`). The 49 shipped rejections named by the rules' old ids keep working through
  `SpaceRules.legacy` + `named_by_hand()`. found_tool writes `bake.spaces` `front` and `portals[]`, and keeps `anchor`,
  `stands` and `entrances[]` (now with `main`) for one round. found.json: the 8 made-up names of rule specials stored,
  bake section rewritten; ids unchanged. Proof against 899c079c8: found run 0 entries on the second run (ids stable),
  space_dump --all/--nodes/--walker/--discovery 0 differences, room_fingerprint 0 of 3094, the bake answer's old fields
  identical and `surface_entrances()` byte-identical (1329 entrances). Left: mume-00 moves the bake readers to
  `portals[]`/`front` (step 5); the legacy ids go once the 49 hand lines are rekeyed; tests naming the rules' old ids use
  `rules.legacy` (local_spaces_synthetic, big_places).

- Step 6 (2026-10-22, branch feat83/6-editor): the editor on the space model; the space-structure freeze ends
  (GeometryOps.FROZEN, the footprint drag's refusal, place_by_hand.py's and the hand layer's save refusals gone). R8:
  GeometryOps' 79 forwarders deleted, callers use the Ops directly. OpsMembership lost best_door, door_rank, regrown,
  in_the_way, footprint_trouble, in_rect, stood_in and new_space_id: snew/ssquash/sinto mint `space:<slug>` from the name
  (SpaceSchema.mint()), choose the main way once (way_in()), seed frame and parent once (derived_parent()) and reparent
  the spaces entered from their rooms; sadd of the main way's room picks another way in (the Portal stays put, no
  growing). New OpsPortals: the footprint verbs act on the front Portal, written absolute (`footprint.cell_at`), so it
  stays where put when the way changes; no reach refusal, a far-off warning. `sdoor` refuses, naming FEAT.84's sfront.
  `salias add|remove NAME` (`aliases`, hand layer); SpaceNames finds a space by name or alias, a hand's first: sselect,
  mframe, the Spaces section (name with aliases) and the map's search. A save writes overlay schema 4
  (OverlayIO.saved(), SpaceSchema.file_to_v4(); the edited file's `_comment` kept). place_by_hand.py apply writes schema
  4 (rooms' `local`, spaces' front/portals, old spec ids through space_ids.json). Contract: tests/space_verbs_smoke.gd
  (every verb on a made-up space, the seed room taken out, deleted and moved right after snew; with --map the shipped
  hand layer saved and read back: 431 spaces, 16783 rooms the same). Proof against 899c079c8: space_dump --all 0
  differences, room_fingerprint 0 of 3094. Left: the in-memory shape keeps `anchor` for the main way until step 5;
  sportal/sfront and the Portal list are FEAT.84's; the place_by_hand specs are older than the layer in places (a
  re-apply of grey_havens.json drops later hand notes on 12 entries), so re-apply a spec only after checking it.

- Step 8 (2026-10-22, branch feat83/8-every-way): every way in drawn (decision C). `SpaceEntries.place_side_doors()`
  stands a model at every way in from open ground (CITY added to the grounds), from any frame the outside room is drawn
  in, also into a space whose own way in is a stair; into a tunnel or a building it is a cave's mouth or a hut as
  before, into open land, a street or water a small muted waymark (the user, 2026-10-23, after the first captures:
  "ways into towns and towers get a small, muted marker instead of the big white place icon"; PortalIcon.build_waymark(),
  standing in the room beside the way: no cell taken, the side stays open, MapLayout.side_door() leaves it out).
  `SpaceEntries.drawn_look()` names the rest: a way up or down `stairwell` (the room's stair), a miniature's other way
  and a way from under a roof, rock or water `door` (walked in place; the room's own doorway); `none` only for a hidden
  place, a hand's plain way in and a hand's `none` front (12 of 1928 Portals). Proof against ebc05d532: space_dump --all
  differs only in Portals (333 spaces: 345 none->door, 212 none->stairwell, 62 none->model); spaces, rooms, stale,
  warnings identical; --walker 0 differences; --nodes 62 new side-door roots; --discovery 81 (the new doors); room
  fingerprints 3 of 3094 (a side whose model now stands inside the room keeps its wall). Left: found.json's bake
  section needs `found bake-input` (found_fresh_smoke fails until then; mume-00's bake sees the new entrance cells and
  Portal looks); the user's visual check of the captures in storage/tmp/feat83-step8/.
- Step 5a (2026-10-23, branch feat83/5a-old-ids; DESIGN 3.2 "As built in step 5a"): our side's old-id paths gone
  before step 5 proper. The 49 rejections the rekey kept under the rules' old ids: 42 rekeyed to the rules' new ids
  (matched by members), each listing the rooms it turns down (`members`, new hand space field) so that S-18 holds the
  space apart by rooms (`SpaceRules.listed_apart_rooms()`); 7 dropped (they turn down nothing the rules find: the rooms
  are hand spaces'). `SpaceRules.legacy`, `legacy_ids()`, `named_by_hand()`, `kept_id` deleted. The rules mint no id
  over a hand's own space (`hand_own_ids()`: the rules' Stairwell is `space:stairwell-2`, the hand's legend home keeps
  `space:stairwell`); a load mints a new space's id as the found tool does. The place_by_hand specs, pandora.json and
  readings_ways.json name the new ids (space_ids.json is no longer needed for a shipped layer; a user's schema-3 file is
  still read through it and saved as schema 4). Left: `SpaceSchema.order_key()`/`was` (the looks a space seeds hash the
  old id; the new id would change them, a stored seed needs found.json); found.json's 59 `parent` lines naming old ids
  (a found refresh: `found run`, accept the 59 `parent` entries). Proof against 172dfa6dc (step 8 merged): space_dump
  --all/--nodes/--walker/--discovery 0 differences, room_fingerprint 0 of 3094; found run: main 0 entries, the branch
  those 59 `parent` renames only (accepted in a trial: dumps still 0, the next run proposes nothing). remote_gate --auto on
  96dd45921: 259 of 261; red found_fresh_smoke (the found refresh above: rules hash, layer stamps, the 59 parents) and
  mapedit_request_smoke (only under the full gate's load, 3 of 3 alone on the branch and on main: FEAT.78's clash
  refresh reaching into the test's RequestApp stub). place_envelope_smoke's fixture now turns the rules' spaces down by
  their new ids.
  architecture `space_anchor` for space_rules.gd 22 -> 17. Bake fields untouched (step 5 proper).

- Step 5 (2026-10-24, branch feat83/5-final over feat83/5-bake-readers; DESIGN 3.2 "As built in step 5"): the old shape
  gone. The bake answer: `front` from MapLayout.front_way(), also for a way out only, so the 18 spaces whose `front` was
  "" name their front room (each the old anchor's way; the user, 2026-10-24: "Ok, give the rooms a front room"; no
  Portal there, decision C); no `anchor`, `stands` or `entrances[]`; bake/spaces.py reads the front room from
  `front` (the bake readers' switch, 535dc7181, with the mountain session's agreement). A space record's main way is
  `front` {room, dir, to}; `_by_anchor`/`spaces_from()` are the front index `_fronts_from`/`fronts_from()`. Overlay spaces
  are held in memory in schema 4 (the adapter, read_front(), space_v4(), space_from_v4(), found_from_v4() and
  tools/space_rekey.gd deleted); a layer of schema 3 is read into schema 4 once (SpaceSchema.spaces_from_v3()); the editor
  writes schema 4. found.json's placement answers and diff types in the new words (found refresh). Contract:
  tests/space_shape_smoke.gd; architecture `space_anchor` 82 in 15 files -> 4 in 3. best_door and regrown went in step 6,
  the id-from-room code in steps 3 and 5a.
  Proof (base: dumps at the merge with origin/main 56162e73e, whose Godot side equals main's): space_dump
  --all/--nodes/--walker/--discovery 0 differences, room_fingerprint 0 of 3094; found bake-input: the bake answer differs
  from the previous only in the 18 fronts, the removed fields and the front Portal's `by` word ("front"); its Portals
  otherwise unchanged, so surface_entrances() reads the same entrances. bake/baseline.sh (the refs at e04fe9f8 were
  stale against main; re-frozen at main 549495be under a private MUME_BAKE_BASELINE, storage/tmp/feat83-5final/
  bake-baseline, the shared CURRENT left alone): with the 18 fronts (33a61ff43) check full EQUAL and check fast's compare
  EQUAL (its --verify fails on "pits", as the reference's own bytes would); at d477247b8 every land, corridor and paint
  file equal, only world.json's `found.layers.bake` stamp (the layers' hash, changed by the layout_hand.json rewrite)
  differs, full --verify ok. quick gate (the space smokes and space_shape, space_verbs, geometry_ops, room_moves,
  legend_home): its tests green after two test fixes; red only test_task_index (TODO.md 81 lines, red on main too).
  tests/run_all.sh --tier=all --no-cache: 378 runs, 4 red, all red on main 549495be too: camera_keep_out, props_golden,
  elevation_frames, python_unittests (test_task_index).
  The "Left:" notes of the steps above, settled: step 1a's six seat_vertical spaces, step 1b/1c's A11 (the window by every
  Portal), step 2's groups' parent -> FEAT.105, with the layout's computed fit `record.footprint` round the front room and
  rooms held as schema-3 lines in memory (each changes the drawing, the window or the bake); step 1c's `_by_anchor`,
  `spaces_from` and the adapter fields, step 2's adapter, step 4's bake readers, step 6's in-memory `anchor`: done here;
  step 3's pandora.json/readings_ways.json ids and place_by_hand schema 4, step 4's legacy ids: done in 5a and 6; step
  5a's order_key()/`was` -> FEAT.106 (the looks and ties still seeded by the old id; a stored seed needs found.json);
  step 5a's 59 found.json parents: refreshed since (found run proposes nothing); step 8's found bake-input and the
  user's look: done (035e599d2, the user approved the captures); step 6's sportal/sfront/Portal list: FEAT.84's; step 6's
  "re-apply a place_by_hand spec only after checking it" and step 2's "a room moved in MMapper's map under a stored frame
  moves the rooms stacked over it": standing behaviour, not work. Found on the way: FIX.265 (three hand Portals at the
  rules' front way that never applied).

## Handoff / resume

Updated: 2026-10-24 (step 5)
Commit: branch feat83/5-final (pushed; not landed)
Implemented: step 5, the last step of FEAT.83 (steps P, 1a-1c, 2-4, 5a, 6, 8 landed before; 7 ran alongside; 9 is
FEAT.84, FEAT.80 and FEAT.92). Status done once the integrator lands feat83/5-final.
Validation: see the step 5 note (dumps, fingerprints, bake answer, baseline checks, gate, full suite).
Next action: the integrator lands feat83/5-final (it carries the found.json refresh: land it whole, never hand-merge
found.json; main's MAPEDIT.91 layout_hand.json change came after the branch's merge base and needs a found refresh
after the merge).
Blockers / unverified: the user's own data/world_overlay.json (schema 2) is read into schema 4 at load and written in
schema 4 by the next save; checked only by tests (space_shape_smoke, overlay_keys_smoke), not with the user's file in
the game.
Proposed TODO / changelog text: FEAT.83 done: spaces are held and baked in the space model's words (front, portals);
the 18 spaces entered only by a way out name their front room in the bake answer.
