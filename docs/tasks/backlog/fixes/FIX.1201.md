---
id: "FIX.1201"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After switching Trees light to full mid-game the room in view and rooms from the cache draw the full models without restart", "visual": "Room 6321 on Full shows the full broadleaf models near the player"}
topic_plan: "self"
fast_check: "Headless smoke: build a fixture room with Trees light, switch to full, step the window: the room's dressing names the full models and MapWindow.stamp() differs; a cached frame of the other kit is discarded"
deep_check: "Off-screen capture of 6321 on the Full preset after a light start, request camera, beside the request picture"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
stage: "gate"
branch: "fix/1201-tree-kit-1216"
assignment: {"session": "f0ffa217-da62-406a-9669-09db27bf1a09", "machine": "archalpha", "started": "2026-12-16T22:18:42Z"}
---

# FIX.1201 — Full trees chosen mid-game: the rooms already drawn (and cached) keep the light low-poly trees
## Goal and scope

Request: the user's own in-game request (install 2d367134), 2026-12-16T21:51Z, room "Amid a Dark, Dense Forest" (6321),
request id fec118245d627d5e359d44ef8d9d79e1, verbatim: "Why do I see this lowpoly tree on full detail?" The user, the
same evening: "Check on new fresh ticket - seeing lowpoly trees on full detail".
Outcome: choosing Trees = Full (alone or through the Full preset) during play shows the full tree models in the room the
player stands in and in every room drawn or taken from the room cache afterwards, without a restart; and the other way
round for Light. No room keeps the kit it was first dressed with.
Depends on: none.
Constraints: ADR 0315 (each preset shows a prefix of one ranked list; a room's walking area and ways stay open at every
preset); PERF.35 "two levels" (Trees picks full or light per family, data/props/rules.json model_set.light_of); the
bake keeps emitting both kits' dressings (bake/room_tiles/room_emit.gd, DressingStore.TREE_KITS), so no new bake data is
needed; AGENTS.md principle 1 (one owner, old path deleted, a contract test).

Fact and owner: new: `room.build_kit` (the graphics choices a built room depends on: tree kit, land features; owner
GraphicsSettings, readers MapWindow.stamp(), RestingPool, SideDraw, MapFiller, TerrainDressing). `tools/facts.py who
tree_kit` finds no row today.

## Acceptance

- Start with Trees = Light (or the Laptop preset), walk into 6321, open Graphics and pick Full (or Trees = Full): within
  a few frames the trees around the player are the full models (trees_1119_broad_oak and kin, about 11,000 triangles),
  not Light_Tree_Broadleaf (846); no restart.
- Walk away and come back (the room comes from the room cache): still full. Switch back to Light: the light models.
- Rooms whose dressing is unchanged by the kit (no trees, no light_of pieces) are not rebuilt needlessly; walking, ways
  and doors unchanged at both settings.
- The Trees and Land features notes no longer say "drawn from now on" once they apply at once.
- Failure case to catch: far trees (side draw, map filler) full while the room you stand in is light: the mix the
  picture shows.

## Validation

Named checks: tests/tree_kit_switch_smoke.gd (map tier: on the shipped map, room 6321 started light draws the light
models; Trees set to full in the room, the full models; set to light while away in 117610 and back, the light models
again; a batch judged by its triangles against both models), tests/renderer_choice_smoke.gd (the start note names the
settings in force), tests/feature_dressing_smoke.gd (land features read through GraphicsSettings.room_build()),
tests/test_fact_owners.py (the `room.build_kit` row's forbids: no other reader or writer of the Trees setting, the
model lookup's kit or the land features choice).
Capture rooms: 6321

Deep: an off-screen capture of 6321 at the request's camera (pose 5350.09:11.79:632.85, heading 321.6, looking down
14.6) with Trees light, then full mid-run, then light again (capture console `#graphics tree_kit ...`), beside the request
picture.

## Decisions and evidence

Investigation 2026-12-16 (notes and the model sheet: <storage>/lowpoly-trees-1216/notes.md, tree-models-sheet.png).

