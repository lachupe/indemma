# ticket: P.15
extends SceneTree

# Where a frame goes (TODO P.15, the frame-cost round of 2026-10-07): at a fixed room and the play camera, once the
# view has settled, the frame's time (wall, the renderer's CPU, the GPU), primitives, draw calls and objects, then
# the same with one class of thing switched off at a time, as a table. Run off screen on the real GPU, never on the
# user's display:
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=mobile --size=1920x1080 --expect=Intel \
#       --done='^FC done' -- --script res://tools/frame_cost_probe.gd -- --map=$(tools/store_paths.py map) \
#       --rooms=117089,118141 [--settle=4] [--measure=3] [--only=base,sun_shadow_off,...] [--census=40] [--zoom=150]
#       [--enter=117184] [--fps] [--limit=900] [--render-scale=0.75] [--alpha]
#       [--alt-shader=res://a.gdshader[,res://b.gdshader]] [--shot=DIR] [--props=near|normal|far]
#
# --render-scale=S: the root viewport's 3D drawn at the share S (RenderScale.choose(): FSR 1 below 1.0 on
# Forward+, bilinear on Mobile and Compatibility), the game's own flag; without it the probe draws at 1.0 (its
# user:// is the run's own, so no saved choice reaches it). The `FC project` line gives the scale and the mode.
#
# --rooms: local room ids, each measured in turn (the body relocated there). --enter=<id>: after the LAST room of
# --rooms has settled, a step into that room (an instance's room from its door room) which is then what is measured.
# --zoom: the orbit camera's size instead of the play zoom. --fps: first person. --census=N: the N heaviest groups
# of what is drawn, by the scripts above each node and its name.
# --alt-shader: another version of the floor's shader (TODO P.16): every material drawn with terrain.gdshader or
# terrain_land.gdshader (and with
# terrain_cliff.gdshader, the second path) is switched to it for the row `alt_shader`, A-B-A as the others, so that two
# versions of the shader are timed in one run under one GPU clock; both are compiled before the base is measured.
# --alt-repeat=N: that row N times, for a median of the pairs when the clock moves.
# --alt-land=res://x.gdshader: the same for the land's rings (world_terrain.gdshader), in the row `alt_shader`.
# --bake: the game's own land bake at --bake-detail=low|medium|high (Graphics > Land detail; without --bake the probe sets
# it off), the rows live_ring0 (ring 0 held live, rings 1-7 baked), baked_ring0, live_far (rings 1-7 held live, ring 0
# baked) and baked_far (all from the bake) alternating, --bake-repeat=N times.
# surf_mountain_off, surf_ground_off, surf_both_off: the land's picture surfaces off (land_surfaces()), every run.
# fine_off: Graphics > Fine ground off for the row (fine_ground()), --fine-repeat=N times; with --shot also DIR/<room>-fine_off.png.
# The shots are taken with the HUD hidden.
# --land-mesh=4|adaptive|2|1: ring 0's cut (Graphics > Land mesh).
# --sky-clouds=flat|volumetric: Graphics > Sky clouds for the run (FEAT.378); one run each, the rows compared across runs.
# --sky=clear|cloudy|rain|storm|...: the Sky menu's weather preview the run is measured under (clear unless given).
# --mesh-rows [--mesh-repeat=N]: rows mesh_4 and mesh_2, Land mesh switched from --land-mesh for the row (land_mesh()).
# borders_off: the natural barrier sides (hedges, banks, rocks, growth: the nodes under a frame in the group RoomBorders.BARRIER, the
# class `borders`) hidden for the row; the census line class=borders gives their nodes, instances and triangles, and the row's
# draws / vis_draws against the base's give the draw calls (FEAT.91 package 1, docs/tasks/natural-separators/BASELINE.md).
# --wireframe: with --shot, also DIR/<room>-wire.png, the view drawn as wireframe.
# --shot=DIR: the view saved as DIR/<room>-base.png after the base, DIR/<room>-alt.png with --alt-shader or --alt-land,
# DIR/<room>-baked.png with --bake.
#
# Every switch works on the RenderingServer's instance (hidden, or casting no shadow) and is put back from the node,
# so nothing in the tree changes and no class of thing drags its children along. The classes are told by the scripts
# above a node and by its name (classify()): keep it in step with the scene. `base` is measured first, in the middle
# and last; the spread between the three is the noise the other rows must beat (the GPU's clock moves under the
# balanced power profile). A row's cost is base minus the row: what the frame gets back with the class gone, which
# is not the same as what it costs alone (a class hidden uncovers what was behind it).
#
# Lines: `FC room=... row=... wall=.. cpu=.. gpu=.. prims=.. vis_prims=.. shadow_prims=.. draws=.. vis_draws=..
# shadow_draws=.. objects=.. n=..` (medians over the frames of --measure seconds), `FC census ...`, `FC levels ...`, `FC done`.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node
var vp: RID
var room: String = ""
## class -> Array[GeometryInstance3D]
var groups: Dictionary = {}
var lights: Array[Light3D] = []
var _tris: Dictionary = {}
var _lods: Dictionary = {}
## ShaderMaterial -> [its own shader, the alternative] (--alt-shader)
var _alt: Dictionary = {}

func _initialize() -> void:
	land_detail_setting()
	call_deferred("run")

func wait(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * 1e6)
	while Time.get_ticks_usec() < until:
		await process_frame

