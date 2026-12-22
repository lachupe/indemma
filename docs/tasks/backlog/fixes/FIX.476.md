---
id: "FIX.476"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.476 — Cave walls the words call clay, earth or natural rock get a built wall kit by culture: the words win
## Goal and scope

The user, 2026-11-13 (via New Coordinator): inside 108349 Abandoned Mine Shaft the walls are "so squared": "dwarven walls" panels with sconces and a blocky low-res patch, where the words say "the walls of this cave do not appear any more than a reddish hardened clay". The inside kit is chosen by culture over the words. Rule (the user's, 2026-11-13): words decide the look.

Owned paths: tools/found_gd/rooms/material_rule.gd (masonry_of, FAMILY_OF_WALLS), src/shared/map/map_overlay.gd resolve() (the cut kit), tools/found_gd/rooms/wall_kit_rule.gd (kit_for, UNCUT_WALLS).

## Acceptance

- A room whose reading states its walls natural (`walls` earth or living_rock, how stated) and whose words say nothing of cutting (hewn, cut, carved, chiselled, worked, smooth, dressed) gets no built kit: it is the natural cave in its own look (EARTH for earth), whatever its builders' culture.
- Rooms whose words say the rock was cut keep their cut kit (53 today: Hewn Halls, Hewn Chamber ...).
- rough_stone stays the ROUGH look, never a cut kit where nothing says cut.

## Validation

Recount on a preview's edges.json.gz (the count below to 0), capture inside 108349.

## Decisions and evidence

Read-only, main 48f509adb, data/overlays/readings_materials.json and data/world/edges.json.gz:
- 108349 (mume:13975837): `walls: earth` (stated, "than a reddish hardened clay"), `culture: dwarven` (stated, "a mine used by the dwarves"), `state: abandoned`. Its sides wear `dwarven_cut`.
- The path: MaterialRule.masonry_of() finds no family for "earth" (FAMILY_OF_WALLS lacks it), so the culture's masonry is taken (dwarven: worked). The cut kit in MapOverlay.resolve() and WallKitRule.kit_for() then pick a built kit. kit_for() drops it only for UNCUT_WALLS ("living_rock"), and only on a natural base.
- 143 rooms state natural or rough walls and still got a kit. 53 of them have words saying cut or hewn (kit right). That leaves 90:
  - earth: cut_rock 40, dwarven_cut 1;
  - living_rock: cut_rock 33, orcish_hewn 13, dwarven_cut 2, elven_house 1.
- By terrain: mostly TUNNEL and CAVERN. Examples: 109534 Tunnel of Blood-red Dirt, 6899/6890/6895 Rough Passageway, 109712 Humid Earth Tunnel, 109671 Narrow Earth Tunnel, 9330 Orc Living Area, 115386 Tunnel of the Hill Trolls, 9372 A Cave, 115332 Black Tunnel.

Fix (fix/476-material-words, 2026-11-13, ThinkPad worker):
- One precedence, at the cause: walls the room's own words state uncut (`walls` earth, living_rock or rough_stone with `how.walls`
  stated or desc, i.e. quoted from the room) in a description with no cut word (hewn, hew(ed), cut, carve(d), chisel*, worked,
  smooth*, dressed) set the room's masonry to their own (earth and living rock natural, rough stone worked) in
  MapOverlay.resolve(), over a hand's, a place reading's `hewn` or a culture's (MaterialRule.lay_uncut(), walls_said_uncut(),
  UNCUT_SAID_WALLS, CUT_WORDS). No cut kit, no built kit follows. FAMILY_OF_WALLS and readings_places.json are untouched (a
  first try added `earth: natural` there; it changed the place layer's accept list and the props layer's inputs for no kit gain).
- Decision on the open blocker: the room's stated words win over a region's or a hand's `masonry: hewn` too (the user's rule
  "words decide the look"; readings win over hand since 2026-10-10). `desc` counts as the room's words (the evidence quotes it,
  e.g. 4600 "the soft earthen walls"); building/region/implied bases do not.
- Census (RC5, tools/room_record_checks.py material_state): living_rock and rough_stone walls in the room's own words with no cut
  word and any kit on their faces disagree (`living_rock→kit`, `rough_stone→kit`), besides the soft walls already counted.

Counts (rooms with stated/desc earth, living_rock or rough_stone walls, no cut word, any wall kit on their faces; the ticket's
class with desc and rough_stone added): main's edges.json.gz 117 -> preview 0 (70 rooms with cut words keep their kit).
Census `material` on the record: before (main world, new checks) earth→kit 28, living_rock→kit 15, rough_stone→kit 1,
timber→kit 2; after (preview) earth→kit 2, timber→kit 2. Ceiling earth→kit 28 -> 2; the new keys are absent (allow none).

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: fix/476-material-words
Implemented: words-win rule in resolve() (MaterialRule.lay_uncut), census check, ratchet lowered, rule tests (room_materials_smoke rooms 24-26, test_room_record)
Validation: ThinkPad preview_bake --steps=edges,sides --then=room_materials_smoke PASSED; recount 117 -> 0; 108349 sides kit '' look earth
Next action: verifier: capture inside 108349 on the landing bake
Blockers / unverified: test_room_record_ratchet reads the baked world, so it is green only on a world baked with this change (landing bake)

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 108349 Abandoned Mine Shaft still reads as a squared built box: straight wall panels, the north wall keeps the blocky low-res pixel texture, a plain smooth panel at the north-east, blue-grey stone floor; nothing reads as reddish hardened clay. 109534/109712 are also straight box walls.

Look at: 108349-close, 108349-overview: north and north-east walls and the floor

Pictures:
- <storage>/tmp/shots-ef78-b1/FIX.476/108349-play-north.png
- <storage>/tmp/shots-ef78-b1/FIX.476/108349-play-south.png
- <storage>/tmp/shots-ef78-b1/FIX.476/108349-overview.png
- <storage>/tmp/shots-ef78-b1/FIX.476/108349-close.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109534-play-north.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109534-play-south.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109534-overview.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109534-close.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109712-play-north.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109712-play-south.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109712-overview.png
- <storage>/tmp/shots-ef78-b1/FIX.476/109712-close.png

## Re-check 2026-11-25 (Cave systems session)

The three rooms are cave-shell rooms now (FEAT.212 waves; the shell's owner rule: no built kit on a natural or carved cave):
108349 Abandoned Mine Shaft rough, tone rust; 109534 Tunnel of Blood-red Dirt natural, rust; 109712 Humid Earth Tunnel natural, damp.
Pictures on main (off screen, play/eyes0/eyes180): storage/tmp/cave-all/fix476/sheet.png: reddish clay rock, no squared panels, no
low-res patch. Back to shots for the verifier; no code change.
