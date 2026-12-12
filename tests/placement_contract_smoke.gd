# tier: map own timeout=2400 -- --random=50
extends "res://tests/test_support.gd"

# The placement contract (the refactor of 2026-10-17, part C; review 2026-10-18 root A): everything Placement.place() stood on the
# land is where its footing says, read again here against GroundHeight.at() through the node's real place in the window (its
# parents' global transforms, not the transform the placing code assumed):
#
#   SLOPE, STAND, EDGE   its y within TOLERANCE of at() under it, plus the lift it was placed with (a sink, a slot's height);
#   LEVEL                its base within TOLERANCE of the highest ground under its footprint (less Placement.LEVEL_SINK), and a model
#                        with a foot reaches the lowest ground under it;
#   INTO_FACE            its base at the level it was given (its door's floor), a foot down to the lowest ground where it stands over it;
#                        for both, a portal's model with less air under it than a foot needs sits on the lowest ground;
#   SINK                 at the level given, or a portal's model lower, its base on the lowest ground under it;
#   HANG, WALL           at the level given.
#
# Over the Misty block (the window stopped every STOP cells over the box of 8344/8209/8551, every room view the land holds and every
# portal model of the world drawn there) and RANDOM rooms of the world's storey 0 drawn at random (seeded), each room's own view and the
# portal models within a cell of it. Rooms the land does not hold (instances, built floors) are left out: they stand on their relief.
#
#   ./run.sh --headless --script tests/placement_contract_smoke.gd -- --map=/path/to/adra.xml [--random=300] [--seed=1]

const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.05
## The Misty block, in MMapper cells (x, y), and the stops' pitch in cells.
const BLOCK := Rect2i(436, -64, 30, 22)
const STOP: int = 8
const RANDOM_ROOMS: int = 300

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
	# The Misty block: the room of the world nearest each stop.
	var stops: Array[String] = []
	var world_rooms: Array[String] = []
	for id: String in app.catalogue.rooms:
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
	print("placement_contract: %d stops (%d of the Misty block), %d placed things checked %s, %d off" % [stops.size() + random_count, stops.size(),
		checked.size(), counts, off.size()])
	for line: String in off.slice(0, 40):
		print("  " + line)
	check(checked.size() > 500, "Many placed things were checked: %d" % checked.size())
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
		# A side's border pieces, laid through Placement (SLOPE) and drawn in batches (BarrierBatch, FEAT.91 package 2).
		var index: int = 0
		for piece: Dictionary in BarrierBatch.pieces_under(view):
			judge_piece(piece, "%s %s piece %d" % [id, view.get_path_to(piece["batch"] as Node), index])
			index += 1
	# The people and the things on the floor of the room the body is in (STAND), where the land holds it.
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

## A whole settlement's model (ModelFooting.SETTLED: a walled town, a village) standing free on the land sits in it, draped over it,
## never on a plinth (FIX.308, the user, 2026-10-28: "The city icon sits on this bulky thermopaste like glue strip"): SINK, no foot of
## rock under it, and its pieces draped (Placement.drape()).
func judge_settled(made: LocalSpaceRoot, label: String) -> void:
	var icon: PortalIcon = made.icon
	if not icon.kind in ModelFooting.SETTLED or not ModelFooting.may_drop(made) or not icon.has_meta(Placement.META):
		return
	if int((icon.get_meta(Placement.META) as Dictionary).get("footing", -1)) != Placement.Footing.SINK:
		return
	counts["SETTLED"] = int(counts.get("SETTLED", 0)) + 1
	var feet: int = icon.pieces.filter(func(piece: MeshInstance3D) -> bool: return Placement.is_foot(piece)).size()
	if feet > 0 or not icon.has_meta(Placement.DRAPED):
		off.append("%s %s: a settlement on a plinth (feet %d, draped %s)" % [label, icon.kind, feet, icon.has_meta(Placement.DRAPED)])

## Checks one piece of a border's batch (BarrierBatch.pieces_under()): SLOPE, at the land under it plus its lift, read again through
## the batch's place in the window.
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

## Checks one placed node against its footing's rule, reading the land again through its parent's place in the window.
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
	match footing:
		Placement.Footing.SLOPE, Placement.Footing.STAND, Placement.Footing.EDGE:
			var expected: float = float(ground.call(node.position)) + lift
			if absf(node.position.y - expected) > TOLERANCE:
				off.append("%s %s: y %.3f, at() + lift %.3f" % [label, Placement.NAMES[footing], node.position.y, expected])
		Placement.Footing.LEVEL, Placement.Footing.INTO_FACE:
			var where: Placement.Spot = Placement.spot(ground)
			where.box = meta.get("box", AABB())
			var under: Vector2 = Placement.ground_under(node, where)
			# A model on a miniature's room's floor drawn over the land stands on that floor (ModelFooting.seat(), "floor").
			if meta.has("floor"):
				under = Vector2(maxf(under.x, float(meta["floor"])), maxf(under.y, float(meta["floor"])))
			var base: float = node.position.y + Placement.bottom_of(node, where.box) - lift
			var level: float = float(meta.get("level", NAN))
			var wanted: float = level if footing == Placement.Footing.INTO_FACE and not is_nan(level) else under.y - Placement.LEVEL_SINK
			# A model with too little air under it for a foot sits on the lowest ground where its spot asked so (Placement Spot.close_air,
			# MAPEDIT.90 C): a portal's model, never a front the bake stood at its room's floor (ModelFooting.seat(): the bake laid the land).
			if bool(meta.get("close_air", false)) and wanted > under.x and wanted - under.x <= Placement.FOOT_LEAST:
				wanted = under.x
			if absf(base - wanted) > TOLERANCE:
				off.append("%s %s: base %.3f, wanted %.3f (ground %.2f..%.2f)" % [label, Placement.NAMES[footing], base, wanted, under.x, under.y])
			# A front the bake stood raises no foot (ModelFooting.seat()): the air under its back is the bake's, held by tests/model_float.gd.
			elif node is PortalIcon and not node.has_meta(BuildingFront.META) and base - under.x > Placement.FOOT_LEAST + TOLERANCE:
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
			# A sunk portal model lower than its level sits with its base on the lowest ground under it (Placement Spot.close_air).
			if not at_level and footing == Placement.Footing.SINK and node is PortalIcon and node.position.y < level + lift:
				var sink_spot: Placement.Spot = Placement.spot(ground)
				sink_spot.box = meta.get("box", AABB())
				var sink_under: Vector2 = Placement.ground_under(node, sink_spot)
				at_level = absf(node.position.y + Placement.bottom_of(node, sink_spot.box) - lift - sink_under.x) <= TOLERANCE
			if not at_level:
				off.append("%s %s: y %.3f, level %.3f" % [label, Placement.NAMES[footing], node.position.y, level + lift])
