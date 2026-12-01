# Code facts for the distance dial and the landscape camera (read on main, 2026-11-16)

Read-only notes for the tickets FEAT.291-300. Paths are under `src/runtime/` unless they start with `src/` or `data/`.
Line numbers drift: search by name. Check each fact before relying on it.

## Camera
- `world/camera_rig.gd` (`OrbitRig`): the orbit camera. Default `pitch = 0.8` rad (46 deg); the player's range is
  **0.25-1.35 rad** (clamped in `_unhandled_input`); yaw default 0; fov 40; play size `zoom_base = 21` (`app/map_explorer.gd`),
  distance = size / (2 tan(fov/2)) x max(1, 1.6/aspect), about 29 units at size 21; closest size 8 x room_scale.
  Right-drag turns and tilts, wheel zooms, middle-drag pans. **No keyboard yaw/pitch/zoom** (`hud/key_map.gd` has no camera
  actions). **Pitch, yaw and zoom are not persisted** (`saved_settings()` in map_explorer.gd).
- Keep-out: the rig keeps the camera out of the land by lifting pitch (`keep_lift`) or moving in (`keep_share`),
  `keep_out` / `kept`, `KEEP_*` constants, `KEEP_STEEPEST = 1.35`. While the rig keeps the line clear the land cut is off
  (`OrbitRig.keeps()`).
- `app/camera_controller.gd`: one-shot views `focus_room` (size 21, north; Escape resets to it), `nearby_view` (340),
  `overview`; `set_first_person` / `toggle_first_person`; `pace_zoom`; `land_cut()` (feeds `WorldTerrain.look`, shader
  uniforms `look_at`, `cutaway` in `world/shaders/world_terrain.gdshader`); `fps_direction`.
