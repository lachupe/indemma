class_name CaptureLooks
extends RefCounted

const SideNodes = preload("res://tools/lib/side_nodes.gd")
const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
const AfloatBob = preload("res://src/runtime/bodies/afloat_bob.gd")
const CoverClutter = preload("res://src/runtime/world/cover_clutter.gd")
const LAYERS: Array[String] = ["land", "distant", "horizon", "spaces", "rooms", "bake", "edges", "surround", "water", "figure", "particles", "boats", "cover"]

var _candidate: Dictionary[int, float] = {}
var _ranks: Dictionary[int, int] = {}
var _swapped: Dictionary[int, WeakRef] = {}
var _lens: Vector2
var _view: Transform3D
var _zoom: float
var _eyes: bool
var _mode: int = 0
var _settled: bool = false

var app: MapExplorer
var hidden: PackedStringArray = []
var pieces: PackedStringArray = []
var _off: Array[Node] = []
var _unshown: Array[Node] = []
var _land_off: bool = false
var _land_shown: bool = true
var shell_space: StringName = &""
var shell_plan: String = ""
var _shell_layers: Dictionary[GeometryInstance3D, int] = {}

func _init(explorer: MapExplorer) -> void:
	app = explorer

func hide(args: PackedStringArray) -> String:
	var piece: bool = not args.is_empty() and args[0] == "pieces"
	var words: PackedStringArray = args.slice(1 if piece else 0)
	if words.is_empty():
		return "#hide needs %s or none" % ("accents" if piece else ", ".join(LAYERS))
	var named: PackedStringArray = [] if words[0] == "none" else ",".join(words).split(",", false)
	if not piece:
		for layer: String in named:
			if not layer in LAYERS:
				return "no layer %s (%s)" % [layer, ", ".join(LAYERS)]
		hidden = named
	else:
		pieces = named
	show_all()
	return ""

func apply() -> void:
	if not shell_space.is_empty():
		var why: String = stand_shell({})
		if not why.is_empty():
			push_warning("#shell: " + why)
	var off: Array[Node] = []
	if "distant" in hidden:
		off.append(app.window.horizon)
	if "horizon" in hidden:
		off.append(app.horizon_view)
	if "surround" in hidden:
		off.append(app.window.surround)
	for child: Node in app.window.get_children():
		if child is LocalSpaceRoot and "spaces" in hidden or child is MapRoomView and "rooms" in hidden \
				or child == app.window.edges and "edges" in hidden:
			off.append(child)
		if child is SideDraw and "bake" in hidden and (child as SideDraw).shown:
			(child as SideDraw).shown = false
			_unshown.append(child)
	if "cover" in hidden:
		for hook: CoverClutter in clutter_layers():
			if hook.shown:
				hook.shown = false
				_unshown.append(hook)
	if not pieces.is_empty():
		for found: Node in app.window.find_children("*", "MultiMeshInstance3D", true, false):
			var batch := found as MultiMeshInstance3D
			var accent: String = BarrierFacts.accent_of(batch)
			if (not accent.is_empty() and (accent in pieces or (accent.begins_with("face_") and "face" in pieces))) \
					or (batch.has_meta("tones") and "terrain-rock" in pieces):
				off.append(batch)
	var reaches: Variant = (app.world_terrain as Node).get("water")
	if reaches is Node3D and "water" in hidden:
		off.append(reaches)
	if "figure" in hidden:
		off.append_array(figure_parts())
	if "particles" in hidden:
		off.append(app.weather_view)
		for kind: String in ["GPUParticles3D", "CPUParticles3D"]:
			off.append_array(app.get_tree().root.find_children("*", kind, true, false))
	if "boats" in hidden:
		for node: Node in app.get_tree().root.find_children("*", "Node3D", true, false):
			if node is AfloatBob:
				off.append(node)
	for node: Node in off:
		if node != null and (node as Node3D).visible:
			(node as Node3D).visible = false
			_off.append(node)
	if "land" in hidden:
		land(true)

func show_all() -> void:
	for piece: GeometryInstance3D in _shell_layers:
		if is_instance_valid(piece):
			piece.layers = _shell_layers[piece]
	_shell_layers.clear()
	for node: Node in _off:
		if is_instance_valid(node):
			(node as Node3D).visible = true
	for node: Node in _unshown:
		if not is_instance_valid(node):
			continue
		if node is SideDraw:
			(node as SideDraw).shown = true
		elif node is CoverClutter:
			(node as CoverClutter).shown = true
	_off.clear()
	_unshown.clear()
	if _land_off:
		land(false)

func clutter_layers() -> Array[CoverClutter]:
	var found: Array[CoverClutter] = []
	for child: Node in app.window.get_children():
		if child is CoverClutter:
			found.append(child as CoverClutter)
	return found

