---
id: "FIX.1201"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After switching Trees light to full mid-game the room in view and rooms from the cache draw the full models without restart", "visual": "Room 6321 on Full shows the full broadleaf models near the player"}
topic_plan: "self"
fast_check: "Headless smoke: build a fixture room with Trees light, switch to full, step the window: the room's dressing names the full models and MapWindow.stamp() differs; a cached frame of the other kit is discarded"
deep_check: "Off-screen capture of 6321 on the Full preset after a light start, request camera, beside the request picture"
landed: "63679cd25803 2026-12-17"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
review: {"reviewer": "independent re-reviewer (not named in the file)", "day": "2026-12-17", "sha": "63679cd258", "verdict": "land", "check": ["tree_kit_switch_smoke"], "source": "<storage>/reviews/fix1201-rereview.md", "landed": "63679cd25803 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["fec118245d627d5e359d44ef8d9d79e1"]
visual_proof: {"landed": "63679cd25803 2026-12-17", "scope": "8f40aa3dd733e879bb8292f6600c78b9b376d98c2a97bacd87254b46447d9001", "cameras": ["6321|5350.09:11.79:632.85:321.6:14.6"], "pictures": ["<keep>/finds/after-pictures/FIX.1201/3b260342504f3dee30617f00d1a8c85f365da098a473582e3952015039a7072d-2026-12-24-6321-player.png", "<keep>/finds/after-pictures/FIX.1201/ee35df6f6fbabbe566f96a98d203afe12ba6f0af99a8df5bad28195b53833fb2-2026-12-24-6321-overview.png"], "condition": "Room 6321 on Full shows the full broadleaf models near the player", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: in 6321 the full-detail broadleaf tree now stands at the spot in front of the player where the request picture (FIX.1201.webp) showed the low-poly tree, and the trees around the player are full models (6321-player); the overview shows the full-tree room (6321-overview)"}
closed: "2026-12-24"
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
  GraphicsSettings.room_build() is the one read of the Trees kit and land features (the land features env override
  inside it, GraphicsSettings.LAND_FEATURES_ENV). MapWindow.stamp() and RestingPool.resting_stamp() carry it;
  show_frame() discards a cached frame of another build; MapWindow.follow_build() reloads the window on a change
  (reload_visuals(true), the horizon kept: it draws no trees). NatureMeshes.follow_kit() asks ModelMeshes.follow(), which
  forgets the made meshes once per kit change (the kit each prefix was made under is in ModelMeshes' memo), for the
  window, SideDraw and MapFiller. The start note names the stored settings' preset (preset_of) and the launcher table's
  pick beside it ("settings in force: Laptop; the launcher table would give Full ..."). The capture console takes
  `#graphics tree_kit light|full`.
- **Part 2, redone 2026-12-17 (land gate of bake1216i: no static var, no thread id).** The kit is passed explicitly:
  NatureKit's model lookups (entry_of, path_of, the sizes, scale_for, is_tree/is_kit_tree/is_rock/is_plant) take a
  `light` argument and ask ModelSet.entry_in(piece, light); ModelSet.entry() is gone. The dressing hands
  DressingSite.light to every lookup it makes (TerrainPlacing, FeatureDressing, SideDressing and its Wood, CanopyStand,
  DressingPlan, PiecePlacer, DressingKeepOuts); DressingJob and RoomEmit pass the kit into DressingSite.of() and nothing
  else, so RoomEmit no longer writes the setting and GraphicsWords holds no state. A lookup handed no kit (runtime drawing
  code) reads the setting, GraphicsWords.light(); facts row room.build_kit allows that read only in NatureKit and the
  three placing helpers' defaults. The full and light entries share every flag (tree, rock, plant), so only sizes and
  paths change with the kit.
- **Evidence.** tests/tree_kit_switch_smoke.gd on the shipped map: before the fix, Trees set to full in 6321 left
  trees_1119_broad_oak drawn with 846 triangles (Light_Tree_Broadleaf, the request's tree), beech 846, ancient giant 976,
  dead spreading 426: FAIL; with the fix 11459, 11298, 11745, 6110: ok, and light again after a switch made away in
  117610 (frame space:bree, the frame cache path). Bake output: a probe of RoomEmit.entry on eight fixture rooms (three
  forest, brush, field, hills, shallow, mountains), every family's stamp and emit sha256, with the live setting full and
  light: identical before the fix, after the first version and after the redesign (<storage>/lowpoly-trees-1216/emit/,
  redesign-live-*.txt). Capture of 6321 at the request's camera, light start, Full, light again:
  <storage>/lowpoly-trees-1216/capture/sheet.png.

## Handoff / resume

Updated: 2026-12-17 02:10 CET
Commit: fix/1201-tree-kit-1216
Implemented: all four parts and the start note; part 2 redone without static vars (kit passed explicitly); the land
gate's three reds fixed (tiers.txt, the launcher export list, architecture_smoke static_var).
Validation: test_tiers_declared, test_launcher_export, test_fact_owners, architecture_smoke, renderer_choice_smoke,
feature_dressing_smoke, terrain_facts_smoke, distance_dial_smoke, piece_placer_smoke, tree_kit_switch_smoke ok; bake
emit byte-identical on the fixture probe.
Next action: the gate's verdict, then the coordinator lands it with the next batched bake (bake inputs changed).
Blockers / unverified: none.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: 63679cd258. That is the landed commit. Verdict: LAND, no blockers, four notes. Original: <storage>/reviews/fix1201-rereview.md.

## Independent review 2026-12-17 · 63679cd258 · independent re-reviewer (not named in the file)

- reviewer: independent re-reviewer (not named in the file)
- day: 2026-12-17
- sha: 63679cd258
- verdict: land
- check: tree_kit_switch_smoke
- source: <storage>/reviews/fix1201-rereview.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request fec118245d627d5e359d44ef8d9d79e1 (<keep>/finds/remote/records), room 6321, camera pose 5350.09:11.79:632.85:321.6:14.6, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 63679cd25803 2026-12-17. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests fec118245d627d5e359d44ef8d9d79e1)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1201/3b260342504f3dee30617f00d1a8c85f365da098a473582e3952015039a7072d-2026-12-24-6321-player.png
- <keep>/finds/after-pictures/FIX.1201/ee35df6f6fbabbe566f96a98d203afe12ba6f0af99a8df5bad28195b53833fb2-2026-12-24-6321-overview.png