func settle(seconds: float) -> void:
	await HeadlessWorld.settle_quiet(self, app, 3600)
	await wait(seconds)

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "900"))).timeout.connect(func() -> void:
		print("FC OUT OF TIME")
		print("FC done")
		quit(2))
	print("FC adapter %s / %s, method %s, driver %s, window %s, viewport %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), str(DisplayServer.window_get_size()), str(root.size)])
	var scale: float = RendererChoice.scale_from(OS.get_cmdline_user_args())
	RenderScale.choose(root, scale if scale > 0.0 else 1.0)
	print("FC project msaa=%s shadow_size=%s soft=%s lod_threshold=%s scaling=%s scaling_mode=%d" % [
		str(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")),
		str(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")),
		str(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")),
		str(ProjectSettings.get_setting("rendering/mesh_lod/lod_change/threshold_pixels")), str(root.scaling_3d_scale),
		root.scaling_3d_mode])
	if HeadlessWorld.flag("pieces"):
		pieces()
		print("FC done")
		quit(0)
		return
	# --props=near|normal|far: the Graphics dialog's small-prop detail for the run (the place cover's and the forest
	# band's tiers, MapFiller), as the dialog would set it; without it the project's default.
	if not HeadlessWorld.argument("sky-clouds", "").is_empty():
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.SKY_CLOUDS_KEY], HeadlessWorld.argument("sky-clouds"))
	# --land-light=map|natural: Graphics > Land light for the run (FEAT.382 C).
	if GraphicsSettings.set_live_land_light(HeadlessWorld.argument("land-light", "")):
		print("FC land light %s" % GraphicsSettings.live_land_light())
	if not HeadlessWorld.argument("props", "").is_empty():
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY], HeadlessWorld.argument("props"))
	print("FC props %s" % GraphicsSettings.live_prop_detail())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		print("FC done")
		quit(1)
		return
	var rooms: PackedStringArray = HeadlessWorld.argument("rooms", "117089").split(",", false)
	app.initial_reference = "local:" + rooms[0]
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	var empty: String = await HeadlessWorld.await_drawn_view(self, app, float(HeadlessWorld.argument("warm-wait", "480")))
	if not empty.is_empty():
		print("FC REFUSED (FIX.556): %s" % empty)
		print("FC done")
		quit(3)
		return
	app.world_clock.set_preview(12.5, 0.0)
	app.weather.set_preview(HeadlessWorld.argument("sky", "clear"), "none", "none")
	var settle_s: float = float(HeadlessWorld.argument("settle", "4"))
	for index: int in range(rooms.size()):
		room = rooms[index]
		if index > 0:
			app.navigator.confirm_room(room, true)
		await settle(settle_s)
		var enter: String = HeadlessWorld.argument("enter", "")
		if index == rooms.size() - 1 and not enter.is_empty():
			var ok: bool = app.navigator.request_room(enter)
			print("FC step %s -> %s: %s" % [room, enter, str(ok)])
			room = enter
			await settle(settle_s + 2.0)
		if not HeadlessWorld.argument("zoom", "").is_empty():
			(app.rig.camera as Camera3D).size = float(HeadlessWorld.argument("zoom"))
			app.rig.update_camera()
			await settle(2.0)
		if HeadlessWorld.flag("fps"):
			app.camera_controller.set_first_person(true)
			await settle(3.0)
		await measure_room()
		if HeadlessWorld.flag("fps"):
			app.camera_controller.set_first_person(false)
	print("FC done")
	quit(0)

## The class a drawn node belongs to, from the scripts above it, its path and its name.
func classify(geo: GeometryInstance3D) -> String:
	var chain: String = signature(geo)
	var name: String = str(geo.name)
	var path: String = str(app.get_path_to(geo))
	var low: String = name.to_lower()
	if chain.contains("SkyDome") or chain.contains("WeatherView") or chain.contains("MapLighting"):
		return "sky"
	if chain.contains("HorizonView") or chain.contains("MapHorizon") or chain.contains("HorizonLandmarks") or chain.contains("FarWays") or name == "DistantMap":
		return "horizon"
	# The bake's water (WaterReaches: its sheets, falls and crash) is the water's, though it hangs under the land's node.
	if path.contains("WaterReaches"):
		return "water"
	if chain.contains("world_terrain") or path.contains("WorldTerrain"):
		return "land"
	if chain.contains("InstanceSurround"):
		return "surround"
	if chain.contains("map_filler") or path.contains("MapFiller"):
		return "filler"
	# The natural barrier sides (RoomBorders.BARRIER, set where a side's border is built): hedges, banks, rocks, growth.
	if is_barrier(geo):
		return "borders"
	if name.begins_with("RockCap") or name.begins_with("Mouth") or path.contains("/Rock"):
		return "rock_mass"
	if chain.contains("RoomOccupants") or chain.contains("EntityView") or chain.contains("BodyModel") or chain.contains("RetargetedBody") or geo.get_parent() is Skeleton3D:
		return "figures"
	if low.contains("water") or path.to_lower().contains("water") or uses_shader(geo, "water"):
		return "water"
	if low.contains("cliff") or path.to_lower().contains("cliff") or uses_shader(geo, "cliff"):
		return "cliffs"
	if path.contains("/Props/") or chain.contains("RoomObjectView"):
		return "props"
	if geo is MultiMeshInstance3D:
		if low.contains("tree") or low.contains("wood_") or low.contains("canopy") or low.contains("crown") or low.contains("fir"):
			return "trees"
		if low.begins_with("band"):
			return "bands"
		# SideDraw's pieces (FEAT.314): its kit walls (under a kit edge's node, "Kit_...") apart from its other pieces (thickets, stones, posts).
		if path.contains("SideDraw"):
			return "side_kits" if path.contains("/Kit_") else "side_pieces"
		return "scatter"
	if path.contains("/Ground/") and (low.contains("terrain") or low.contains("floor") or low.contains("surface")):
		return "room_ground"
	if path.contains("/Ground/"):
		return "ground_parts"
	if path.contains("MapRoom_"):
		return "room_built"
	return "other"

func is_barrier(geo: Node) -> bool:
	var at: Node = geo.get_parent()
	while at != null and at != app:
		if at.is_in_group(RoomBorders.BARRIER):
			return true
		at = at.get_parent()
	return false

func uses_shader(geo: GeometryInstance3D, part: String) -> bool:
	var material: Material = geo.material_override
	if material == null and geo is MeshInstance3D and (geo as MeshInstance3D).mesh != null and (geo as MeshInstance3D).mesh.get_surface_count() > 0:
		material = (geo as MeshInstance3D).get_active_material(0)
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		return (material as ShaderMaterial).shader.resource_path.contains(part)
	return false

