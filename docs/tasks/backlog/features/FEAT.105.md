---
id: "FEAT.105"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.105"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.105 — Space model: the layout's computed geometry in Portal terms (FEAT.83 follow-up)
## Goal and scope

FEAT.83 closed with every stored shape in the space model's words (overlay schema 4 in the files and in memory, the
record's main way `front`, the bake answer's `front` and `portals[]`; docs/tasks/archive/space-model/DESIGN.md "As built in step
5"). What the layout still works out and keeps in older terms, each left because changing it changes the drawing, the
window or the bake, which the identity-proof steps of FEAT.83 were not to do:

1. The front Portal's fit as LayoutPlacement keeps it: `record.footprint` {at, size, facing} in room units round
   `footprint_origin` (the front way's outside room's cell or middle). The Portal read model already has the absolute
   rectangle (MapLayout.portals_of(): `at`, `size`); about 40 readers (LocalSpaceRoot, PortalIcon, PropSlots, MapProps,
   the editor's marks, the bake answer's `footprint` cells) read the record's. Move them to the Portal and drop
   `footprint`/`footprint_origin` from the record.
2. Room lines are held in memory as schema 3 (`position` with a `frame`), converted at the file boundary
   (SpaceSchema.room_from_v4(), room_to_v4()). Hold `position` (world) and `local` (the room's place in its space)
   as the files do; RoomPositions and the editor's room verbs write them.
3. A11 (DESIGN 1.2): the window holds and streams a space by its front way's room (SpaceNesting.spaces_held_by(),
   MapLayout._fronts_from / fronts_from(), DiscoveryPolicy.space_streamed()), not by every Portal's outside room. Widening
   it changes which roots the window builds, which no fixture covers yet: add one, then widen. `fronts_from()` stays a
   front-way index because a main way that is a way out only has no Portal (decision C), so portals_from() cannot
   replace it until the callers want every way in.
4. MapLayout.seat_vertical() re-seats the six spaces entered up or down after their Portals are listed (FEAT.83 step
   1a): relisting their Portals afterwards changes the bake answer for those six (coordinate the bake).
5. A group (display "group", MapLayout.settle_groups()) takes its parent from its first room, not a stored `parent`.

## Acceptance

- Each item above done, or split out with its reason; space_dump --all/--nodes/--walker/--discovery and
  room_fingerprint --against 0 differences where an item claims identity, else the differences listed with why.

## Validation

The space smokes (space_portals, portal_read, space_shape, local_spaces, rectangles, hand_edits_hold), quick gate.

## Decisions and evidence

- 2026-10-24, FEAT.83 step 5 (branch feat83/5-final): moved here from FEAT.83's "Left:" notes (steps 1a, 1b, 1c, 2) and
  from step 5's own scope (the record's `footprint`), each with the reason above.

- 2026-10-24, the user: "clean up feat 105. There should be no old way left in the project. We switch to spaces,
  Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or
  fixing." Built on branch feat105/no-old-way (DESIGN.md "As built in FEAT.105"):
  1. The front Portal's fit: record.front_fit {at, size, facing, toward} in the Portal's terms (LayoutPlacement.put_fit());
     `footprint`, `footprint_origin` and SpaceNesting.footprint_origin() gone; every reader on front_fit or the Portal.
  2. Rooms held as the files hold them (position world, local, size "in": "local"), one API (SpaceSchema.place_in(),
     put_place(), size_frame(), put_size() ...); room_from_v4/room_to_v4/room_v4/same_room gone; a layer of schema 3 or
     older read into schema 4 once (rooms_from_v3(), spaces_from_v3()): it stays for users' old overlays and the
     generated pandora.json / readings_ways.json, which their Python writers still write in schema 3.
  3. A11: the window holds and streams a space by every Portal's room (SpaceNesting.spaces_held_by()); fixture in
     tests/portal_read_smoke.gd, the reference walk of tests/spaces_index_smoke.gd widened alike.
  4. seat_vertical() lists the seated spaces' Portals again: 304 front Portals in the bake answer stand at the seat (6 of
     them change look); nothing drawn changes.
  5. A group's stored `parent` (sdraw group writes it).
  Also: the FEAT.92 switch and census removed; the old word `anchor` (the main way's room) renamed to front room through
  the layout, the rules, RuleSettings and rule_settings.json, the settle input; hand_entrances -> hand_ways; FoundLayer.
  stored_family() reads no id (architecture space_family 1 -> 0; space_anchor stays 4 in 3: the schema-3 reader and two
  records that are no space); tools/spaces.gd writes no schema-3 footprint; FIX.265's three hand Portals applied.
  Portals where in doubt: every way into a space already has a Portal (one per crossing: 1916 Portals in 1267 of 1302 spaces); none was
  missing, so none was added; the 35 spaces with no Portal have no way in (hidden) or a main way that is a way out only
  (decision C, the user's "give the rooms a front room"); the ways drawn nothing (look none) are hand decisions
  (MAPEDIT.25, .58, .63, Avallone) and stay. List: storage/tmp/feat105/portals.txt.
  Proof (base: origin/main 82bd18404; dumps in storage/tmp/feat105/{base,a1..a4}): space_dump --nodes/--walker/--discovery
  0 differences; room_fingerprint 0 of 2879; --all differs only in FIX.265's three spaces and the 359 seated front Portals
  (front_fit equals the old footprint for every space: toward = -at, size/16, facing); stale and base_moved the same rooms,
  reasons and cells (their entries name `local`). found.json refreshed by the found tool (176 notes' words; the bake
  answer's 304 seated front Portals and the bear's cave; found status fresh). bake/baseline.sh against fresh refs of
  main (private MUME_BAKE_BASELINE storage/tmp/feat105/bake-baseline, inputs re-frozen on the branch): see below.
baseline.sh check fast: compare 1 of 18 files differs (world.json: the bear's cave's door cell [484, -62] and the
  found hashes); every land file equal; --verify fails on "built floor plates", as the reference's own does. check full:
  7 of 24 differ (height, height_fine, rock, cuts, corridors .bin, steps.json pair 9041/9042 height_mean 4.04 -> 3.90,
  world.json): the bear's cave's new footprint cell laid level (footprints_laid_level 314 -> 315; height.bin's 13 texels
  that differ all in cells 483.5-485 x -63..-61.5); --verify ok. The 304 seated front Portals change no bake output.
  quick gate (39 tests: the space smokes, editor, geometry ops, room moves, lift/put, lost places, provenance ...): 38 of 39
  and python 69 modules passed; body_scale_smoke ("Into the Pony", frame-timed) failed once under the gate's load and
  passes alone and 4 of 4 concurrently on both the branch and main. tests/run_all.sh --tier=all --no-cache: 378 of 380;
  overlay_provenance_smoke (asked a room's `position` where it is `local` now: fixed after) and body_scale_smoke (the same
  load flake).
  Captures (Xvfb, Forward+, storage/tmp/feat105/{before,after}): the bear's cave's mouth now in the ridge's face west of
  9020 (its cell's land is the release bake's to lay); 2545's hobbit holes, Rocky Cleft (7211), A Deep Rocky Hole (8572)
  and Cramped Pit (117953) unchanged (under 80 pixels of noise).
  Left: FEAT.106 (needs the user's decision: a number cannot keep the seeded looks); the schema-3 reader (above);
  other meanings of "anchor" (a room layout's way anchors, a rule's move, roof clusters) and the bake's word "entrances"
  for its Portals into the land stay.

## Handoff / resume

Updated: 2026-10-24
Branch feat105/no-old-way (see the report for the head). Next action: land; then FEAT.106's choice.
