---
id: "FEAT.88"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.88"
owner: "unassigned"
closed: "2026-11-28"
---

# FEAT.88 — Runtime leftovers after R9: MapLayout forwarders, GroundEdges forwarders, EntityView privates
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Left by R9 (2026-10-22, opt/r9), each needing a shared or out-of-scope file:
- 14 MapLayout forwarders still called by geometry_ops.gd, world_terrain.gd or GroundHeight: authored_rect, authored_cell,
  authored_centre, authored_dims, authored_storey, authored_size, centre_cell, base_cell, land_sampler, members_of,
  spaces_from, key_of, resolve_key, footprints; and MapRoomView.SIZE (world_terrain.gd). world_terrain/GroundHeight are
  shared with the mountain session: coordinate before editing.
- local_space_root.gd's 7 GroundEdges forwarders; EntityView and MapExplorer delegates.
- src/bodies/* reaching into EntityView privates (view._animator, ...).
- ~130 inline XMesh.new() primitive builds (town_model, smial, portal_icon, ...) that could use ShapeLibrary.make_*.
- A comment in src/runtime/world/shaders/palette.gdshaderinc names MapRoomView.LEVEL_HEIGHT (now Grid.LEVEL_HEIGHT).
- local_spaces_synthetic_smoke prints "Lambda capture at index 0 was freed" (passes); check whether main does too.

## Acceptance

- No one-line forwarders left outside geometry_ops.gd (FEAT.83); modules use each other's public API only.
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

Done on feat88/leftovers (2026-10-22), parts 1-6 of the coordinator's split:

1. LocalSpaceRoot's 7 GroundEdges forwarders (blends_with_land, land_sides_of, LAND_ROUND, from_land, land_between,
   stands_on_land, stated_ground) deleted; callers (ground_textures.gd, 4 tests) use GroundEdges.
2. EntityView: 105 one-line forwarders gone. The body parts are components, one per figure, each holding its own
   state: `view.marks` (BodyMarks), `.actions` (BodyActions), `.moves` (BodyMoves), `.saddle` (BodySaddle),
   `.weapons` (BodyWeapons), `.fader` (BodyFade); BodyModel stays the static builder. set_title/set_title_colour
   went to `view.plate`; mounted_on() is `view.saddle.mount`, side()/weapon_name()/weapon_kind() are BodyWeapons'
   fields. MapExplorer: 77 one-line forwarders (update_vitals among them), 11 property delegates and 5 constant
   aliases gone; callers use camera_controller, session_controller, navigator, document, ... directly; the
   controller fields the delegates reached are public (fight_over_ms, fps_map_angle, loader_first_person,
   context_from_minimap, overlay_watch_due, overlay_worker).
3. src/bodies/* no longer reach into EntityView privates (about 550 lines did): state used by one part moved into
   it; what several share is EntityView's public body (model, skeleton, animator, life, clips, action_clips,
   variants, recoveries, transitions, dead, shown, floored, model_y/z/yaw/pitch, float_offset, fidget_at,
   gait_scale, stylised). Stopping a one-shot is BodyActions.cut(); a new body is forget_body() on marks, saddle
   and moves. The spirit's and the drip's materials come from MaterialLibrary (EntityView's 2 static vars gone).
4. palette.gdshaderinc names Grid.LEVEL_HEIGHT.
5. "Lambda capture at index 0 was freed" (main printed it too): Walker's turn after a walk ran on a
   SceneTreeTimer after the first explorer's figure was freed; the lambda's is_instance_valid() came too late
   (Godot checks the captures before the body runs). Later.after(owner, seconds, call) (src/runtime/core/later.gd) holds
   the owner weakly and skips the call once it is gone; the 9 timer-plus-captured-node sites use it.
6. 96 inline primitive builds use ShapeLibrary.make_* (portal_icon 24, town_model 17, smial 11, ...).

Proof: room_fingerprint 0 of 3094 rooms differ; space_dump --all and --nodes 0 differences (against origin/main
80f5bfce6); architecture_smoke green, allowlist lowered (hud_probe, perf_probe app_lookup; entity_view static_var;
body_marks material_new).

## Handoff / resume

Updated: 2026-10-22 CEST
Commit: feat88/leftovers (see the branch head)
Implemented: parts 1-6 above.
Validation: see "Decisions and evidence"; the quick gate line is in the session report.
Next action: the MapLayout/terrain forwarders with the mountain session; the allowlisted forwarders by file.
Blockers / unverified: the call-site rewrite was checked by tests and a receiver scan; scripts_compile_smoke
  does not catch a call to a missing method on a typed script class (it loads), so an untested caller of a
  removed forwarder would fail at run time only.
Done on feat88/leftovers-2 (2026-10-24):
- MapExplorer's last 15 forwarders are gone (fps_direction ... settle_size); the space tests, the editor's pointer
  files, 6 tools and spaces_index_smoke/hud_probe/perf_probe (string calls and has_method) use camera_controller,
  startup_watch, navigator, room_menu and walker. MapExplorer has no one-line forwarder left.
- 23 more primitive builds use ShapeLibrary: new make_plane (size, subdivide), make_quad (size, centre) and
  make_capsule. Every Quad/Plane/Capsule build in src/ is a make_* now but local_space_root's 1620 (it resizes the
  plane by a condition afterwards, so it is make_plane plus the later assignments, kept).
- tests/architecture_smoke.gd counts `forwarder` (a function whose whole body is one call of another object's
  function of the same name, with or without return; has/is_empty/clear/size, `_` names and super. are not); the
  allowlist holds today's 210 in 32 files, each with its reason, counts only falling. The biggest are the editor's
  split (geometry_editor 59), room_occupants 47, combat_director 23 (router handlers), MapLayout/MapTerrain/WorldTerrain
  (the mountain session's files, below).
- Proof: against origin/main 38b4b6e7c, space_dump --all --nodes 0 differences, room_fingerprint 0 of 3094 differ.
Left:
- The MapLayout forwarders, world_terrain.gd, GroundHeight (FEAT.83 step 5): not touched, shared with the mountain
  session; they are in the allowlist (map_layout 14, map_terrain 11, world_terrain 9).
- Primitive builds left (11, no design change fits a mechanical move): room_doors 695/707 (the RNG draws' order),
  1016 (sphere sets only its segments), 1159/1193 (a bar sized by its transforms); town_model 275 and smial 623 (a
  bush's height from its own radius); combat_director 178 (sized elsewhere); body_marks' bond ring (sized per
  state); local_space_root 1620.
- The 210 allowlisted forwarders: each moves with its callers when its file is next touched (the allowlist's
  reasons say what they delegate to).
Proposed TODO / changelog text: FEAT.88 mostly done: EntityView's body parts are components, MapExplorer's
  delegates gone but 15 the space tests call, the "Lambda capture" warning fixed at its source (Later.after()).

Done on feat/forwarders-88 (2026-11-28):
- Checked the "Left" list against origin/main 9fcca6a85: the MapLayout, MapTerrain, WorldTerrain and GroundHeight
  forwarders are already gone (ARCH.3, ARCH.13, ARCH.16 and later work removed them with their callers); the
  allowlist's `counts.forwarder` was already {} and no function of those four files is a one-call forwarder. Only five
  stale `reasons.forwarder` rows were left (world_terrain, ground_edges, group_frames, ground_discovery,
  map_presentation, all with count 0); they are deleted. No code moved, so no fingerprint or dump was needed.
- Not touched: src/runtime/editor/ (FEAT.286 pending).
Left: no allowlisted forwarder remains (counts empty); the 'Left' primitive-build list above (11) is still open.