func clutter() -> Dictionary:
	var out: Dictionary = {}
	for hook: CoverClutter in clutter_layers():
		out[hook.layer] = {"shown": hook.shown, "building": hook.building(), "chunks": hook.chunks.size(), "tier": hook.tier(),
			"totals": hook.totals(), "caps": CoverClutter.budgets(hook.dial_of(app.window), hook.tier())}
	return out

func figure_parts() -> Array[Node]:
	var parts: Array[Node] = app.actor.find_children("*", "VisualInstance3D", true, false)
	parts.append_array(app.ghost.find_children("*", "VisualInstance3D", true, false))
	if is_instance_valid(app.actor.saddle.mount):
		parts.append_array(app.actor.saddle.mount.find_children("*", "VisualInstance3D", true, false))
	return parts

func land(off: bool) -> void:
	var terrain: Node = app.world_terrain
	if off:
		_land_shown = terrain.visible
	_land_off = off
	terrain.visible = _land_shown and not off
	for material: ShaderMaterial in terrain.bound:
		material.set_shader_parameter("world_on", 1.0 if not off and terrain.active else 0.0)
	if not off:
		terrain.push()

func dial(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["on", "off", "all", "levels-off"]:
		return "#dial takes on, off, all or levels-off"
	app.dial.levels_wanted = args[0] != "levels-off"
	match args[0]:
		"on", "levels-off": DistanceDial.use(app.catalogue, DistanceDial.numbers())
		"off": DistanceDial.use(app.catalogue, DistanceDial.with("on", false))
		"all": DistanceDial.use(app.catalogue, DistanceDial.with("saving", false))
	app.window.reload_visuals()
	return ""

func fine(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["on", "off"]:
		return "#fine takes on or off"
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.GROUND_FINE_KEY], args[0] == "on")
	return ""

func atlas(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["on", "off"]:
		return "#atlas takes on or off"
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.ATLAS_KEY], args[0] == "on")
	return ""

## #water plain|low|high: Graphics > Water for this run (WorldTerrain hands it to the water on the next frame).
func water(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in GraphicsSettings.WATER_CHOICES:
		return "#water takes %s" % ", ".join(GraphicsSettings.WATER_CHOICES)
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.WATER_KEY], args[0])
	return ""