- **No camera mode enum.** The only mode is the first-person bool (action `first_person`, keys V / Shift+V, persisted as
  `"first_person"` in user://map-loader.json and profile prefs). Travel zoom and the combat camera are overlays.
- `world/travel_zoom.gd`: eases out on steady stepping (2 steps in 4 s), `MAX_SIZE 68.6`, `ROCK_MAX_SIZE 40`.
- `world/combat_camera.gd`: closes in on a fight, shake/jolt.
- Between camera and figure today: land cut (above); room walls `WallFade.fade_walls` -> `Chamber.fades()` (the wall
  plane separates eye and subject and fills more than `FADE_SHARE 0.055` of the screen height); kit walls
  `SideKitDraw.fade()` (`FADE_REACH 48`); lids `WindowRoofs.update_roofs` (the lid over you is taken off, others fade by
  `blocks()` / `looms()`); instance rock `InstanceSurround.update_view`. **Trees have no line-of-sight fade**; dark-wood
  crowns dissolve only when looking down (`palette_canopy.gdshader`, globals `canopy_open`, `focus_point`); band trees on a
  closed side hide with their wall (`fade_hides`).
- Exits: `RoomExits.marker_label` (SteadyLabel, `visibility_range_end = 65`), `build_exit_marker`, `stand_signs`,
  `build_guide` (dotted line, hidden by default), `world/exit_lines.gd`.

## Movement keys
- `move.north/west/south/east/up/down`: keypad 8/4/2/6/7/1 and W/A/S/D/E/Q (`hud/key_map.gd`). `InputController` ->
  `play_action` -> `navigator.move_key(direction)`: absolute compass words to MUME.
- Relative letters (FEAT.292): one mapping, `RelativeKeys` (`world/relative_keys.gd`: `quadrant()` with an optional held
  quadrant for hysteresis, `word()`, `letter_for()`). First person: `CameraController.fps_direction` ->
  `RelativeKeys.word(letter, fps.facing_index(), fps.vertical())` (nearest quadrant, unchanged). Third person:
  `CameraController.third_keys` (`app/third_person_keys.gd`, `ThirdPersonKeys`): bearing from the rig's yaw, quadrant held
  past 45+5 degrees, stair rule `stair_for()`, letters at the exits (`show()`, under the room view as `KeyLetters`, at
  `RoomExits.EXIT_POINTS`), quarter turns (`turn()`, actions `view.turn_left/right`: comma/period, Left/Right). Only
  `InputController.play_action()` with `compass` false maps; the keypad, typed words, aliases and speedwalk never do. The
  high view stays absolute. Setting: `third_keys.on`, map-loader.json `relative_keys`.

## Indoors, lids
- Ceilings (`rooms/room_ceiling.gd`) are built and shown **only in first person** (`window.show_ceilings`); the orbit
  camera never shows them. Building lids (`MapRoof`) are the orbit camera's: the one over the current room is taken off.
- Storeys: `MapWindow.window_rooms` draws the body's storey down to `floor_storey`; `Storeys.drawn_with` / `shown_storeys`.
- `world/instance_surround.gd` builds rock or ground round instance rooms, never over a room; it fades when the line to the
  eye dips under it. In an instance the orbit camera has no collision with walls or ceilings; limits are `max_zoom`
  (`clamp(extent x 1.3, 40, 250)`), `pan_bounds`, and the land/rock keep-out.

## Room trees and scenery
- `TerrainDressing.build_details()` (`rooms/terrain_dressing.gd`): 64 candidate points from `border_point` (thick near closed
  sides, thin in the middle, near-zero round exits); forest trees `(7 + biome_density x 9) x density`, at most 64.
  Keep-outs: `fits()` (walkable cross `TerrainFacts.CLEARANCE 2.5`, roads via `MapTerrain.clear_of_roads`, trees tested by
  trunk), `add()` (`MAX_FOOTPRINT 2.6`), `stand_tall`; then in `lay_groups`: roads again, miniature `room.kept_clear`,
  `GroundEdges.cut_feet_near`, cliffs (`RoomFaces.cliff_facts`, `GroundEdges.cliff_clear`); later
  `PropSlots.clear_scatter` removes instances under buildings.
- `lay_groups`: one `MultiMeshInstance3D` per piece kind per room, a direct child of the `MapRoomView`, named
  `Terrain_<kind>`; format TRANSFORM_3D with per-instance COLOR (the tint), **no custom data**. Kit trees get
  `visibility_range_end = NatureKit.trial_range()` (120 near/normal, none far). Shadow twin: `NatureKit.cast_tree_shadow`
  (`TREE_SHADOW_NEAR 48`).
- Shaders: `world/shaders/palette.gdshader`, `palette_cutout`, `palette_canopy`, `palette_fade`; all include
  `palette.gdshaderinc`, whose one shared `vertex()` sets `instance_tint = COLOR` and `detail_point` from MODEL_MATRIX. A
  scale can be applied there (`VERTEX *= s`, the instance origin is the feet), but: the function is shared by every palette
  material (walls, props, filler), so gate it; COLOR is taken, so use an instance uniform or INSTANCE_CUSTOM; a GPU
  **up**scale would be culled by the CPU-side AABB (shrinking is safe); the shadow twin shares the material;
  `detail_point` must be computed before the scale.
- `BatchPoses` (`core/batch_poses.gd`) keeps the instance transforms as meta `poses`. Readers: `PropSlots.occupied` (all
  decorative `Terrain_` batches as footprints, radius `NatureKit.radius_of(kind)` x scale.x) and `PropSlots.clear_scatter`
  (shrinks overlapping instances to 0.0001 in the MultiMesh and the poses; **indices must match**); `SightLand`,
  `room_mobs`, `notable_mobs` read only marked or `Band*` batches.
- `MapWindow` (`world/map_window.gd`): orbit detail `radius = 8` cells (128 units), `limit 289` rooms; first person
  `EYES_REACH 5` (2 inside). `refresh(id)` runs on each step (sets `current`, queues new rooms nearest first, rests or
  retires the ones that left). No per-room signal; WindowHooks (`world/window_hook.gd`) poll `attached.current`.
- `MapFiller` (`world/map_filler.gd`): trees in cells without rooms round forest rooms. Cell distance 1-2: 14 real trees,
  height 5-8; from distance 3: 4-6 crown masses, 2.7-4 units across, half height. Chunks of 8 cells, one MultiMesh per
  region and kind; tiers near/normal/far: reach 150/200/240, cap 1500/2500/2500.
- `NatureKit` (`rooms/nature_kit.gd`): `scale_for(piece, height)`, `trial_range()`, `radius_of(kind)`, where every tree,
  bush and rock model and its height are chosen.
- Sides: `SideDraw.poses_of` / `build_tile` and `SideKitDraw.build` draw every baked side piece (`side_pieces.bin`); tiles
  rebuild on a budget (`TILES_PER_FRAME 2`); reaches 130/190/250; pieces that close a side are never cut (FIX.505).
- Entrances, towers, house models: `PortalIcon.place_model` (fit to footprint, `tallest` cap). Props: `MapProps.place`,
  `PropDetail.apply` (fade past 45/70/110). Everything standing on land gets its height from `Placement.place`.
- Room content scale: `MapLayout.scale_of(id)`; miniatures re-make MultiMesh patches at their scale (`LocalSpaceRoot`).

## Settings and tiers
- `render/graphics_settings.gd`: `prop_detail` (near/normal/far), `tree_kit`, `tree_shadows` (off/near/all), `land_detail`,
  `barrier_detail`. Presets: laptop (scale 0.67, 30 fps, no shadows, props near, classic trees), balanced, full. There is
  no ThinkPad-specific setting; the weak machine runs the laptop preset.