## The scripts above a node (their class names, or file names), nearest last, then the names of the two nodes above
## it without their numbers.
func signature(geo: Node) -> String:
	var parts: PackedStringArray = []
	var names: PackedStringArray = []
	var at: Node = geo.get_parent()
	var depth: int = 0
	while at != null and at != root:
		var script: Script = at.get_script()
		if script != null:
			var label: String = str(script.get_global_name())
			if label.is_empty():
				label = script.resource_path.get_file().get_basename()
			if not label.is_empty() and (parts.is_empty() or parts[0] != label):
				parts.insert(0, label)
		if depth < 2:
			names.insert(0, strip(str(at.name)))
		depth += 1
		at = at.get_parent()
	return ">".join(parts) + "/" + "/".join(names)

func strip(text: String) -> String:
	var out: String = ""
	for i: int in range(text.length()):
		var c: String = text[i]
		if not c.is_valid_int() and c != "@" and c != "_":
			out += c
	return out

## Triangles of a mesh at its full detail, and how many of its surfaces carry lighter levels.
func triangles(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var key: int = mesh.get_instance_id()
	if _tris.has(key):
		return _tris[key]
	var total: int = 0
	var with_lods: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var data: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		var count: int = int(data.get("index_count", 0))
		if count == 0:
			count = int(data.get("vertex_count", 0))
		total += count / 3
		if not (data.get("lods", []) as Array).is_empty():
			with_lods += 1
	_tris[key] = total
	_lods[key] = with_lods
	return total

func collect() -> void:
	groups.clear()
	lights.clear()
	_fade_self.clear()
	var stack: Array[Node] = [app]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is Light3D and node != app.lighting.sun:
			lights.append(node)
		if not node is GeometryInstance3D:
			continue
		var geo := node as GeometryInstance3D
		if not geo.is_visible_in_tree():
			continue
		if geo.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF:
			_fade_self.append(geo)
		var kind: String = alpha_class(geo) if HeadlessWorld.flag("alpha") else classify(geo)
		if kind.is_empty():
			continue
		if not groups.has(kind):
			groups[kind] = []
		(groups[kind] as Array).append(geo)

func census(most: int) -> void:
	var by_class: Dictionary = {}
	var by_sig: Dictionary = {}
	var without: Dictionary = {}
	for kind: String in groups:
		for geo: GeometryInstance3D in groups[kind]:
			var tris: int = 0
			var instances: int = 1
			var lods: int = 0
			var mesh: Mesh = null
			if geo is MeshInstance3D:
				mesh = (geo as MeshInstance3D).mesh
			elif geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null:
				var mm: MultiMesh = (geo as MultiMeshInstance3D).multimesh
				mesh = mm.mesh
				instances = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if mesh != null:
				tris = triangles(mesh) * instances
				lods = int(_lods.get(mesh.get_instance_id(), 0))
				var why: StringName = FarLevels.without(mesh) if lods == 0 else &""
				if why != &"":
					var tally: Array = without.get("%s %s" % [why, kind], [{}, 0, 0])
					(tally[0] as Dictionary)[mesh.get_instance_id()] = true
					tally[1] += 1
					tally[2] += tris
					without["%s %s" % [why, kind]] = tally
			var casts: int = int(geo.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			for pair: Array in [[by_class, kind], [by_sig, "%s | %s | %s/%s" % [kind, geo.get_class(), signature(geo), strip(str(geo.name))]]]:
				var table: Dictionary = pair[0]
				var row: Array = table.get(pair[1], [0, 0, 0, 0, 0, 0, str(app.get_path_to(geo))])
				row[0] += 1
				row[1] += tris
				row[2] += casts
				row[3] += tris * casts
				row[4] += int(lods > 0)
				row[5] += instances
				table[pair[1]] = row
	for pair: Array in [["class", by_class, 99], ["group", by_sig, most]]:
		var table: Dictionary = pair[1]
		var keys: Array = table.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(table[a][1]) > int(table[b][1]))
		for key: String in keys.slice(0, int(pair[2])):
			var row: Array = table[key]
			print("FC census room=%s %s=%s nodes=%d instances=%d tris=%d casters=%d caster_tris=%d with_lods=%d%s" % [room, pair[0], key, row[0], row[5], row[1], row[2], row[3], row[4],
				(" e.g. " + str(row[6])) if pair[0] == "group" else ""])
	var all: Dictionary = {}
	for key: String in without:
		var tally: Array = without[key]
		var why: String = key.get_slice(" ", 0)
		var sum: Array = all.get(why, [{}, 0, 0])
		(sum[0] as Dictionary).merge(tally[0])
		sum[1] += int(tally[1])
		sum[2] += int(tally[2])
		all[why] = sum
		print("FC levels room=%s without=%s class=%s meshes=%d nodes=%d tris=%d" % [room, why, key.get_slice(" ", 1), (tally[0] as Dictionary).size(), tally[1], tally[2]])
	for why: String in all:
		print("FC levels room=%s without=%s class=ALL meshes=%d nodes=%d tris=%d" % [room, why, (all[why][0] as Dictionary).size(), all[why][1], all[why][2]])
	var shadowed: int = 0
	for light: Light3D in lights:
		if light.is_visible_in_tree() and light.shadow_enabled:
			shadowed += 1
	var lit: int = 0
	for light: Light3D in lights:
		if light.is_visible_in_tree():
			lit += 1
	var sun: DirectionalLight3D = app.lighting.sun
	print("FC census room=%s lights=%d visible=%d with_shadow=%d sun_shadow=%s reach=%.0f mode=%d camera_size=%.1f rooms_in_window=%d" % [room, lights.size(), lit, shadowed,
		str(sun.visible and sun.shadow_enabled), sun.directional_shadow_max_distance, sun.directional_shadow_mode,
		(app.rig.camera as Camera3D).size, (app.window.views as Dictionary).size()])

func hide_class(kind: String, hidden: bool) -> void:
	for geo: GeometryInstance3D in groups.get(kind, []):
		if is_instance_valid(geo):
			RenderingServer.instance_set_visible(geo.get_instance(), not hidden and geo.is_visible_in_tree())

func shadow_class(kind: String, off: bool) -> void:
	for geo: GeometryInstance3D in groups.get(kind, []):
		if is_instance_valid(geo):
			RenderingServer.instance_geometry_set_cast_shadows_setting(geo.get_instance(),
				RenderingServer.SHADOW_CASTING_SETTING_OFF if off else (geo.cast_shadow as RenderingServer.ShadowCastingSetting))

## The floor's materials and the alternative shader for each (--alt-shader).
func find_alt() -> void:
	_alt.clear()
	var paths: PackedStringArray = HeadlessWorld.argument("alt-shader", "").split(",", false)
	var alts: Dictionary = {}
	if not paths.is_empty():
		alts["res://src/runtime/world/shaders/terrain.gdshader"] = load(paths[0])
		alts["res://src/runtime/world/shaders/terrain_land.gdshader"] = load(paths[0])
	if paths.size() > 1:
		alts["res://src/runtime/world/shaders/terrain_cliff.gdshader"] = load(paths[1])
	if not HeadlessWorld.argument("alt-land", "").is_empty():
		alts["res://src/runtime/world/shaders/world_terrain.gdshader"] = load(HeadlessWorld.argument("alt-land"))
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is GeometryInstance3D:
			var material: Material = (node as GeometryInstance3D).material_override
			if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
				var own: Shader = (material as ShaderMaterial).shader
				if alts.has(own.resource_path):
					_alt[material] = [own, alts[own.resource_path]]
	print("FC alt materials=%d" % _alt.size())

## The rows surf_mountain_off, surf_ground_off, surf_both_off (the laptop's frame cost of 2026-10-23): the land's picture
## surfaces (mountain_surface_on, ground_surface_on on every world_terrain material) switched off, or put back as they were.
var _surf_was: Dictionary = {}
func land_surfaces(names: Array, on: bool) -> void:
	var touched: Dictionary = {}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var materials: Array[Material] = [mesh.material_override]
		for i: int in range(mesh.mesh.get_surface_count()):
			materials.append(mesh.get_active_material(i))
		for material: Material in materials:
			var shader_material := material as ShaderMaterial
			if shader_material == null or shader_material.shader == null or not shader_material.shader.resource_path.contains("world_terrain"):
				continue
			touched[shader_material.get_instance_id()] = shader_material.get_shader_parameter(names[0])
			for name: String in names:
				var key: String = "%d/%s" % [shader_material.get_instance_id(), name]
				if not on:
					if not _surf_was.has(key):
						_surf_was[key] = shader_material.get_shader_parameter(name)
					shader_material.set_shader_parameter(name, false)
				elif _surf_was.has(key):
					shader_material.set_shader_parameter(name, _surf_was[key])
	print("FC surf %s on=%s materials=%d was=%s" % [names, on, touched.size(), str(touched.values().slice(0, 6))])

## The land's ring 0 (`inner`) or its rings 1 and out shown or hidden on the RenderingServer (rows ring0_hidden,
## rings_outer_hidden): how much of the land is ring 0's fine mesh, its vertices among it.
func land_rings(inner: bool, visible: bool) -> void:
	for ring: MeshInstance3D in app.world_terrain.rings:
		if is_instance_valid(ring) and (ring.name == &"Ring0") == inner:
			RenderingServer.instance_set_visible(ring.get_instance(), visible and ring.visible)
	if inner and app.world_terrain.ring0_tiles != null:
		for piece: Node in app.world_terrain.ring0_tiles.get_children():
			if piece is MeshInstance3D:
				RenderingServer.instance_set_visible((piece as MeshInstance3D).get_instance(), visible)

## --land-mesh=adaptive: waits until every tile of ring 0's square has its own mesh, and says what they cost.
func tiles_ready() -> void:
	var tiles: Node3D = app.world_terrain.ring0_tiles
	if tiles == null:
		return
	var frames: int = 0
	while frames < 3000 and not tiles.complete():
		await process_frame
		frames += 1
	print("FC tiles complete=%s frames=%d built=%d built_ms=%.1f shown=%d vertices=%d" % [tiles.complete(), frames, tiles.built,
		tiles.built_ms, tiles.shown.size(), tiles.vertex_count()])

## --bake: the game's own land bake (WorldTerrain.land_bake, Graphics > Land detail at --bake-detail, high by default)
## waited for until ring 0 draws from it, and the row baked_ring0 drawing ring 0 from it; without --bake the probe sets
## Land detail off, so its other rows time the land drawn live.
func land_detail_setting() -> void:
	if HeadlessWorld.flag("bake-blind"):
		process_frame.connect(blind_bake)
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.LAND_DETAIL_KEY],
		HeadlessWorld.argument("bake-detail", "high") if HeadlessWorld.flag("bake") else "off")
	# --land-mesh=4|adaptive|2|1: ring 0's cut (Graphics > Land mesh), the game's default where not given.
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.LAND_MESH_KEY], HeadlessWorld.argument("land-mesh", GraphicsSettings.LAND_MESH_DEFAULT))