- **What the picture shows.** The near tree is the light model Light_Tree_Broadleaf (m1121l_tree_broadleaf, 846
  triangles: smooth blob lobes on bare forked limbs), drawn for trees_1119_broad_oak / beech / elm and m1121_ash when
  Trees = light. The full models are 6,900 to 11,500 triangles with leaf-card crowns (Blender renders of the GLBs). It is
  neither a far LOD (FarLevels clusters a leaf-card crown into shards, not smooth lobes; it never swaps models) nor a
  KitLoad stand-in (one flat tint, untextured; the picture's bark is textured).
- **The user's settings at the time** (the user's own install on the test machine, user://renderer.cfg and the session
  log): the session started 21:48Z with frame cap 30 and render scale 70 % (the Laptop preset's numbers; Laptop has
  Trees light); the rooms round 6321 were built 21:49:45-21:50:08Z; renderer.cfg was rewritten at 21:50Z to the Full
  preset (tree_kit "full", prop_detail "far", cascades 4, scale 1.0); the log shows kit.swap at 21:50:12Z; the request
  came at 21:51:11Z. So the room was dressed light, then the user chose Full, and the room kept its light trees.
- **Root cause.** The tree kit is a hidden global input to room building. TerrainDressing passes GraphicsWords.light()
  into DressingSite.of() and ModelSet.entry() reads the ProjectSettings value live; the Graphics dialog only writes the
  setting (note: "drawn from now on"). SideDraw (side_draw.gd, its key holds live_tree_kit()) and MapFiller
  (map_filler.gd, likewise) rebuild on a change, so far trees turn full; but the room window's identity,
  MapWindow.stamp() and RestingPool.resting_stamp(), carries no kit, so built rooms stay light and FrameCache entries
  built light (2,800 to 6,300 rooms on this machine) come back light when revisited. Land features (live_land_features()
  in TerrainDressing, "rooms drawn from now on") has the same gap.
