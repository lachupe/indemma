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
	if args.size() >= 2 and args[0] == "sides":
		return dump_sides(",".join(args.slice(1)).split(",", false))
	if args.size() >= 2 and args[0] == "ceiling":
		return dump_ceiling(",".join(args.slice(1)).split(",", false))
	if args.size() == 5 and args[0] == "near":
		return dump_near(Vector2(float(args[1]), float(args[2])), Vector2(float(args[3]), float(args[4])))
	if args.size() >= 2 and args[0] == "nodes":
		return dump_nodes(",".join(args.slice(1)).split(",", false))
	return "#dump takes sides ID,..., ceiling ID,..., nodes ID,... or near X0 Z0 X1 Z1"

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