func blind_bake() -> void:
	if app != null and app.world_terrain != null and app.world_terrain.land_bake != null:
		app.world_terrain.land_bake.measuring = false

func bake_land() -> void:
	var started: int = Time.get_ticks_msec()
	var frames: int = 0
	var seen: bool = false
	var words: String = "-"
	var counts: Array[int] = [0, 0]
	var stamped: bool = false
	while frames < 12000:
		var bake: Node = app.world_terrain.land_bake
		if bake != null:
			seen = true
			words = bake.cost_words()
			if not stamped:
				stamped = stamp_line(bake)
			counts = [int(bake.stats["chunks"]), int(bake.stats["passes"])]
			if bake.drawing and bake.idle():
				break
		elif seen or (app.world_terrain.land_detail != "off" and frames > 30):
			break
		await process_frame
		frames += 1
	var left: Node = app.world_terrain.land_bake
	print("FC bake ms=%d frames=%d tiles=%d passes=%d drawing=%s stopped=%s gpu_ms_last_mean_worst_at_texels %s" % [
		Time.get_ticks_msec() - started, frames, counts[0], counts[1], left != null and left.drawing, seen and left == null,
		words])

func stamp_line(bake: Node) -> bool:
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	var ids: Array[String] = []
	for id: int in bake.pass_viewport_ids():
		ids.append(str(id))
	var names: PackedStringArray = []
	for index: int in range(rd.get_captured_timestamps_count()):
		var name: String = rd.get_captured_timestamp_name(index)
		if name.begins_with("vp_") and ids.has(name.get_slice("_", 2)):
			names.append(name)
	if names.is_empty():
		return false
	print("FC stamps captured_frame=%d frames_drawn=%d pending_drawn_at=%s names=%s" % [
		rd.get_captured_timestamps_frame(), Engine.get_frames_drawn(), bake.outstanding_frames(), ",".join(names)])
	return true