- **Proposed fix (one owner, no per-case patch).** (1) One read of the room-build choices,
  GraphicsSettings.room_build() (tree kit, land features), put into MapWindow.stamp() and RestingPool.resting_stamp();
  show_frame() discards a cached frame of another build, and a change re-lays the window's views the way a layout
  version change does (the baked dressings already hold both kits' families, so a redraw only picks the other family).
  (2) The kit reaches DressingSite and ModelSet.entry() as an argument from that one read, never a live ProjectSettings
  read inside model lookup; the bake's room_emit.gd passes its kit the same way instead of flipping the global setting.
  A contract test forbids reading the tree_kit setting outside GraphicsSettings (ratchet 0). (3) Notes: "applies at
  once". (4) facts.json row `room.build_kit` with its drawn_check.
- **Bake.** Part (1) and (3) are runtime only (src/runtime): no bake. Part (2) touches src/shared/rooms (ModelSet,
  DressingSite) and bake/room_tiles/room_emit.gd, which are bake inputs; their output should be byte-identical, but by
  the rules it rides the next batched bake (NEEDS BAKE), never a bake of its own. Proposed (Claude, 2026-12-16): do (1),
  (3), (4) first and land without a bake; (2) in the same branch only if a batch bake is planned, else as its follow-up.
- **Side note, not this ticket.** The start note said "automatic (Full on Forward+ ...)" while it applied frame cap 30
  and scale 70 %: the note names the launcher table's pick, not the settings in force. Worth a look on its own.

## Request picture

<keep>/finds/request-pictures/FIX.1201.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
- **Implemented 2026-12-16 (the coordinator: all four parts in one branch, land features alike, the start note too).**
  GraphicsSettings.room_build() is the one read of the Trees kit and land features (the FeatureDressing env override
  inside it). MapWindow.stamp() and RestingPool.resting_stamp() carry it; show_frame() discards a cached frame of another
  build; MapWindow.follow_build() reloads the window on a change (reload_visuals(true), the horizon kept: it draws no
  trees). NatureMeshes.follow_kit() forgets the made meshes once per kit change, for the window, SideDraw and MapFiller.
  Part 2: threading a kit argument through NatureKit's lookups (about 350 calls in 79 files) was out of proportion, so
  ModelSet.entry_in(piece, kit_light) is explicit and ModelSet.entry() asks GraphicsWords.light(): the kit held for the
  calling thread by GraphicsWords.with_kit() (a dressing job, the bake's emit of each kit), else the setting. RoomEmit
  no longer writes the setting. The start note names the stored settings' preset (preset_of) and the launcher table's
  pick beside it ("settings in force: Laptop; the launcher table would give Full ..."). The capture console takes
  `#graphics tree_kit light|full`.
- **Evidence.** tests/tree_kit_switch_smoke.gd on the shipped map: before the fix, Trees set to full in 6321 left
  trees_1119_broad_oak drawn with 846 triangles (Light_Tree_Broadleaf, the request's tree), beech 846, ancient giant 976,
  dead spreading 426: FAIL; with the fix 11459, 11298, 11745, 6110: ok, and light again after a switch made away in
  117610 (frame space:bree, the frame cache path). Bake output: a probe of RoomEmit.entry on eight fixture rooms (three
  forest, brush, field, hills, shallow, mountains), every family's stamp and emit sha256, before and after, with the live
  setting full and light: identical (<storage>/lowpoly-trees-1216/emit/).

## Handoff / resume

Updated: 2026-12-16 23:40 CET
Commit: fix/1201-tree-kit-1216
Implemented: all four parts (one read, window and cache stamps, kit held per dressing and bake emit, notes, facts row
room.build_kit with its forbids) and the start note.
Validation: tests/tree_kit_switch_smoke.gd ok with the fix, FAIL on 753bd2946d (the bug reproduced);
tests/renderer_choice_smoke.gd ok; tests/test_fact_owners.py ok; bake emit byte-identical on the fixture probe.
Next action: the gate's verdict, then the coordinator lands it with the next batched bake (bake inputs changed).
Blockers / unverified: the capture of 6321 waits for a free capture slot (none while a package runs).

## Request picture

<keep>/finds/request-pictures/FIX.1201.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
- **Implemented 2026-12-16 (the coordinator: all four parts in one branch, land features alike, the start note too).**
  GraphicsSettings.room_build() is the one read of the Trees kit and land features (the FeatureDressing env override
  inside it). MapWindow.stamp() and RestingPool.resting_stamp() carry it; show_frame() discards a cached frame of another
  build; MapWindow.follow_build() reloads the window on a change (reload_visuals(true), the horizon kept: it draws no
  trees). NatureMeshes.follow_kit() forgets the made meshes once per kit change, for the window, SideDraw and MapFiller.
  Part 2: threading a kit argument through NatureKit's lookups (about 350 calls in 79 files) was out of proportion, so
  ModelSet.entry_in(piece, kit_light) is explicit and ModelSet.entry() asks GraphicsWords.light(): the kit held for the
  calling thread by GraphicsWords.with_kit() (a dressing job, the bake's emit of each kit), else the setting. RoomEmit
  no longer writes the setting. The start note names the stored settings' preset (preset_of) and the launcher table's
  pick beside it ("settings in force: Laptop; the launcher table would give Full ..."). The capture console takes
  `#graphics tree_kit light|full`.
- **Evidence.** tests/tree_kit_switch_smoke.gd on the shipped map: before the fix, Trees set to full in 6321 left
  trees_1119_broad_oak drawn with 846 triangles (Light_Tree_Broadleaf, the request's tree), beech 846, ancient giant 976,
  dead spreading 426: FAIL; with the fix 11459, 11298, 11745, 6110: ok, and light again after a switch made away in
  117610 (frame space:bree, the frame cache path). Bake output: a probe of RoomEmit.entry on eight fixture rooms (three
  forest, brush, field, hills, shallow, mountains), every family's stamp and emit sha256, before and after, with the live
  setting full and light: identical (<storage>/lowpoly-trees-1216/emit/).

## Handoff / resume

Updated: 2026-12-16 23:10 CET
Commit: records/lowpoly-trees-1216 (this record only)
Implemented: nothing yet; cause found and proposed fix recorded.
Validation: read-only investigation: model renders and triangle counts, the user's renderer.cfg and session log, code.
No capture taken (the models and the timeline settle it).
Next action: implement parts (1), (3), (4) on a fix branch (one Opus worker, medium effort, about half a day), then the
fast smoke and the 6321 capture.
Blockers / unverified: the Laptop-preset start is read from the start note's cap and scale, not from a saved copy of the
old renderer.cfg.
