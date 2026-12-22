---
id: "FEAT.289"
kind: "feature"
status: "done"
priority: "P2"
area: "bake/land"
renamed_from: []
owner: "unassigned"
closed: "2026-11-17"
---

# FEAT.289 — Bake terrain hints from the lc-3 land reading: shape and rock first
## Goal and scope

The lc-3 land reading (data/overlays/readings_land.json.gz, 29,676 rooms) becomes the first source of the land's shape (`form`) and the
rock of a room's faces (`rock`) in the bake's terrain hints. Links: FEAT.225 (compiled objects), FEAT.226 (hills), FEAT.227 (canyons),
FEAT.196 (land reading). Owned paths: tools/land_world.py, tools/land_sides.py, tools/land_{hills,trench,edges,crest,looks,report}.py,
bake/abrupt_face.py material(), bake/face_kinds.py edge_kind().

Design (one place):
- tools/land_world.py joins the land reading on every Room (`Room.land`) and is the ONE reader of form and rock: form_row() =
  {v, conf, src}: src lc-3, `earlier` (the merge's fill from the rr-6 landform verdict) or `rr-6` (only a room the land reading never
  read: its stated/implied verdict through land_fields.EARLIER_FORM, the merge's own map); rock_row() = {v, tint, conf, src}: lc-3, or
  `words` (chalk/limestone, sandstone in the words) only for a room never read.
- The compiled room_land row carries `form` and `rock` with that source (land_sides.room_rows()); `sides` lc rows now come from the
  same entry (load_lc and the old readings_land.json path deleted). readings_land.json.gz is a bake input (manifest).
- Form -> hints: hill members hilltop/hillside/ridge/downs (plus name forms), crest ridge/hilltop, top hilltop, bridge plateau/pass
  (land_hills); canyon members trench_floor, beside gully, rims cliff_top/trench_rim, never a bed ledge, class canyon where a lc side
  kind says canyon (land_trench); word families for faces (land_edges: downs, trench_rim added to `high`; cliff_top/ledge/plateau high,
  cliff_foot/hollow/riverbank/shore low, so a closed side between them is a face); crests and passes (land_crest); report clashes.
- Rock -> face family for every owner (bake/abrupt_face.py ROCK_FACE: granite, dark_rock, slate_shale, grey_rock -> rock;
  limestone, chalk -> chalk; sandstone; clay, peat -> clay; earth_bank -> cut bank; ice). face_kinds rule 1b: a read stone family wins
  over every rule but ice words (the mountains' grey included); rule 2a: a read earth family wins after the mountains' hard ground.
  Canyon material and a brook's rock/earth bank read the rock too.
- Deleted: rr-6 landform verdict reads in tools/land_*.py; load_lc/LC_LAYER; chalk/sandstone word rules in face_kinds and
  abrupt_face.material(); relief cliff_material for canyon material. tests/test_land_reading_first.py forbids them.

## Acceptance

- Rules on made-up rooms (tests/test_land_reading_first.py, test_face_kinds ReadRock): sources, membership, canyon parts, material map.
- Preview of the land steps: hill rooms, abrupt faces by owner, face materials by family before/after; the captured rooms look right.

## Validation

tools/preview_bake.sh --steps=land --verify with one capture; tools/quick_gate.sh; tools/handover_check.sh.

## Decisions and evidence

- Compile census on the real map (land_compile, before = feat/lc2-pilot 37b0bd866): hill rooms 3,794 -> 4,257 (downs join), hill bodies
  1,168 -> 1,346, canyon bodies 202 -> 231, hill faces 1,547 -> 1,581, canyon walls 769 -> 878. Face materials after: hill rock 1,483,
  chalk 63, sandstone 11, cut bank 17, ice 4, clay 3; canyon rock 779, chalk 46, cut bank 33, sandstone 12, ice 6, clay 2.
- Not done here (follow-ups): tools/terrain_facts.py + bake/landform_facts.py still read the rr-6 landform for the readings-wide height
  solve; bake/instance_rules.py reads it for cave-mouth settings; cliff_top/cliff_foot/ledge/plateau get no own lift over their drop
  side yet (they act through the face families only).
- Overlap with feat/226-hills-r7 (unlanded): land_hills members_of/hill_verdict (reads the rr-6 verdict: must move to land_world.form()),
  abrupt_face.material() (Face + blocker there, rocks here), face_kinds.edge_kind, land_sides.room_rows, landform_words.json families.

- 2026-11-16, package m1115ao's verify: open-water sides red at 6969 Rapids in the River Bruinen east (land over its water). Cause:
  the lc-3 form makes 6969 (read trench_floor, "steep walls of the gorge") a canyon member, and its east side, which the hand lists as
  open water (land_hand open_water_sides, FIX.308: the river leaves the valley there, no exit on the map), drew a canyon wall. Rule:
  land_trench._walls marks a member's open-water side "water", never a wall (bake/open_sides.py hand_open_sides() is the one reader of
  the hand's open-water sides, for world_bake and land_compile; the land and sea_sides hand layers are now read at the bake's start).
  Water rooms stay canyon members (main already had 107 by the rr-6 ravine/gorge verdict; 124 water rooms read trench_floor, 113 water
  rooms are members in the preview): a river in a gorge keeps its walls on its closed sides. The same verify's pits red at 8604 was
  not this branch (package m1115ap failed it without this branch).
- Preview at 89b181e22 (land, --verify; capture 8604, 6969): world checks 0 FAIL, pits 0 unsaid (34 said), open-water sides 0 of 31
  with land. The map tier did not run (stopped while it waited for a package; the coordinator waived it).

## Handoff / resume

Updated: 2026-11-16
Commit: branch feat/lc3-land-hints (merged origin/main 3f5e6cc26)
Implemented: code, tests, forbid-check (tests/test_land_reading_first.py).
Validation: preview land bake at 7cd2a0ed0 (storage/tmp/preview-mume3d-lc3hints, capture/ 103480 104194 105515 503 100048): hill rooms
3,794 -> 4,257; abrupt face sides hill 1,077 -> 1,114, canyon 358 -> 428, bank 2 -> 2; abrupt edges by family rock 1,320 -> 1,403,
chalk 63 -> 74, sandstone 26 -> 13, cut bank 0 -> 27, ice 4 -> 6, clay 2 -> 2; room face sides rock 12,021 -> 13,388, clay 7,024 ->
6,216, sandstone 2,941 -> 2,456, chalk 620 -> 739, bank 3,487 -> 3,585, ice 110 -> 176. 503's canyon walls draw white chalk. The
preview's --verify was refused (the branch was merged with main after the bake; no second preview by the coordinator's word).
quick_gate PASSED at 31e952b81.
Next action: land in a package (bake needed: land compile inputs, planes, face kinds).
Blockers / unverified: the bake's checks and map tier on this output (the package's bake runs them). The new downs hills show the
area's grey rock on their faces where nothing is read (main's hill-face rule; feat/226-hills-r7 makes it earth).