## Graphics > Land mesh at `cut` (WorldTerrain.ring0_cut_frame() applies it next frame), then the tiles and the bake made again.
func land_mesh(cut: String) -> void:
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.LAND_MESH_KEY], cut)
	for frame: int in range(3):
		await process_frame
	await tiles_ready()
	if HeadlessWorld.flag("bake"):
		await bake_land()
	print("FC land_mesh %s" % cut)

## Ring 0 from the bake (true) or held live (false, for the rows beside it: base_pair), until the next call.
func baked_rings(near: bool, far: bool) -> void:
	app.world_terrain.land_bake.held_live = not (near and far)
	app.world_terrain.land_bake.draw_from_levels(near, far)

## Graphics > Fine ground, as the dialog sets it (WorldTerrain hands it to the rings each frame).
func fine_ground(on: bool) -> void:
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.GROUND_FINE_KEY], on)

func use_alt(on: bool) -> void:
	for material: ShaderMaterial in _alt:
		if is_instance_valid(material):
			material.shader = _alt[material][1 if on else 0]

func shot(tag: String) -> void:
	set_canvas(false)
	for frame: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = "%s/%s-%s.png" % [HeadlessWorld.argument("shot"), room, tag]
	DirAccess.make_dir_recursive_absolute(HeadlessWorld.argument("shot"))
	root.get_texture().get_image().save_png(path)
	set_canvas(true)
	print("FC shot %s" % path)

func sample(row: String, seconds: float, quiet: bool = false) -> Array[float]:
	for frame: int in range(6):
		await process_frame
	var cols: Array[Array] = [[], [], [], [], [], [], [], [], [], []]
	var until: int = Time.get_ticks_usec() + int(seconds * 1e6)
	var rs := RenderingServer
	while Time.get_ticks_usec() < until or cols[0].size() < 8:
		var at: int = Time.get_ticks_usec()
		await process_frame
		cols[0].append((Time.get_ticks_usec() - at) / 1000.0)
		cols[1].append(rs.viewport_get_measured_render_time_cpu(vp) + rs.get_frame_setup_time_cpu())
		cols[2].append(rs.viewport_get_measured_render_time_gpu(vp))
		cols[3].append(float(rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		cols[4].append(float(rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)))
		cols[5].append(float(rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)))
		cols[6].append(float(rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		cols[7].append(float(rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)))
		cols[8].append(float(rs.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)))
		cols[9].append(float(rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)))
	var med: Array[float] = []
	for col: Array in cols:
		col.sort()
		med.append(float(col[col.size() / 2]))
	var walls: Array = cols[0]
	med.append(float(walls.size()))
	if quiet:
		return med
	print("FC room=%s row=%s wall=%.2f cpu=%.2f gpu=%.2f prims=%d vis_prims=%d shadow_prims=%d draws=%d vis_draws=%d shadow_draws=%d objects=%d n=%d wall_p90=%.2f load=%s" % [
		room, row, med[0], med[1], med[2], int(med[3]), int(med[4]), int(med[5]), int(med[6]), int(med[7]), int(med[8]), int(med[9]),
		walls.size(), float(walls[mini(walls.size() - 1, int(walls.size() * 0.9))]), HeadlessWorld.load_average()])
	return med

