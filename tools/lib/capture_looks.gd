class_name CaptureLooks
extends RefCounted

# The capture console's diagnostics (FEAT.355; once world_capture.gd's flags, deleted): layers and pieces left out of the
# pictures, the distance dial and the fine ground switched, the accents' look, what a frame costs and what stands in a
# room's sides or a box of the world. Each is a console command; the layers left out stand for every later #shot.
#
#   #hide LAYER,LAYER... | none        land, distant, horizon, spaces, rooms, bake, edges, surround, water (none: all back)
#   #hide pieces ACCENT,... | none     a side's barrier pieces of those accents (rocks, lip, cairns...), face (every face_*
#                                      dressing), terrain-rock (the rooms' own rock dressing): which draws a rock along a rim
#   #dial on|off|all                   the distance dial as data/render/distance_dial.json has it, off (the pictures of
#                                      before), or every rank drawn (no saving); the rooms are drawn again
#   #fine on|off                       Graphics > Fine ground (off as the laptop preset has it)
#   #grid off|full|soft                the room grid's mode (FEAT.385)
#   #accent NAME                       the look every accent takes (PropLooks.ACCENT_LOOKS), to picture each
#   #stats [FRAMES]                    draw calls, primitives and ms a frame over FRAMES (10), resident memory, the dressing
#   #dump sides ID,... | near X0 Z0 X1 Z1   what stands on a room's sides (SideNodes), or every drawn node in a box: lines

const SideNodes = preload("res://tools/lib/side_nodes.gd")
const LAYERS: Array[String] = ["land", "distant", "horizon", "spaces", "rooms", "bake", "edges", "surround", "water"]

var app: MapExplorer
var hidden: PackedStringArray = []
var pieces: PackedStringArray = []
var _off: Array[Node] = []
var _unshown: Array[Node] = []
var _off_parts: Array[DrawnBatch] = []
var _land_off: bool = false
var _land_shown: bool = true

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

## Leaves out what #hide names, before a #shot; show_all() after it puts back what this hid, and nothing else.
func apply() -> void:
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
			(child as SideDraw).shown = false   # (SideDraw sets its own visibility each frame from `shown`)
			_unshown.append(child)
	if not pieces.is_empty():
		for found: Node in app.window.find_children("*", "MultiMeshInstance3D", true, false):
			var batch := found as MultiMeshInstance3D
			var accent: String = BarrierFacts.accent_of(batch)
			if (not accent.is_empty() and (accent in pieces or (accent.begins_with("face_") and "face" in pieces))):
				off.append(batch)
		if "terrain-rock" in pieces:
			for view: MapRoomView in app.window.views.values():
				for batch: DrawnBatch in view.dressing.batches:
					if not batch.tones.is_empty() and batch.visible:
						batch.show(false)
						_off_parts.append(batch)
	var reaches: Variant = (app.world_terrain as Node).get("water")
	if reaches is Node3D and "water" in hidden:
		off.append(reaches)
	for node: Node in off:
		if node != null and (node as Node3D).visible:
			(node as Node3D).visible = false
			_off.append(node)
	if "land" in hidden:
		land(true)

## Puts back what apply() hid.
func show_all() -> void:
	for node: Node in _off:
		if is_instance_valid(node):
			(node as Node3D).visible = true
	for node: Node in _unshown:
		if is_instance_valid(node):
			(node as SideDraw).shown = true
	for batch: DrawnBatch in _off_parts:
		batch.show(true)
	_off.clear()
	_off_parts.clear()
	_unshown.clear()
	if _land_off:
		land(false)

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
	if args.is_empty() or not args[0] in ["on", "off", "all"]:
		return "#dial takes on, off or all"
	match args[0]:
		"on": DistanceDial.use(app.catalogue, DistanceDial.numbers())
		"off": DistanceDial.use(app.catalogue, DistanceDial.with("on", false))
		"all": DistanceDial.use(app.catalogue, DistanceDial.with("saving", false))
	app.window.reload_visuals()
	return ""

func fine(args: PackedStringArray) -> String:
	if args.is_empty() or not args[0] in ["on", "off"]:
		return "#fine takes on or off"
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.GROUND_FINE_KEY], args[0] == "on")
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
		for batch: DrawnBatch in (view as MapRoomView).dressing.batches:
			own += batch.base
			extra += batch.count() - batch.base
			drawn += batch.count() if batch.shown_count < 0 else mini(batch.shown_count, batch.count())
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
	if args.size() == 5 and args[0] == "near":
		return dump_near(Vector2(float(args[1]), float(args[2])), Vector2(float(args[3]), float(args[4])))
	return "#dump takes sides ID,... or near X0 Z0 X1 Z1"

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
	for view: MapRoomView in app.window.views.values():
		if not view.is_visible_in_tree():
			continue
		for batch: DrawnBatch in view.dressing.batches:
			var key: String = "%s/%s" % [app.window.get_path_to(view), batch.label]
			for i: int in range(batch.count() if batch.shown_count < 0 else mini(batch.shown_count, batch.count())):
				var at: Vector3 = view.global_transform * batch.pose(i).origin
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
