# tier: map own timeout=2400 -- --random=10
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.05
const BLOCK := Rect2i(436, -64, 30, 22)
const STOP: int = 8
const RANDOM_ROOMS: int = 300
const HEADS_ALOFT: Array[String] = ["2123", "9655", "12702", "21562", "106509"]
const INSIDE_MARKS: Array[String] = ["built", "indoor", "house_inside"]

var failed: bool = false
var app: MapExplorer
var checked: Dictionary = {}
var counts: Dictionary = {}
var off: Array[String] = []
var seen: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map given")
		end_test(0)
		return
	var random_count: int = RANDOM_ROOMS
	var seed_value: int = 1
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--random="):
			random_count = int(argument.trim_prefix("--random="))
		elif argument.begins_with("--seed="):
			seed_value = int(argument.trim_prefix("--seed="))
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:8344"
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	var layout: MapLayout = app.catalogue.layout
	check(layout.has_land(), "The land is loaded")
	var stops: Array[String] = []
	var world_rooms: Array[String] = []
	for id: String in app.catalogue.room_table.ids():
		if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0:
			world_rooms.append(id)
	world_rooms.sort()
	for y: int in range(BLOCK.position.y, BLOCK.end.y + 1, STOP):
		for x: int in range(BLOCK.position.x, BLOCK.end.x + 1, STOP):
			var best: String = ""
			var nearest: float = INF
			for id: String in world_rooms:
				var cell: Vector3i = layout.cell_of(id)
				var d: float = Vector2(cell.x - x, cell.y - y).length()
				if d < nearest:
					nearest = d
					best = id
			if not best.is_empty() and nearest <= STOP and not best in stops:
				stops.append(best)
	for room: String in stops:
		await visit(room, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in range(random_count):
		await visit(world_rooms[rng.randi_range(0, world_rooms.size() - 1)], true)
	for room: String in HEADS_ALOFT:
		await visit(room, true)
	print("placement_contract: %d stops (%d of the Misty block), %d placed things checked %s, %d off" % [stops.size() + random_count, stops.size(),
		checked.size(), counts, off.size()])
	for line: String in off.slice(0, 40):
		print("  " + line)
	check(not checked.is_empty(), "Placed things checked: %d" % checked.size())
	check(int(counts.get("HEAD", 0)) > 0, "Heads of ways up judged aloft under something: %d" % int(counts.get("HEAD", 0)))
	check(int(counts.get("BARE", 0)) > 0, "Heads of ways judged under a bare sky: %d" % int(counts.get("BARE", 0)))
	check(off.is_empty(), "Every placed thing is within %.2f of at() or its footing's rule: %d off, %s" % [TOLERANCE, off.size(), off.slice(0, 12)])
	end_test(1 if failed else 0)

func visit(room: String, only_room: bool) -> void:
	app.navigator.request_room(room, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole(), 60.0)
	for frame: int in range(4):
		await process_frame
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var middle: Vector3 = RectIndex.room_transform(layout, room, window.active_frame, window.origin).origin
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view == null or not is_instance_valid(view) or not view.surfaced or not view.is_visible_in_tree():
			continue
		if only_room and id != room:
			continue
		for node: Node in view.find_children("*", "Node3D", true, false):
			if node.has_meta(Placement.META):
				judge(node as Node3D, "%s %s" % [id, view.get_path_to(node)])
		var index: int = 0
		for piece: Dictionary in BarrierBatch.pieces_under(view):
			judge_piece(piece, "%s %s piece %d" % [id, view.get_path_to(piece["batch"] as Node), index])
			index += 1
	var here: MapRoomView = window.views.get(room) as MapRoomView
	if here != null and here.surfaced:
		for crowd: Node in [app.occupants, app.objects_view]:
			if crowd == null:
				continue
			for node: Node in (crowd as Node).find_children("*", "Node3D", true, false):
				if node.has_meta(Placement.META):
					judge(node as Node3D, "%s %s" % [room, node.name])
	for key: StringName in window.local_spaces.space_roots:
		var made: LocalSpaceRoot = window.local_spaces.space_roots[key]
		if made == null or not is_instance_valid(made) or made.icon == null or not ModelFooting.applies(made):
			continue
		if only_room and Vector2(made.global_position.x - middle.x, made.global_position.z - middle.z).length() > Grid.SIZE * 1.5:
			continue
		if made.icon.has_meta(Placement.META):
			judge(made.icon, "%s icon" % key)
		judge_settled(made, "%s icon" % key)
		judge_head(made, "%s icon" % key)

func judge_settled(made: LocalSpaceRoot, label: String) -> void:
	var icon: PortalIcon = made.icon
	if not icon.kind in ModelFooting.SETTLED or not ModelFooting.may_settle(made, app.window.origin) or not icon.has_meta(Placement.META):
		return
	if int((icon.get_meta(Placement.META) as Dictionary).get("footing", -1)) != Placement.Footing.SINK:
		return
	counts["SETTLED"] = int(counts.get("SETTLED", 0)) + 1
	var feet: int = icon.pieces.filter(func(piece: MeshInstance3D) -> bool: return Placement.is_foot(piece)).size()
	if feet > 0 or not icon.has_meta(Placement.DRAPED):
		off.append("%s %s: a settlement on a plinth (feet %d, draped %s)" % [label, icon.kind, feet, icon.has_meta(Placement.DRAPED)])

func judge_head(made: LocalSpaceRoot, label: String) -> void:
	var icon: PortalIcon = made.icon
	var way: String = LocalSpaceRoot.vertical_of(made.entry)
	if way.is_empty():
		return
	var aloft: bool = false
	if icon.has_meta(Placement.META):
		var box: AABB = (icon.get_meta(Placement.META) as Dictionary).get("box", AABB())
		aloft = box.size != Vector3.ZERO and icon.position.y + Placement.bottom_of(icon, box) > Placement.FOOT_LEAST
	if under_bare_sky(made.outside_room(), way):
		counts["BARE"] = int(counts.get("BARE", 0)) + 1
		if aloft:
			off.append("%s %s: a head in the air with nothing above it" % [label, icon.kind])
		return
	if icon.has_node("Landing") and not icon.has_node("RockFace") and (icon.kind == "stair" or icon.has_node("Rail")):
		judge_landing(made, way, label)
	if not aloft:
		return
	counts["HEAD"] = int(counts.get("HEAD", 0)) + 1
	if icon.pieces.any(func(piece: MeshInstance3D) -> bool: return Placement.is_foot(piece)):
		off.append("%s %s: a foot of rock under a head aloft" % [label, icon.kind])

func judge_landing(made: LocalSpaceRoot, way: String, label: String) -> void:
	var landing: MeshInstance3D = made.icon.get_node("Landing")
	var place: Dictionary = RoomAnchors.resolve(app.catalogue, app.overlay, made.outside_room(), [way]).get("exit:" + way, {})
	var top: float = landing.position.y + landing.mesh.get_aabb().end.y
	var wanted: float = float(place.get(WayShape.FLOOR_RISE, 0.0)) + float(place.get(WayShape.REACH, PortalIcon.WAY_UP))
	counts["LANDING"] = int(counts.get("LANDING", 0)) + 1
	if absf(top - wanted) > 0.05:
		off.append("%s %s: a landing at %.2f, the way's top at %.2f" % [label, made.icon.kind, top, wanted])

func under_bare_sky(room: String, way: String) -> bool:
	var map: MapCatalogue = app.catalogue
	if BakedRooms.look_sky(map, room) != BakedRooms.OPEN:
		return false
	var far: String = BakedRooms.exit_word(map, room, way, "far_end")
	for mark: String in WayShape.overhead_marks():
		if not mark in INSIDE_MARKS and (marked(room, mark) or (not far.is_empty() and marked(far, mark))):
			return false
	return true

func marked(room: String, mark: String) -> bool:
	var value: Variant = BakedRooms.value(app.catalogue, room, mark)
	return TypedRead.flag_of(value) or (typeof(value) == TYPE_STRING and not TypedRead.text_of(value).is_empty())

func judge_piece(piece: Dictionary, label: String) -> void:
	var batch: Node3D = piece["batch"]
	var at: Vector3 = (piece["place"] as Transform3D).origin
	var key: String = "%d:%s" % [batch.get_instance_id(), at]
	if checked.has(key) or not batch.is_inside_tree():
		return
	checked[key] = true
	counts["SLOPE"] = int(counts.get("SLOPE", 0)) + 1
	var window: MapWindow = app.window
	var to_window: Transform3D = window.global_transform.affine_inverse() * batch.global_transform
	var ground: Callable = LandPoints.ground_through(app.catalogue.layout, window.origin, to_window)
	var expected: float = float(ground.call(at)) + float(piece["lift"])
	if absf(at.y - expected) > TOLERANCE:
		off.append("%s SLOPE: y %.3f, at() + lift %.3f" % [label, at.y, expected])

func judge(node: Node3D, label: String) -> void:
	var key: int = node.get_instance_id()
	if checked.has(key) or not node.is_inside_tree():
		return
	checked[key] = true
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var meta: Dictionary = node.get_meta(Placement.META)
	var footing: int = int(meta["footing"])
	counts[Placement.NAMES[footing]] = int(counts.get(Placement.NAMES[footing], 0)) + 1
	var parent: Node3D = node.get_parent() as Node3D
	if parent == null:
		return
	var to_window: Transform3D = window.global_transform.affine_inverse() * parent.global_transform
	var ground: Callable = LandPoints.ground_through(layout, window.origin, to_window)
	var lift: float = float(meta.get("lift", 0.0))
	if node is PortalIcon and (node as PortalIcon).kind in ModelFooting.MARKERS and float(meta.get("foot", 0.0)) > 0.0:
		off.append("%s: air %.3f under a waymark or a thicket" % [label, float(meta["foot"])])
	match footing:
		Placement.Footing.SLOPE, Placement.Footing.STAND, Placement.Footing.EDGE:
			var expected: float = float(ground.call(node.position)) + lift
			if absf(node.position.y - expected) > TOLERANCE:
				off.append("%s %s: y %.3f, at() + lift %.3f" % [label, Placement.NAMES[footing], node.position.y, expected])
		Placement.Footing.LEVEL, Placement.Footing.INTO_FACE:
			var where: Placement.Spot = Placement.spot(ground)
			where.box = meta.get("box", AABB())
			var under: Vector2 = Placement.ground_under(node, where)
			if meta.has("floor"):
				under = Vector2(maxf(under.x, float(meta["floor"])), maxf(under.y, float(meta["floor"])))
			var base: float = node.position.y + Placement.bottom_of(node, where.box) - lift
			var level: float = float(meta.get("level", NAN))
			var wanted: float = level if footing == Placement.Footing.INTO_FACE and not is_nan(level) else under.y - Placement.LEVEL_SINK
			if bool(meta.get("close_air", false)) and wanted > under.x and wanted - under.x <= Placement.FOOT_LEAST:
				wanted = under.x
			if bool(meta.get("no_foot", false)):
				wanted = minf(wanted, under.x)
			if absf(base - wanted) > TOLERANCE:
				off.append("%s %s: base %.3f, wanted %.3f (ground %.2f..%.2f)" % [label, Placement.NAMES[footing], base, wanted, under.x, under.y])
			elif node is PortalIcon and not node.has_meta(BuildingFront.META) and not node.has_meta(CaveMouth.WATER) \
					and base - under.x > Placement.FOOT_LEAST + TOLERANCE:
				var lowest: float = INF
				for piece: MeshInstance3D in (node as PortalIcon).pieces:
					if Placement.is_foot(piece) and piece.mesh != null:
						lowest = minf(lowest, (node.transform * piece.transform * piece.mesh.get_aabb()).position.y)
				if lowest > under.x + TOLERANCE:
					off.append("%s %s: %.2f over the lowest ground %.2f and no foot down to it (foot %.2f)" % [label, Placement.NAMES[footing], base,
						under.x, lowest])
		Placement.Footing.HANG, Placement.Footing.WALL, Placement.Footing.SINK:
			var level: float = float(meta.get("level", NAN))
			var at_level: bool = is_nan(level) or absf(node.position.y - level - lift) <= TOLERANCE
			if not at_level and footing == Placement.Footing.SINK and node is PortalIcon and node.position.y < level + lift:
				var sink_spot: Placement.Spot = Placement.spot(ground)
				sink_spot.box = meta.get("box", AABB())
				var sink_under: Vector2 = Placement.ground_under(node, sink_spot)
				at_level = absf(node.position.y + Placement.bottom_of(node, sink_spot.box) - lift - sink_under.x) <= TOLERANCE
			if not at_level:
				off.append("%s %s: y %.3f, level %.3f" % [label, Placement.NAMES[footing], node.position.y, level + lift])
