class_name CaptureLooks
extends RefCounted

const SideNodes = preload("res://tools/lib/side_nodes.gd")
const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
const AfloatBob = preload("res://src/runtime/bodies/afloat_bob.gd")
const CoverClutter = preload("res://src/runtime/world/cover_clutter.gd")
const LAYERS: Array[String] = ["land", "distant", "horizon", "spaces", "rooms", "bake", "edges", "surround", "water", "figure", "particles", "boats", "cover"]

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

## What a frame costs as it stands, over `frames` drawn frames, into `reply`.
func stats(tree: SceneTree, frames: int, reply: Dictionary) -> void:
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
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	reply["frames"] = frames
	reply["draw_calls"] = roundi(calls / frames)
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
	if args.size() == 3 and args[0] == "at":
		return probe_at(args[1], float(args[2]))
	if args.size() == 3 and args[0] == "pick":
		return probe_pick(float(args[1]), float(args[2]))
	if args.size() == 2 and args[0] == "hide":
		return probe_hide(args[1])
	if args.size() == 3 and args[0] == "cover":
		return probe_cover(args[1], args[2])
	if args.size() == 3 and args[0] == "rays":
		return probe_rays(args[1], args[2])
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

func probe_items() -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for node: Node in app.window.find_children("*", "GeometryInstance3D", true, false):
		out.append(node as GeometryInstance3D)
	return out

func probe_places(item: GeometryInstance3D) -> Array:
	var out: Array = []
	if item is MeshInstance3D and (item as MeshInstance3D).mesh != null:
		out.append([(item as MeshInstance3D).mesh, item.global_transform, 0])
	elif item is MultiMeshInstance3D and (item as MultiMeshInstance3D).multimesh != null:
		var multi: MultiMesh = (item as MultiMeshInstance3D).multimesh
		for k: int in range(multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count):
			out.append([multi.mesh, item.global_transform * multi.get_instance_transform(k), k])
	return out

func probe_paint(item: GeometryInstance3D, mesh: Mesh) -> String:
	var material: Material = item.material_override
	if material == null and item is MeshInstance3D:
		material = (item as MeshInstance3D).get_active_material(0)
	if material == null and mesh.get_surface_count() > 0:
		material = mesh.surface_get_material(0)
	if material is BaseMaterial3D:
		var base: BaseMaterial3D = material as BaseMaterial3D
		return "albedo %s tex %s" % [base.albedo_color.to_html(), base.albedo_texture.resource_path.get_file() if base.albedo_texture != null else "-"]
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		return "shader %s" % (material as ShaderMaterial).shader.resource_path.get_file()
	return "no material"

func probe_at(id: String, reach: float) -> PackedStringArray:
	var view: Node3D = app.window.views.get(id) as Node3D
	if view == null:
		return PackedStringArray(["at %s: not drawn" % id])
	var from: Vector3 = view.global_position
	var lines: PackedStringArray = ["at %s: view at %s rect %s" % [id, from, app.window.catalogue.layout.rect_of(id)]]
	for item: GeometryInstance3D in probe_items():
		for placed: Array in probe_places(item):
			var box: AABB = (placed[1] as Transform3D) * (placed[0] as Mesh).get_aabb()
			var middle: Vector3 = box.get_center()
			if Vector2(middle.x - from.x, middle.z - from.z).length() > reach or box.size.y < 0.6 or lines.size() > 400:
				continue
			lines.append("  %s #%d shown %s origin %s box %s size %s %s" % [str(app.window.get_path_to(item)).right(110), placed[2], item.is_visible_in_tree(),
				(placed[1] as Transform3D).origin.snappedf(0.01), box.position.snappedf(0.01), box.size.snappedf(0.01), probe_paint(item, placed[0])])
	for node: Node in app.window.find_children("*", "Node3D", true, false):
		var there: Vector3 = (node as Node3D).global_position
		var path: String = str(app.window.get_path_to(node))
		if (path.contains("Portal") or path.contains("Mouth") or str(node.name).contains("Portal")) and Vector2(there.x - from.x, there.z - from.z).length() <= reach and lines.size() < 600:
			lines.append("  node %s %s shown %s at %s" % [node.get_class(), path.right(110), (node as Node3D).is_visible_in_tree(), there.snappedf(0.01)])
	return lines