## #grid off|full|soft: the room grid's mode (FEAT.385), as the icon sets it.
func grid(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in MapWindow.GRID_MODES:
		return "#grid takes %s" % ", ".join(MapWindow.GRID_MODES)
	app.window.set_grid_mode(args[0])
	return ""

func shell(args: PackedStringArray, reply: Dictionary) -> String:
	if not args.is_empty() and args[0] == "off":
		show_all()
		shell_space = &""
		shell_plan = ""
		return ""
	if args.size() < 2:
		return "#shell needs SPACE and the res:// path of a shell plan, or off; ROOM,... after them are measured"
	shell_space = StringName(args[0])
	shell_plan = args[1]
	return stand_shell(reply, args.slice(2))

func stand_shell(reply: Dictionary, measured: PackedStringArray = []) -> String:
	var root: LocalSpaceRoot = app.window.local_spaces.space_roots.get(shell_space)
	if root == null:
		return "no drawn space %s: stand in a room beside it first" % shell_space
	if root.shell == null:
		root.record["model"] = shell_plan
		root.build_shell()
		if root.shell == null:
			return "space %s drew no shell from %s (display %s)" % [shell_space, shell_plan, root.display]
	var hidden_rows: Dictionary = {}
	for node: Node in old_body(root):
		var pieces_of: Array[Node] = node.find_children("*", "GeometryInstance3D", true, false)
		pieces_of.append(node)
		for piece_node: Node in pieces_of:
			var piece := piece_node as GeometryInstance3D
			if piece != null and not _shell_layers.has(piece):
				_shell_layers[piece] = piece.layers
				piece.layers = 0
				var kind: String = "%s %s" % [node.get_class(), str(node.name).left(24)]
				hidden_rows[kind] = int(hidden_rows.get(kind, 0)) + 1
	if reply.is_empty():
		return ""
	var rows: Dictionary = {}
	for name: String in measured:
		var id: String = name if app.catalogue.room_table.has(name) else app.catalogue.room_of_key(name)
		var view: Node3D = app.window.views.get(id) as Node3D
		rows[name] = str(view.global_position) if view != null else "not drawn"
	var foot: Vector3 = root.shell.get_meta(HouseKitCrown.DOOR_FOOT_META, Vector3.ZERO)
	reply["shell"] = {"space_root": str(root.global_transform), "shell": str(root.shell.global_transform),
		"extent_world": str(root.shell.global_transform * root.shell.extent), "door_foot_local": str(foot),
		"door_foot_world": str(root.shell.global_transform * foot), "display": root.display, "wanted": root.wanted,
		"front_level": root.record.get("front_level", 0), "rooms_world": rows, "shell_origin": str(root.shell.global_position), "hidden": hidden_rows}
	return ""

func old_body(root: LocalSpaceRoot) -> Array[Node]:
	var nodes: Array[Node] = []
	for mass: Node3D in root.masses:
		nodes.append(mass)
	for key: String in root.roofs:
		nodes.append(root.roofs[key])
	if root.cap != null:
		nodes.append(root.cap)
	for tile: Vector4i in app.window.sides.built:
		for holder: Node in app.window.sides.built[tile].get_children():
			var held: PackedStringArray = holder.get_meta("rooms", PackedStringArray())
			if Array(held).any(func(room: String) -> bool: return room in root.wanted):
				nodes.append(holder)
	return nodes

func accent(args: PackedStringArray) -> String:
	if args.is_empty() or not PropLooks.ACCENT_LOOKS.has(args[0]):
		return "#accent takes %s" % ", ".join(PackedStringArray(PropLooks.ACCENT_LOOKS.keys()))
	PropLooks.accent_look = args[0]
	app.window.reload_visuals()
	return ""

func restore_scale() -> int:
	var restored := 0
	for id: int in _swapped:
		var batch := _swapped[id].get_ref() as MultiMeshInstance3D
		if batch != null:
			DrawReach.levels(batch, _candidate[id])
			restored += 1
	_swapped.clear()
	return restored

func scale_probe(tree: SceneTree, mode: int) -> Dictionary:
	var zoom: float = float(app.window.get_meta(DialFollow.ZOOM_META, 0.0))
	var levels: bool = app.window.get_meta(DialFollow.LEVELS_META, false)
	var camera := tree.root.get_camera_3d()
	var view := camera.global_transform
	var lens := Vector2(camera.size, camera.fov)
	if mode == 41:
		if not _swapped.is_empty():
			restore_scale()
		_settled = false
		_candidate.clear()
		_ranks.clear()
		_view = view
		_lens = lens
		_zoom = zoom
		_eyes = app.first_person
	var fixed := view.is_equal_approx(_view) and lens.is_equal_approx(_lens) and is_equal_approx(zoom, _zoom) and _eyes == app.first_person
	var mismatch := 0 if fixed and (mode == 41 or mode == _mode + 1 or (mode == 46 and _mode == 41)) else 1
	var scale_mismatch := 0
	var small := 0
	var seen := 0
	var known := 0
	var ranks := 0
	var changed := 0
	var skipped := 0
	var inactive := 0
	var skipped_ranks := 0
	var skipped_mismatch := 0
	var loaded_small := 0
	var rooms: Dictionary[Node, bool] = {}
	for room: MapRoomView in app.window.views.values():
		if is_instance_valid(room):
			rooms[room] = true
	var targets: Array[MultiMeshInstance3D] = []
	for child: Node in tree.root.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := child as MultiMeshInstance3D
		if not batch.has_meta(DialLevels.PLANT_SCALE):
			continue
		var count := batch.multimesh.visible_instance_count
		if count < 0:
			count = batch.multimesh.instance_count
		var own: float = batch.get_meta(DrawReach.META_OWN_BIAS, -1.0)
		var tagged: float = batch.get_meta(DialLevels.PLANT_SCALE)
		var wanted := tagged if levels and not app.first_person else 1.0
		loaded_small += int(own >= 0.0 and own < 1.0)
		var current := rooms.has(batch.get_parent())
		if not current or not batch.is_visible_in_tree() or count == 0:
			skipped += 1
			inactive += int(not current)
			skipped_ranks += count
			skipped_mismatch += int(not is_equal_approx(own, wanted))
			continue
		seen += 1
		ranks += count
		if own < 0.0:
			mismatch += 1
			continue
		var id := batch.get_instance_id()
		if mode == 41:
			_candidate[id] = own
			_ranks[id] = count
		if not _candidate.has(id):
			mismatch += 1
			continue
		known += 1
		var original := _candidate[id]
		scale_mismatch += int(not is_equal_approx(original, wanted))
		var reduced := original < 1.0
		small += int(reduced)
		var expected := 1.0 if app.first_person or _swapped.has(id) else original
		if count != _ranks[id] or not is_equal_approx(own, expected):
			mismatch += 1
		if reduced and mode == 42:
			targets.append(batch)
	mismatch += _candidate.size() - known
	if mode == 42 and mismatch == 0 and not app.first_person:
		for batch: MultiMeshInstance3D in targets:
			_swapped[batch.get_instance_id()] = weakref(batch)
			DrawReach.levels(batch, 1.0)
			changed += 1
	elif mode == 43:
		changed = restore_scale()
	if mode != 46:
		_mode = mode
	return {"mode": mode, "zoom": zoom, "eyes": app.first_person, "levels": levels, "fixed": fixed, "mismatch": mismatch, "scale_mismatch": scale_mismatch,
		"batches": seen, "below_one": small, "active_ranks": ranks, "changed": changed,
		"loaded_batches": seen + skipped, "loaded_ranks": ranks + skipped_ranks, "loaded_below_one": loaded_small, "loaded_scale_mismatch": scale_mismatch + skipped_mismatch,
		"skipped_batches": skipped, "inactive_batches": inactive, "hidden_or_empty": skipped - inactive, "skipped_scale_mismatch": skipped_mismatch}

func motion_frame(tree: SceneTree, step: int, side: String) -> Dictionary:
	var primitives := roundi(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objects := roundi(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var picture := tree.root.get_texture().get_image()
	var path := "user://zoom/%03d_%s.png" % [step, side]
	var saved := picture != null and not picture.is_empty() and picture.save_png(path) == OK
	return {"primitives": primitives, "objects": objects, "saved": saved}

func motion_probe(tree: SceneTree, reply: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or app.first_person or tree.root.get_camera_3d() != app.rig.camera:
		reply["motion_error"] = "Requires a rendered orbit view"
		return
	if DirAccess.make_dir_recursive_absolute("user://zoom") != OK:
		reply["motion_error"] = "Cannot create user://zoom"
		return
	var invalid := 0
	var written := 0
	var steps := 50
	for step: int in range(steps * 2 + 1):
		var fraction := float(steps - absi(steps - step)) / float(steps)
		var size := 40.0 * pow(90.0 / 40.0, fraction)
		app.rig.camera.size = size
		app.rig.settle_keep()
		for tick: int in range(2):
			await RenderingServer.frame_post_draw
		var first := scale_probe(tree, 41)
		await RenderingServer.frame_post_draw
		var candidate := motion_frame(tree, step, "candidate")
		var swap := scale_probe(tree, 42)
		for tick: int in range(3):
			await RenderingServer.frame_post_draw
		var legacy := motion_frame(tree, step, "legacy")
		var restored := scale_probe(tree, 43)
		var final_check := scale_probe(tree, 44)
		var mismatch := 0
		var scale_mismatch := 0
		var fixed := is_equal_approx(app.rig.camera.size, size)
		for sample: Dictionary in [first, swap, restored, final_check]:
			mismatch += int(sample["mismatch"])
			scale_mismatch += int(sample["scale_mismatch"])
			fixed = fixed and bool(sample["fixed"])
		var changed: int = swap["changed"]
		var saved := bool(candidate["saved"]) and bool(legacy["saved"])
		var valid := fixed and mismatch == 0 and scale_mismatch == 0 and saved and changed == int(first["below_one"]) and changed == int(restored["changed"])
		print("ZoomPair: " + JSON.stringify({"step": step, "size": size, "zoom": first["zoom"], "fixed": fixed, "mismatch": mismatch,
			"scale_mismatch": scale_mismatch, "batches": first["batches"], "active_ranks": first["active_ranks"], "changed": changed,
			"candidate": candidate, "legacy": legacy, "valid": valid}))
		invalid += int(not valid)
		if not saved:
			reply["motion_error"] = "Could not save frame pair %d" % step
			break
		written += 1
	reply["motion"] = {"pairs": written, "invalid": invalid, "folder": ProjectSettings.globalize_path("user://zoom")}

func patch_sample(tree: SceneTree, phase: String, kind: String, scales: Array[float]) -> bool:
	for tick: int in range(3):
		await RenderingServer.frame_post_draw
	var primitives := roundi(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var picture := tree.root.get_texture().get_image()
	if tree.root.get_camera_3d() == null or tree.root.get_camera_3d() != app.rig.camera:
		restore_scale()
		return false
	var reading := scale_probe(tree, 46)
	var changed := _swapped.size()
	var restored := restore_scale()
	var valid := changed == scales.size() and restored == changed and primitives > 0 and app.window.current == "1882"
	valid = valid and bool(reading["levels"]) and bool(reading["fixed"]) and int(reading["mismatch"]) == 0 and int(reading["scale_mismatch"]) == 0
	var dark := -1
	if picture != null and picture.get_size() == Vector2i(1920, 1080):
		dark = 0
		for y: int in range(449, 484):
			for x: int in range(1186, 1236):
				var pixel := picture.get_pixel(x, y)
				dark += int(pixel.r8 + pixel.g8 + pixel.b8 < 270)
	valid = valid and dark >= 0
	reading.merge({"phase": phase, "kind": kind, "tree": not kind.is_empty() and NatureKit.is_tree(kind), "scales": scales, "size": _lens.x,
		"changed": changed, "restored": restored, "dark": dark, "primitives": primitives, "valid": valid}, true)
	print("ZoomPatch: " + JSON.stringify(reading))
	return valid

func patch_probe(tree: SceneTree, reply: Dictionary) -> void:
	if not _settled or _mode != 41 or not _swapped.is_empty() or DisplayServer.get_name() == "headless" or _eyes or tree.root.get_camera_3d() != app.rig.camera:
		reply["patch_error"] = "Requires settled #stats 41 in a rendered orbit view"
		return
	if not is_equal_approx(app.rig.yaw, -deg_to_rad(90.0)) or not is_equal_approx(app.rig.pitch, 0.25):
		reply["patch_error"] = "Requires #cam orbit 90 0.25 57.151"
		return
	if app.window.current != "1882" or absf(_lens.x - 57.151) > 0.001 or _candidate.is_empty():
		reply["patch_error"] = "Requires Shire 1882 at size 57.151 with active reduced batches"
		return
	if not await patch_sample(tree, "baseline", "", []):
		reply["patch_error"] = "Requires a fixed 1920x1080 baseline"
		return
	var targets: Array[MultiMeshInstance3D] = []
	var kinds: Array[String] = []
	for child: Node in tree.root.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := child as MultiMeshInstance3D
		var id := batch.get_instance_id()
		if not _candidate.has(id) or _candidate[id] >= 1.0:
			continue
		var kind := PropSlots.scatter_kind(batch)
		if not String(batch.name).begins_with("Terrain_") or kind.is_empty():
			reply["patch_error"] = "Unknown tagged batch " + String(batch.name)
			return
		targets.append(batch)
		if not kinds.has(kind):
			kinds.append(kind)
	if targets.is_empty():
		reply["patch_error"] = "No reduced batches"
		return
	kinds.sort()
	kinds.append("")
	var valid := true
	var tested := 0
	for kind: String in kinds:
		var scales: Array[float] = []
		for batch: MultiMeshInstance3D in targets:
			if not is_instance_valid(batch) or (not kind.is_empty() and PropSlots.scatter_kind(batch) != kind):
				continue
			var id := batch.get_instance_id()
			scales.append(_candidate[id])
			_swapped[id] = weakref(batch)
			DrawReach.levels(batch, 1.0)
		var phase := "legacy" if kind.is_empty() else "model"
		valid = await patch_sample(tree, phase, kind, scales)
		if not valid or scales.is_empty():
			valid = false
			break
		tested += int(not kind.is_empty())
	var final_valid := await patch_sample(tree, "restored", "", [])
	reply["patch"] = {"models": tested, "batches": targets.size(), "valid": valid and final_valid and _swapped.is_empty()}

func stats(tree: SceneTree, frames: int, reply: Dictionary) -> void:
	if frames == 46:
		await patch_probe(tree, reply)
		return
	if frames == 45:
		await motion_probe(tree, reply)
		return
	if frames >= 41 and frames <= 44:
		var reading: Dictionary = scale_probe(tree, frames)
		if frames == 41:
			var stable: int = 0
			var waited: int = 0
			while stable < 3 and waited < 400:
				for tick: int in range(20):
					await RenderingServer.frame_post_draw
				waited += 20
				var sample: Dictionary = scale_probe(tree, frames)
				var unchanged: bool = sample["loaded_batches"] == reading["loaded_batches"] and sample["loaded_ranks"] == reading["loaded_ranks"] \
					and sample["batches"] == reading["batches"] and sample["active_ranks"] == reading["active_ranks"]
				stable = stable + 1 if unchanged else 0
				reading = sample
			_settled = stable >= 3
			reading["stable"] = _settled
			reading["waited_frames"] = waited
		reply["probe"] = reading
		frames = 36
		for settle_frame: int in range(8):
			await RenderingServer.frame_post_draw
	var objects := 0.0
	var calls: float = 0.0
	var primitives: float = 0.0
	# The GPU's own time for the window's viewport (frame_ms is the wall clock, which an off-screen display may cap).
	var viewport: RID = tree.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var gpu: float = 0.0
	var started: int = Time.get_ticks_usec()
	for i: int in range(frames):
		await RenderingServer.frame_post_draw
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	reply["frames"] = frames
	reply["draw_calls"] = roundi(calls / frames)
	reply["objects"] = roundi(objects / frames)
	reply["primitives"] = roundi(primitives / frames)
	reply["frame_ms"] = snappedf((Time.get_ticks_usec() - started) / 1000.0 / frames, 0.01)
	reply["gpu_ms"] = snappedf(gpu / frames, 0.01)
	reply["memory_mb"] = resident_mb()
	reply["rooms_built"] = app.window.views.size()
	reply["dressing"] = dressing_counts()
	reply["renderer"] = "%s on %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()]

func dressing_counts() -> String:
	var own: int = 0
	var extra: int = 0
	var drawn: int = 0
	for view: Variant in app.window.views.values():
		if not is_instance_valid(view):
			continue
		for child: Node in (view as Node).get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null or batch.multimesh == null or not batch.has_meta(DialRanks.BASE):
				continue
			var count: int = batch.multimesh.instance_count
			own += int(batch.get_meta(DialRanks.BASE))
			extra += count - int(batch.get_meta(DialRanks.BASE))
			drawn += count if batch.multimesh.visible_instance_count < 0 else mini(batch.multimesh.visible_instance_count, count)
	var filler: Node = app.window.map_filler
	var band: String = "filler: %d own trees, %d extra ranks" % [filler.piece_count(), filler.extra_count()] if filler != null else "no filler"
	var cover: Array[String] = []
	for hook: Node in app.window.get_children():
		if hook.has_method("totals") and hook.get("layer") != null:
			var t: Dictionary = hook.call("totals")
			cover.append("%s %d chunks %d clumps %d models %d grass" % [hook.get("layer"), (hook.get("chunks") as Dictionary).size(),
				int(t.get("all|clump", 0)), int(t.get("all|model", 0)), int(t.get("all|grass", 0))])
	return "%d own pieces, %d extra ranks, %d drawn; %s; cover: %s" % [own, extra, drawn, band, ", ".join(cover)]

## The process's resident memory in MB (ProcessMemory), 0 where that cannot be read.
static func resident_mb() -> int:
	return maxi(TypedRead.int_of(ProcessMemory.read(), "rss_mb", 0), 0)

func dump(args: PackedStringArray) -> Variant:
	if args.size() >= 2 and args[0] == "sides":
		return dump_sides(",".join(args.slice(1)).split(",", false))
	if args.size() >= 2 and args[0] == "ceiling":
		return dump_ceiling(",".join(args.slice(1)).split(",", false))
	if args.size() >= 2 and args[0] == "webs":
		return dump_webs(",".join(args.slice(1)).split(",", false))
	if args.size() == 5 and args[0] == "near":
		return dump_near(Vector2(float(args[1]), float(args[2])), Vector2(float(args[3]), float(args[4])))
	if args.size() >= 2 and args[0] == "nodes":
		return dump_nodes(",".join(args.slice(1)).split(",", false))
	return "#dump takes sides ID,..., ceiling ID,..., webs ID,..., nodes ID,... or near X0 Z0 X1 Z1"

func dump_nodes(ids: PackedStringArray) -> PackedStringArray:
	var lines: PackedStringArray = []
	for id: String in ids:
		var view: MapRoomView = app.window.views.get(id) as MapRoomView
		if view == null:
			lines.append("nodes %s: not drawn" % id)
			continue
		for child: Node in view.find_children("*", "", true, false):
			if not (child is MeshInstance3D and (child as MeshInstance3D).is_visible_in_tree() and (child as MeshInstance3D).mesh != null):
				continue
			var box: AABB = (child as MeshInstance3D).global_transform * (child as MeshInstance3D).mesh.get_aabb()
			if box.size.y < 0.9 or box.size.y > 8.0:
				continue
			lines.append("nodes %s: %s | %s | size %.2f x %.2f x %.2f | foot %.2f at %.1f,%.1f" % [id, str(view.get_path_to(child)).left(90), str(child.name).left(30),
				box.size.x, box.size.y, box.size.z, box.position.y, box.get_center().x, box.get_center().z])
	return lines

## Every drawn node (and MultiMesh piece) whose place lies in the box, grouped by its path's first three parts: a count and
## the span it covers.
func dump_near(lo: Vector2, hi: Vector2) -> PackedStringArray:
	var found: Dictionary = {}
	for node: Node in app.window.find_children("*", "", true, false):
		if not (node is VisualInstance3D and (node as VisualInstance3D).is_visible_in_tree()):
			continue
		var places: Array[Vector3] = []
		if node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			var multi: MultiMesh = (node as MultiMeshInstance3D).multimesh
			for k: int in range(multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count):
				places.append((node as Node3D).global_transform * multi.get_instance_transform(k).origin)
		else:
			places.append((node as Node3D).global_position)
		var path: PackedStringArray = str(app.window.get_path_to(node)).split("/")
		var key: String = "/".join(path.slice(0, mini(3, path.size()))) + " " + str(node.name).left(28) \
			+ (" (faded)" if bool(node.get_parent().get_meta("faded", false)) else "")   # (a kit wall SideKitDraw.fade() made see-through)
		for at: Vector3 in places:
			if at.x >= lo.x and at.x <= hi.x and at.z >= lo.y and at.z <= hi.y:
				var row: Array = found.get(key, [0, INF, -INF, INF, -INF])
				found[key] = [int(row[0]) + 1, minf(float(row[1]), at.x), maxf(float(row[2]), at.x), minf(float(row[3]), at.y), maxf(float(row[4]), at.y)]
	var lines: PackedStringArray = []
	for key: String in found:
		lines.append("near %s: %d, x %.1f..%.1f, y %.2f..%.2f" % [key, found[key][0], found[key][1], found[key][2], found[key][3], found[key][4]])
	return lines

const WEB_REACH: float = 8.0
const WEB_ROOF: float = 30.0
const WEB_RAYS: int = 16

## Each web (cobweb, cocoon) a room draws: its place, top and bottom, its holder's tags, and from the web's middle and from
## both ends the distance to the nearest drawn surface (the room's shell and kit walls, not its props) sideways and straight up.
func dump_webs(ids: PackedStringArray) -> PackedStringArray:
	var lines: PackedStringArray = []
	var meshes: Array[MeshInstance3D] = []
	for node: Node in app.window.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh != null and mesh.is_visible_in_tree() and not drawn_by_prop(mesh):
			meshes.append(mesh)
	var trees: Dictionary = {}
	lines.append("webs: %d drawn surfaces to measure against" % meshes.size())
	for id: String in ids:
		var view: MapRoomView = app.window.views.get(id) as MapRoomView
		if view == null:
			lines.append("webs %s: not drawn" % id)
			continue
		var count: int = 0
		for holder: Node in view.find_children("*", "Node3D", true, false):
			if not (holder.has_meta("kind") and str(holder.get_meta("kind")) in ["cobweb", "cocoon"]):
				continue
			count += 1
			lines.append(web_line(id, holder as Node3D, meshes, trees))
			if count == 1:
				lines.append("  drawn near the first web: " + "; ".join(drawn_around((holder as Node3D).global_position + Vector3.UP * 2.5)))
		lines.append("webs %s: %d drawn" % [id, count])
		var measured: CaveWebSeats = CaveWebSeats.of(view)
		if measured != null:
			lines.append("  measured from inside: %d seats, %d us on the main thread, %d us on a worker" % [measured.seats.size(),
				measured.main_usec, measured.work_usec])
	return lines

func drawn_around(from: Vector3) -> PackedStringArray:
	var found: PackedStringArray = []
	for node: Node in app.window.find_children("*", "GeometryInstance3D", true, false):
		var item: GeometryInstance3D = node as GeometryInstance3D
		if not item.is_visible_in_tree() or drawn_by_prop(item):
			continue
		var world: AABB = item.global_transform * item.get_aabb()
		if world.grow(3.0).has_point(from):
			found.append("%s %s/%s faces %d box %.1f,%.1f,%.1f size %.1f,%.1f,%.1f" % [item.get_class(), str(app.window.get_path_to(item)).get_slice("/", 0), item.name,
					(item as MeshInstance3D).mesh.get_faces().size() / 3 if item is MeshInstance3D and (item as MeshInstance3D).mesh != null else -1,
				world.position.x, world.position.y, world.position.z, world.size.x, world.size.y, world.size.z])
	return found

func drawn_by_prop(node: Node) -> bool:
	var up: Node = node
	while up != null and up != app.window:
		if up.has_meta("item") or up.name == &"Figure" or up.name == &"figure":
			return true
		up = up.get_parent()
	return false

func web_line(id: String, holder: Node3D, meshes: Array[MeshInstance3D], trees: Dictionary) -> String:
	var low: float = INF
	var high: float = -INF
	var wide := AABB()
	var first: bool = true
	var back: Transform3D = holder.global_transform.affine_inverse()
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = child as MeshInstance3D
		if piece.mesh == null:
			continue
		var box: AABB = (back * piece.global_transform) * piece.mesh.get_aabb()
		wide = box if first else wide.merge(box)
		first = false
		var world: AABB = piece.global_transform * piece.mesh.get_aabb()
		low = minf(low, world.position.y)
		high = maxf(high, world.end.y)
	var middle: Vector3 = wide.get_center()
	var spots: Array[Vector3] = [middle, middle - Vector3(wide.size.x / 2.0, 0.0, 0.0), middle + Vector3(wide.size.x / 2.0, 0.0, 0.0)]
	var seen: PackedStringArray = []
	for spot: Vector3 in spots:
		var from: Vector3 = holder.global_transform * spot
		var side: Array = nearest_drawn(from, meshes, trees, false)
		var up: Array = nearest_drawn(from, meshes, trees, true)
		seen.append("side %s up %s" % [reading(side), reading(up)])
	var floor_at: Vector3 = holder.global_position + Vector3.UP * 0.5
	var ground: Array = nearest_drawn(floor_at + Vector3.UP * 6.0, meshes, trees, false, true)
	var wall: Array = nearest_drawn(floor_at, meshes, trees, false)
	var roof: Array = nearest_drawn(floor_at, meshes, trees, true)
	seen.append("floor under it: ground %s wall %s roof %s" % [reading(ground), reading(wall), reading(roof)])
	var tags: PackedStringArray = []
	for key: String in ["side", "corner", "held", "tree", "item"]:
		if holder.has_meta(key):
			tags.append("%s=%s" % [key, holder.get_meta(key)])
	var at: Vector3 = holder.global_position
	return "web %s %s at %.2f,%.2f,%.2f yaw %.0f bottom %.2f top %.2f width %.2f tags [%s] | middle: %s | end A: %s | end B: %s | %s" % [id, holder.get_meta("kind"),
		at.x, at.y, at.z, rad_to_deg(holder.global_rotation.y), low, high, wide.size.x, ", ".join(tags), seen[0], seen[1], seen[2], seen[3]]

func reading(hit: Array) -> String:
	return "none" if hit.is_empty() else "%.2f (%s)" % [hit[0], hit[1]]

func nearest_drawn(from: Vector3, meshes: Array[MeshInstance3D], trees: Dictionary, upward: bool, down: bool = false) -> Array:
	var best: Array = []
	var reach: float = WEB_ROOF if upward else WEB_REACH
	var rays: Array[Vector3] = []
	if upward:
		rays.append(Vector3.UP)
	elif down:
		rays.append(Vector3.DOWN)
	else:
		for k: int in range(WEB_RAYS):
			rays.append(Vector3(cos(TAU * k / WEB_RAYS), 0.0, sin(TAU * k / WEB_RAYS)))
	for mesh: MeshInstance3D in meshes:
		var world: AABB = mesh.global_transform * mesh.mesh.get_aabb()
		if not world.grow(reach).has_point(from):
			continue
		if not trees.has(mesh.mesh):
			var built := TriangleMesh.new()
			var faces: PackedVector3Array = mesh.mesh.get_faces()
			trees[mesh.mesh] = built if not faces.is_empty() and built.create_from_faces(faces) else null
		var tree: TriangleMesh = trees[mesh.mesh]
		if tree == null:
			continue
		var back: Transform3D = mesh.global_transform.affine_inverse()
		for ray: Vector3 in rays:
			var hit: Dictionary = tree.intersect_ray(back * from, (back.basis * ray).normalized())
			if hit.is_empty():
				continue
			var spot: Vector3 = mesh.global_transform * (hit["position"] as Vector3)
			var gap: float = from.distance_to(spot)
			if gap <= reach and (best.is_empty() or gap < float(best[0])):
				best = [gap, str(app.window.get_path_to(mesh)).get_slice("/", 1).left(20) + "/" + str(mesh.name).left(20)]
	return best

## What stands on each side of the rooms: the room's own nodes, its copy of each side, the edge layer's nodes, and the side's
## kind, drawer and owner (SideNodes, SidePieces, EdgeLayer).
func dump_sides(ids: PackedStringArray) -> PackedStringArray:
	var lines: PackedStringArray = []
	for id: String in ids:
		var view: MapRoomView = app.window.views.get(id) as MapRoomView
		if view == null:
			lines.append("sides %s: not drawn" % id)
			continue
		var parts: Dictionary = {}
		for child: Node in view.find_children("*", "", true, false):
			if child is VisualInstance3D and (child as VisualInstance3D).is_visible_in_tree():
				var at: Vector3 = (child as Node3D).global_position
				var top: String = str(view.get_path_to(child)).get_slice("/", 0) + "/" + str(view.get_path_to(child)).get_slice("/", 1).left(24)
				var key: String = "%s x%d z%d" % [top, int(roundf(at.x / 2.0)) * 2, int(roundf(at.z / 4.0)) * 4]
				parts[key] = int(parts.get(key, 0)) + 1
		lines.append("nodes %s: %s" % [id, parts])
		var rect: Rect2 = app.window.catalogue.layout.rect_of(id)
		lines.append("sides %s: rect %s scale %.2f" % [id, rect, app.window.catalogue.layout.scale_of(id)])
		for side: int in range(4):
			var copy: PackedStringArray = []
			for child: VisualInstance3D in SideNodes.copy_nodes(view, side):
				copy.append("%s@%.1f,%.1f" % [child.name, child.global_position.x, child.global_position.z])
			var edge: PackedStringArray = []
			for child: VisualInstance3D in SideNodes.edge_nodes(app.window, view, side):
				edge.append(str(child.name))
			lines.append("  %s kind %s baked %s drawer %s open %s aloft %s owner %s beside %s edge %s copy %s edge layer %s" % [Grid.SIDES[side],
				view.boundary_styles[side], SidePieces.drawn_in(app.window.catalogue, id, side),
				SidePieces.drawer_of(app.window.catalogue, id, side), view.open_sides[side], view.aloft,
				EdgeLayer.owns_side(app.window.edge_context(), view, side),
				app.window.catalogue.layout.beside(id, side), view.edge_key(side), copy, edge])
	return lines

func dump_ceiling(ids: PackedStringArray) -> PackedStringArray:
	var lines: PackedStringArray = []
	for id: String in ids:
		var view: MapRoomView = app.window.views.get(id) as MapRoomView
		if view == null:
			lines.append("ceiling %s: not drawn" % id)
			continue
		var plan: Dictionary = CeilingScript.plan_for(view, app.window.catalogue, app.window.overlay)
		lines.append("ceiling %s: kind %s kit %s scale %.3f edge %.2f cap %s rise %.2f lift %.2f tops %s skirts %s" % [id, plan["kind"], view.wall_kit,
			float(plan["scale"]), float(plan["edge"]), plan["cap"], float(plan["rise"]), float(plan["lift"]), plan["tops"], plan["skirts"]])
		for side: int in range(4):
			lines.append("  %s wall top %.2f baked %.2f walled %s" % [Grid.SIDES[side], RoomSides.side_top(view, side, false), RoomBuild.wall_top(view, side),
				RoomBuild.side(view, side).get("walled", false)])
	return lines