func measure_room() -> void:
	var seconds: float = float(HeadlessWorld.argument("measure", "3"))
	var only: PackedStringArray = HeadlessWorld.argument("only", "").split(",", false)
	var lighting: Node = app.lighting
	var sun: DirectionalLight3D = lighting.sun
	var env: Environment = lighting.environment
	collect()
	var name: String = str(app.catalogue.rooms[room]["name"]) if app.catalogue.rooms.has(room) else "?"
	print("FC place room=%s name=%s current=%s first_person=%s" % [room, name, str(app.body_view.current), str(app.get("first_person"))])
	census(int(HeadlessWorld.argument("census", "30")))
	if HeadlessWorld.flag("alpha"):
		alpha_census()
	if HeadlessWorld.flag("census-only"):
		return
	var rows: Array[Array] = []
	var mode: int = sun.directional_shadow_mode
	rows.append(["sun_shadow_off", func() -> void: sun.shadow_enabled = false, func() -> void: sun.shadow_enabled = true])
	rows.append(["shadow_one_map", func() -> void: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL,
		func() -> void: sun.directional_shadow_mode = mode as DirectionalLight3D.ShadowMode])
	rows.append(["shadow_two_splits", func() -> void: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		func() -> void: sun.directional_shadow_mode = mode as DirectionalLight3D.ShadowMode])
	rows.append(["shadow_filter_hard", func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD),
		func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(
			int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")) as RenderingServer.ShadowQuality)])
	for kind: String in ["props", "trees", "bands", "scatter", "side_kits", "side_pieces", "room_built"]:
		rows.append(["shadow_off_" + kind, shadow_class.bind(kind, true), shadow_class.bind(kind, false)])
	var kinds: Array = groups.keys()
	kinds.sort()
	for kind: String in kinds:
		# The natural barrier sides' row is named borders_off (FEAT.91 package 1): the time and draw calls their pieces cost.
		rows.append(["borders_off" if kind == "borders" else "hide_" + kind, hide_class.bind(kind, true), hide_class.bind(kind, false)])
	var lit: Array[Light3D] = []
	rows.append(["lights_off", func() -> void:
		for light: Light3D in lights:
			if is_instance_valid(light) and light.visible:
				lit.append(light)
				light.visible = false,
		func() -> void:
			for light: Light3D in lit:
				if is_instance_valid(light): light.visible = true
			lit.clear()])
	var fog: bool = env.fog_enabled
	var glow: bool = env.glow_enabled
	var volumetric: bool = env.volumetric_fog_enabled
	var ssao: bool = env.ssao_enabled
	var adjust: bool = env.adjustment_enabled
	rows.append(["post_off(fog=%d,glow=%d,vol=%d,ssao=%d,adj=%d)" % [int(fog), int(glow), int(volumetric), int(ssao), int(adjust)], func() -> void:
		env.fog_enabled = false
		env.glow_enabled = false
		env.volumetric_fog_enabled = false
		env.ssao_enabled = false
		env.adjustment_enabled = false,
		func() -> void:
			env.fog_enabled = fog
			env.glow_enabled = glow
			env.volumetric_fog_enabled = volumetric
			env.ssao_enabled = ssao
			env.adjustment_enabled = adjust])
	rows.append(["shadow_map_2048", func() -> void: RenderingServer.directional_shadow_atlas_set_size(2048, true),
		func() -> void: RenderingServer.directional_shadow_atlas_set_size(
			int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")), true)])
	rows.append(["half_resolution", func() -> void: RenderScale.choose(root, 0.5), func() -> void: RenderScale.choose(root, 1.0)])
	rows.append(["ring0_hidden", land_rings.bind(true, false), land_rings.bind(true, true)])
	# --mesh-rows: Land mesh switched for a row, to 4x4 and to 2x2, from the --land-mesh the run has (adaptive: the tiles),
	# so the cuts compare under one GPU clock; each switch waits for the tiles and, with --bake, the bake again.
	if HeadlessWorld.flag("mesh-rows"):
		var was: String = HeadlessWorld.argument("land-mesh", GraphicsSettings.LAND_MESH_DEFAULT)
		for repeat: int in range(int(HeadlessWorld.argument("mesh-repeat", "1"))):
			for cut: String in ["4", "2"]:
				if cut != was:
					rows.append(["mesh_%s" % cut, land_mesh.bind(cut), land_mesh.bind(was)])
	if HeadlessWorld.flag("bake"):
		await bake_land()
		for repeat: int in range(int(HeadlessWorld.argument("bake-repeat", "1"))):
			rows.append(["live_ring0", baked_rings.bind(false, true), baked_rings.bind(true, true)])
			rows.append(["baked_ring0", func() -> void: pass, func() -> void: pass])
			rows.append(["live_far", baked_rings.bind(true, false), baked_rings.bind(true, true)])
			rows.append(["baked_far", func() -> void: pass, func() -> void: pass])
	rows.append(["rings_outer_hidden", land_rings.bind(false, false), land_rings.bind(false, true)])
	rows.append(["hud_hidden", func() -> void: set_canvas(false), func() -> void: set_canvas(true)])
	rows.append(["all_geometry_hidden", func() -> void:
		for kind: String in kinds: hide_class(kind, true),
		func() -> void:
			for kind: String in kinds: hide_class(kind, false)])
	if HeadlessWorld.flag("alpha"):
		rows = alpha_rows()
	# The lighting follows the camera and the clock every frame (the sun's shadow and its reach among them): held
	# still while a switch is on, or it would put the switch back.
	await sample("base_live", seconds)
	lighting.set_process(false)
	if not HeadlessWorld.argument("alt-shader", "").is_empty() or not HeadlessWorld.argument("alt-land", "").is_empty():
		find_alt()
		# With --alt-repeat the rows alternate with a base of their own (base_pair), so each alt row has a base next to it
		# under the same GPU clock: compare them pair by pair.
		var repeats: int = int(HeadlessWorld.argument("alt-repeat", "1"))
		for repeat: int in range(repeats):
			rows.append(["alt_shader", use_alt.bind(true), use_alt.bind(false)])
			if repeats > 1:
				rows.append(["base_pair", func() -> void: pass, func() -> void: pass])
		# Both versions compiled, the specialized pipelines too, before anything is timed.
		use_alt(true)
		await wait(12.0)
		use_alt(false)
		await wait(6.0)
	for surf: Array in [["surf_mountain_off", ["mountain_surface_on"]], ["surf_ground_off", ["ground_surface_on"]],
			["surf_both_off", ["mountain_surface_on", "ground_surface_on"]]]:
		rows.append([surf[0], land_surfaces.bind(surf[1], false), land_surfaces.bind(surf[1], true)])
	for repeat: int in range(int(HeadlessWorld.argument("fine-repeat", "1"))):
		rows.append(["fine_off", fine_ground.bind(false), fine_ground.bind(true)])
	await tiles_ready()
	await sample("base", seconds)
	if not HeadlessWorld.argument("shot", "").is_empty():
		await shot("base")
		if HeadlessWorld.flag("wireframe"):
			root.debug_draw = Viewport.DEBUG_DRAW_WIREFRAME
			await wait(1.0)
			await shot("wire")
			root.debug_draw = Viewport.DEBUG_DRAW_DISABLED
			await wait(1.0)
		if not _alt.is_empty():
			use_alt(true)
			await wait(1.0)
			await shot("alt")
			use_alt(false)
			await wait(1.0)
		fine_ground(false)
		await wait(1.0)
		await shot("fine_off")
		fine_ground(true)
		await wait(1.0)
		if app.world_terrain.land_bake != null:
			baked_rings(true, true)
			await wait(1.0)
			await shot("baked")
			baked_rings(false, false)
			await wait(1.0)
	for row: Array in rows:
		var label: String = row[0]
		if not only.is_empty() and not (label.get_slice("(", 0) in only):
			continue
		if label == "borders_off" and (groups.get("borders", []) as Array).is_empty():
			continue
		if label.begins_with("hide_") and (groups.get(label.trim_prefix("hide_"), []) as Array).is_empty():
			continue
		# A-B-A: the base before and after each row, so that a drifting GPU clock or another program's use of the
		# GPU is in both.
		var before: Array[float] = await sample("", seconds * 0.6, true)
		await (row[1] as Callable).call()
		var with: Array[float] = await sample(label, seconds)
		await (row[2] as Callable).call()
		var after: Array[float] = await sample("", seconds * 0.6, true)
		var base_gpu: float = (before[2] + after[2]) * 0.5
		var base_wall: float = (before[0] + after[0]) * 0.5
		print("FC delta room=%s row=%s base_gpu=%.2f (%.2f..%.2f) gpu=%.2f saved_gpu=%.2f saved_gpu_pct=%.0f base_wall=%.2f wall=%.2f saved_wall=%.2f base_cpu=%.2f cpu=%.2f" % [
			room, label, base_gpu, before[2], after[2], with[2], base_gpu - with[2], 100.0 * (base_gpu - with[2]) / maxf(base_gpu, 0.01),
			base_wall, with[0], base_wall - with[0], (before[1] + after[1]) * 0.5, with[1]])
	await sample("base_end", seconds)
	lighting.set_process(true)

var _canvas: Array[CanvasItem] = []

func set_canvas(shown: bool) -> void:
	if not shown:
		_canvas.clear()
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			if node is CanvasLayer and (node as CanvasLayer).visible:
				(node as CanvasLayer).visible = false
				_canvas.append(null)
				_layers.append(node)
				continue
			if node is CanvasItem and (node as CanvasItem).visible:
				(node as CanvasItem).visible = false
				_canvas.append(node)
				continue
			stack.append_array(node.get_children())
	else:
		for item: CanvasItem in _canvas:
			if item != null and is_instance_valid(item):
				item.visible = true
		for layer: CanvasLayer in _layers:
			if is_instance_valid(layer):
				layer.visible = true
		_layers.clear()

var _layers: Array[CanvasLayer] = []

## --pieces (runs headless too): every NatureKit piece, as its file has it and as NatureKit.mesh() hands it out:
## triangles, surfaces carrying lighter levels, a shadow mesh, and whether the mesh was built again.
func pieces() -> void:
	var names: Array = NatureKit.PIECES.keys()
	var imported: JSON = load(NatureKit.IMPORTED_PATH) as JSON
	if imported != null and imported.data is Dictionary:
		names.append_array(((imported.data as Dictionary).get("pieces", {}) as Dictionary).keys())
	var totals: Dictionary = {}
	for piece: String in names:
		var path: String = NatureKit.path_of(piece)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		var entry: Dictionary = NatureKit.entry_of(piece)
		var node: Node = (load(path) as PackedScene).instantiate()
		var parts: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
		var file_tris: int = 0
		var file_lods: int = 0
		var file_shadow: int = 0
		var first: Mesh = null
		for part: Node in parts:
			var mesh: Mesh = (part as MeshInstance3D).mesh
			if mesh == null:
				continue
			if first == null:
				first = mesh
			file_tris += triangles(mesh)
			file_lods += int(_lods[mesh.get_instance_id()])
			file_shadow += int(mesh is ArrayMesh and (mesh as ArrayMesh).shadow_mesh != null)
		node.free()
		var given: Mesh = NatureKit.mesh(piece)
		var tris: int = triangles(given)
		var lods: int = int(_lods.get(given.get_instance_id(), 0)) if given != null else 0
		var shadow: int = int(given is ArrayMesh and (given as ArrayMesh).shadow_mesh != null)
		var pack: String = str(entry.get("pack", entry.get("kit", "?")))
		var town: bool = pack == "emaceart"
		var rebuilt: bool = not town and given != first
		var key: String = "%s rebuilt=%s file_lods=%s given_lods=%s" % ["imported" if not NatureKit.PIECES.has(piece) else "own", str(rebuilt), str(file_lods > 0), str(lods > 0)]
		var row: Array = totals.get(key, [0, 0])
		row[0] += 1
		row[1] += tris
		totals[key] = row
		if HeadlessWorld.flag("pieces-all") or tris >= 3000:
			print("FC piece %s pack=%s parts=%d file_tris=%d file_lod_surfaces=%d file_shadow=%d given_tris=%d given_lod_surfaces=%d given_shadow=%d rebuilt=%s lod_tris=%s" % [
				piece, pack, parts.size(), file_tris, file_lods, file_shadow, tris, lods, shadow, str(rebuilt), lod_sizes(given)])
	for key: String in totals:
		print("FC pieces %s: %d pieces, %d triangles" % [key, totals[key][0], totals[key][1]])

## The triangles of each lighter level of a mesh's first surface, with the edge length it is picked at.
func lod_sizes(mesh: Mesh) -> String:
	if mesh == null or mesh.get_surface_count() == 0:
		return "-"
	var data: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var wide: int = 4 if int(data.get("vertex_count", 0)) > 65535 else 2
	var out: PackedStringArray = []
	for lod: Dictionary in data.get("lods", []):
		out.append("%d@%.3f" % [(lod["index_data"] as PackedByteArray).size() / wide / 3, float(lod["edge_length"])])
	return ",".join(out) if not out.is_empty() else "-"

## --alpha (TODO P.16 item 3, overdraw): the classes are what draws in the transparent pass now, each hidden in turn,
## and the census gives each its screen cover (the sum of its nodes' boxes on screen, in screens: 0.30 is a third of
## the screen once; layers add). A node that is opaque now is in no class. Why a node draws see-through, first match:
## `particles`, `label` (Label3D, sprites), `fade_band` (VISIBILITY_RANGE_FADE_SELF and the camera within the fade
## band, end - margin .. end + margin, of it: the engine draws such a node in the alpha pass only while it fades),
## `node_alpha` (its transparency above 0), then its first see-through material: a shader's file name, or `std_alpha`,
## `std_prepass`, `std_blend` (a BaseMaterial3D); `overlay` or `next_pass` when only an extra pass is. The class is
## the reason and classify()'s class, `reason/class`. A node with see-through and solid surfaces is hidden whole.
var _alpha_shaders: Dictionary = {}

func alpha_class(geo: GeometryInstance3D) -> String:
	var reason: String = alpha_reason(geo)
	return "" if reason.is_empty() else reason + "/" + classify(geo)

func alpha_reason(geo: GeometryInstance3D) -> String:
	if geo is GPUParticles3D or geo is CPUParticles3D:
		return "particles"
	if geo is SpriteBase3D or geo is Label3D:
		return "label"
	if in_fade_band(geo):
		return "fade_band"
	if geo.transparency > 0.0:
		return "node_alpha"
	var extra: String = ""
	for material: Material in materials_of(geo):
		var reason: String = material_alpha(material)
		if not reason.is_empty():
			return reason
		if material != null and material.next_pass != null and not material_alpha(material.next_pass).is_empty():
			extra = "next_pass"
	if geo.material_overlay != null:
		return "overlay"
	return extra

func materials_of(geo: GeometryInstance3D) -> Array[Material]:
	var out: Array[Material] = []
	if geo.material_override != null:
		out.append(geo.material_override)
		return out
	var mesh: Mesh = null
	if geo is MeshInstance3D:
		var mi := geo as MeshInstance3D
		if mi.mesh != null:
			for surface: int in range(mi.mesh.get_surface_count()):
				out.append(mi.get_active_material(surface))
		return out
	if geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null:
		mesh = (geo as MultiMeshInstance3D).multimesh.mesh
	if mesh != null:
		for surface: int in range(mesh.get_surface_count()):
			out.append(mesh.surface_get_material(surface))
	return out

func material_alpha(material: Material) -> String:
	if material is BaseMaterial3D:
		var plain := material as BaseMaterial3D
		if plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			return "std_alpha"
		if plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
			return "std_prepass"
		if plain.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or plain.refraction_enabled or plain.proximity_fade_enabled \
				or plain.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA:
			return "std_blend"
		return ""
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		var shader: Shader = (material as ShaderMaterial).shader
		var key: int = shader.get_instance_id()
		if not _alpha_shaders.has(key):
			var code: String = shader_text(shader.code, 0)
			var see: bool = RegEx.create_from_string("\\bALPHA\\s*[-+*/]?=[^=]|blend_(add|sub|mul|premul_alpha)|hint_screen_texture|hint_depth_texture|depth_prepass_alpha").search(code) != null \
				and not code.contains("ALPHA_SCISSOR_THRESHOLD") and not code.contains("ALPHA_HASH_SCALE")
			var label: String = shader.resource_path.get_file().get_basename()
			_alpha_shaders[key] = ((label if not label.is_empty() else "shader") if see else "")
		return _alpha_shaders[key]
	return ""

## A shader's code with its includes read in.
func shader_text(code: String, depth: int) -> String:
	if depth > 4:
		return code
	var out: String = code
	for found: RegExMatch in RegEx.create_from_string("#include\\s+\"([^\"]+)\"").search_all(code):
		var file := FileAccess.open(found.get_string(1), FileAccess.READ)
		if file != null:
			out += "\n" + shader_text(file.get_as_text(), depth + 1)
	return out

func in_fade_band(geo: GeometryInstance3D) -> bool:
	if geo.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF:
		return false
	var camera: Camera3D = root.get_camera_3d()
	if camera == null:
		return false
	var distance: float = camera.global_position.distance_to(geo.global_position)
	if geo.visibility_range_end > 0.0 and geo.visibility_range_end_margin > 0.0 \
			and distance > geo.visibility_range_end - geo.visibility_range_end_margin and distance < geo.visibility_range_end + geo.visibility_range_end_margin:
		return true
	return geo.visibility_range_begin > 0.0 and geo.visibility_range_begin_margin > 0.0 \
		and distance > geo.visibility_range_begin - geo.visibility_range_begin_margin and distance < geo.visibility_range_begin + geo.visibility_range_begin_margin

## The share of the screen a node's box covers (0 off screen), from its corners in front of the camera.
func screen_cover(geo: GeometryInstance3D) -> float:
	var camera: Camera3D = root.get_camera_3d()
	if camera == null:
		return 0.0
	var box: AABB = geo.global_transform * geo.get_aabb()
	var size: Vector2 = Vector2(root.size)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var behind: int = 0
	for corner: int in range(8):
		var point: Vector3 = box.get_endpoint(corner)
		if camera.is_position_behind(point):
			behind += 1
			continue
		var at: Vector2 = camera.unproject_position(point)
		low = low.min(at)
		high = high.max(at)
	if behind == 8:
		return 0.0
	if behind > 0:
		# A box reaching behind the camera: its part in front spreads to the screen's edges; counted as what its
		# corners in front reach, widened to the edge they lean to.
		low = low.min(size * 0.5)
		high = high.max(size * 0.5)
	low = low.clamp(Vector2.ZERO, size)
	high = high.clamp(Vector2.ZERO, size)
	return maxf(0.0, high.x - low.x) * maxf(0.0, high.y - low.y) / (size.x * size.y)

func alpha_census() -> void:
	for kind: String in groups:
		var cover: float = 0.0
		var shown: int = 0
		var instances: int = 0
		for geo: GeometryInstance3D in groups[kind]:
			var part: float = screen_cover(geo)
			cover += part
			shown += int(part > 0.0)
			instances += (geo as MultiMeshInstance3D).multimesh.instance_count if geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null else 1
		print("FC alpha room=%s class=%s nodes=%d on_screen=%d instances=%d cover=%.2f e.g. %s" % [room, kind, (groups[kind] as Array).size(), shown, instances, cover,
			str(app.get_path_to(groups[kind][0]))])
	var faders: int = 0
	var banded: int = 0
	var banded_shown: int = 0
	for geo: GeometryInstance3D in _fade_self:
		faders += 1
		if in_fade_band(geo):
			banded += 1
			banded_shown += int(screen_cover(geo) > 0.0)
	print("FC alpha room=%s fade_self nodes=%d in_band=%d in_band_on_screen=%d" % [room, faders, banded, banded_shown])

var _fade_self: Array[GeometryInstance3D] = []

## The rows of --alpha: each class hidden, all of them, and every FADE_SELF node's fade switched off (a hard cut at
## the same distance), measured as the other rows are.
func alpha_rows() -> Array[Array]:
	var rows: Array[Array] = []
	var kinds: Array = groups.keys()
	kinds.sort()
	for kind: String in kinds:
		rows.append(["hide_" + kind, hide_class.bind(kind, true), hide_class.bind(kind, false)])
	rows.append(["all_alpha_hidden", func() -> void:
		for kind: String in kinds: hide_class(kind, true),
		func() -> void:
			for kind: String in kinds: hide_class(kind, false)])
	rows.append(["fade_self_hard", fade_self.bind(false), fade_self.bind(true)])
	return rows

func fade_self(fading: bool) -> void:
	for geo: GeometryInstance3D in _fade_self:
		if is_instance_valid(geo):
			RenderingServer.instance_geometry_set_visibility_range(geo.get_instance(), geo.visibility_range_begin, geo.visibility_range_end,
				geo.visibility_range_begin_margin, geo.visibility_range_end_margin,
				RenderingServer.VISIBILITY_RANGE_FADE_SELF if fading else RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