func probe_rays(id: String, side: String) -> PackedStringArray:
	var view: Node3D = app.window.views.get(id) as Node3D
	if view == null:
		return PackedStringArray(["rays %s: not drawn" % id])
	var ahead: Vector3 = {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "e": Vector3(1, 0, 0), "w": Vector3(-1, 0, 0)}[side]
	var across: Vector3 = ahead.cross(Vector3.UP)
	var shown: Array = []
	for item: GeometryInstance3D in probe_items():
		if not item.is_visible_in_tree():
			continue
		for placed: Array in probe_places(item):
			var box: AABB = (placed[1] as Transform3D) * (placed[0] as Mesh).get_aabb()
			if box.get_center().distance_to(view.global_position) < 40.0:
				shown.append([item, placed[0], placed[1], placed[2], box, (placed[0] as Mesh).generate_triangle_mesh()])
	var lines: PackedStringArray = ["rays %s %s: from %s, columns across -6..6 step 0.4, rows height +7..-3 step 0.4 over the view" % [id, side, view.global_position]]
	var names: Array = []
	var far: Dictionary = {}
	var row: int = 0
	while row <= 25:
		var height: float = 7.0 - 0.4 * row
		var text: String = ""
		for column: int in range(31):
			var from: Vector3 = view.global_position + across * (-6.0 + 0.4 * column) + Vector3.UP * height - ahead * 2.0
			var best: float = INF
			var hit: String = ""
			for entry: Array in shown:
				if entry[5] == null or not (entry[4] as AABB).grow(0.05).intersects_ray(from, ahead):
					continue
				var back: Transform3D = (entry[2] as Transform3D).affine_inverse()
				var found: Dictionary = (entry[5] as TriangleMesh).intersect_ray(back * from, (back.basis * ahead).normalized())
				if found.is_empty():
					continue
				var distance: float = ((entry[2] as Transform3D) * (found["position"] as Vector3) - from).dot(ahead)
				if distance > 0.0 and distance < best:
					best = distance
					hit = "%s #%d %s" % [str(app.window.get_path_to(entry[0])).right(110), entry[3], probe_paint(entry[0], entry[1])]
			if hit.is_empty():
				text += "."
				continue
			if not names.has(hit):
				names.append(hit)
				far[hit] = [best, best]
			far[hit] = [minf(far[hit][0], best), maxf(far[hit][1], best)]
			text += "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"[mini(names.find(hit), 61)]
		lines.append("  %+5.1f %s" % [height, text])
		row += 1
	for i: int in range(names.size()):
		lines.append("  %s %.2f..%.2f %s" % ["ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"[mini(i, 61)], far[names[i]][0], far[names[i]][1], names[i]])
	return lines

func probe_pick(x: float, y: float) -> PackedStringArray:
	var camera: Camera3D = app.window.get_viewport().get_camera_3d()
	var port: Vector2 = app.window.get_viewport().get_visible_rect().size
	var at: Vector2 = Vector2(x * port.x, y * port.y)
	var from: Vector3 = camera.project_ray_origin(at)
	var ahead: Vector3 = camera.project_ray_normal(at)
	var hits: Array = []
	var others: PackedStringArray = []
	for node: Node in app.window.get_tree().root.find_children("*", "VisualInstance3D", true, false):
		var seen: VisualInstance3D = node as VisualInstance3D
		if seen is Light3D or not seen.is_visible_in_tree():
			continue
		if not (seen is MeshInstance3D or seen is MultiMeshInstance3D):
			if (seen.global_transform * seen.get_aabb()).intersects_ray(from, ahead) != null:
				others.append("  other %s %s" % [seen.get_class(), str(seen.get_path()).right(150)])
			continue
		for placed: Array in probe_places(seen as GeometryInstance3D):
			var mesh: Mesh = placed[0]
			var box: AABB = (placed[1] as Transform3D) * mesh.get_aabb()
			if box.grow(0.05).intersects_ray(from, ahead) == null:
				continue
			var triangles: TriangleMesh = mesh.generate_triangle_mesh()
			if triangles == null:
				others.append("  no triangles %s" % str(seen.get_path()).right(150))
				continue
			var back: Transform3D = (placed[1] as Transform3D).affine_inverse()
			var found: Dictionary = triangles.intersect_ray(back * from, (back.basis * ahead).normalized())
			if found.is_empty():
				continue
			var there: Vector3 = (placed[1] as Transform3D) * (found["position"] as Vector3)
			hits.append([(there - from).length(), "%s #%d at %s %s" % [str(seen.get_path()).right(150), placed[2], there.snappedf(0.01), probe_paint(seen as GeometryInstance3D, mesh)]])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var lines: PackedStringArray = ["pick %.3f %.3f from %s along %s port %s" % [x, y, from.snappedf(0.01), ahead.snappedf(0.001), port]]
	for hit: Array in hits.slice(0, 8):
		lines.append("  %.2f %s" % [hit[0], hit[1]])
	lines.append_array(others.slice(0, 12))
	return lines

func probe_hide(part: String) -> PackedStringArray:
	var count: int = 0
	for item: GeometryInstance3D in probe_items():
		if str(app.window.get_path_to(item)).ends_with(part):
			item.visible = false
			count += 1
	return PackedStringArray(["hidden %d ending %s" % [count, part]])

func probe_cover(id: String, deck: String) -> PackedStringArray:
	var view: Node3D = app.window.views.get(id) as Node3D
	var camera: Camera3D = app.window.get_viewport().get_camera_3d()
	var legs: MeshInstance3D = (app.window.views.get(deck) as Node3D).find_child("Abutments", true, false) as MeshInstance3D
	var lines: PackedStringArray = ["cover %s by %s legs %s" % [id, deck, legs != null]]
	if view == null or legs == null:
		return lines
	var triangles: TriangleMesh = legs.mesh.generate_triangle_mesh()
	var back: Transform3D = legs.global_transform.affine_inverse()
	for item: GeometryInstance3D in probe_items():
		if str(item.name) != "Opening" or item.global_position.distance_to(view.global_position) > 14.0:
			continue
		var mesh: MeshInstance3D = item as MeshInstance3D
		var box: AABB = item.global_transform * mesh.mesh.get_aabb()
		lines.append("  %s origin %s box %s size %s" % [str(app.window.get_path_to(item)).right(100), item.global_position, box.position, box.size])
		for row: int in range(5):
			var text: String = ""
			for column: int in range(9):
				var point := Vector3(box.position.x + box.size.x * (column + 0.5) / 9.0, box.end.y - box.size.y * (row + 0.5) / 5.0, box.get_center().z)
				var covered: bool = not triangles.intersect_segment(back * camera.global_position, back * point).is_empty()
				text += "R" if covered else "."
			lines.append("  " + text)
	return lines
