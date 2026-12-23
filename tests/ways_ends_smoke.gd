# tier: map
extends "res://tests/test_support.gd"

# Every way over the ground between two rooms stands on the ground at both ends, points at its target, and is drawn once
# (the user's review 2026-10-17, items 6 and 8: "stairs standing sideways", "ways not pointing at their target", "two ways
# where one should be shared"); since part E of 2026-10-17 every such way is GroundWays' (one system).
#
#   ./run.sh --headless --script tests/ways_ends_smoke.gd -- --map=$(tools/store_paths.py map) [--all]
#
# On the map's shipped layers (the data/world bake, GroundHeight.at()), for the rooms of the sample (the Misty block, the
# Redhorn Pass round 15251, and 300 random rooms of the world frame; --all: every room), each way up or down placed as a way
# over the ground (RoomLayout.placed_ways(), "ground_way"):
#   - ENDS: its two ends are its rooms' edge points (GroundHeight.edge_point()) and, on the land, stand within
#     END_TOLERANCE of GroundHeight.at();
#   - AIM: from this room's end to the other's it points at the target's middle within AIM_DEGREES;
#   - ONCE: the pair's two ends agree on the one way and exactly one of them draws it;
#   - PIECE: every up or down exit has a place and draws a piece (a way over the ground, the room's own way, or its arrow);
#     over the ground the pair has exactly one (ONCE, held at zero);
#   - COMPASS: a room's exit along the ground (north, east, south, west) has no generated stairs, ladder or piece
#     ("SideWay_" nodes): the land is the way (the user, 2026-10-18);
#   - MOUTH: a way down that the land covers (a surfaced room) is built with a mouth in the land (the Slag Pit 101262), also
#     where it is a plain entrance of a space (found.json): plain means no portal model, never no way piece; and its dark
#     opening lies on the land, no face of it standing more upright than 45 degrees (FIX.524: 518's mine shaft, a black square);
#   - SWUM: a way between two rooms of one body of water (one reach, GroundHeight.reach_of()) draws no path or steps: its arrow
#     alone, one swims (FIX.255); a hand's kind excepted;
#   - AIR: no ladder stands without a face behind it (8551 Below a Ledge had one off the cliff);
#   - TOP: a ladder climbs a face of the profile at least GroundWays.FACE_LEAST high (a hand's ladder excepted).
#   - STAIRS: every way over the ground drawn here whose piece is a stair model (a hand's, or the kit's flight on a "steps" piece:
#     GroundWayBuilder.stair_model()) has it laid on the way, read from the way records, not a list of rooms
#     (GroundWayBuilder.laid_stair()): the model itself, its foot on the ground at the lower end (Placement), its top at the
#     upper end's floor (the user, 2026-10-18 at 16292: "HEY Where did the moria stair go! This one MUST be there.").
# Printed for the whole map as well as the sample; the sample's failures are held at the counts RULED.

const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
const MapSource = preload("res://tests/map_source.gd")

const END_TOLERANCE: float = 0.3
const AIM_DEGREES: float = 30.0
const HEAD_ON_SIDE: float = 1.2
const BLOCK: Rect2i = Rect2i(430, -75, 40, 35)
const RANDOM_ROOMS: int = 300
const FLOAT_MOST: float = 0.3
## How far a laid stair's foot and top may stand off the way's ends.
const STAIR_TOLERANCE: float = 0.3

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

## The world position (x, z) of a point of the room's frame.
func world_of(layout: MapLayout, id: String, local: Vector3) -> Vector2:
	var middle: Vector2 = layout.rect_of(id).get_center()
	return Vector2(middle.x * Grid.SIZE + local.x, -middle.y * Grid.SIZE + local.z)

func check_treads() -> void:
	var points := PackedVector3Array([Vector3(0.0, 5.0, 0.0), Vector3(4.0, 5.0, 0.0), Vector3(8.0, 5.0, 0.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	GroundWayBuilder.steps(st, points, WayShape.width())
	var vertices: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
	var top: float = -INF
	for vertex: Vector3 in vertices:
		top = maxf(top, vertex.y)
	check(top >= 5.0 + SurfaceRank.STEP, "a tread on level land stands a rank step over it, never in its plane (%.3f)" % (top - 5.0))

## Rooms built: no piece on a compass exit, and the buried way down of a plain entrance keeps its mouth.
func check_built(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, world_ids: Array[String], builders: Array[String],
		path_builders: Array[String]) -> void:
	# FLOAT: no up/down piece of stones or treads has a step more than FLOAT_MOST above the ground under it (a rope or ladder
	# hangs from a face or a deck and is exempt). The rooms built: every room that draws a way over the land the bake makes a "path"
	# (GroundWays.choose(): PATH_GRADE decides path or steps, so which ways are paths moves with the land; off the land a way has no
	# ground under it to stand on), then the sample's path and steps builders.
	var floating: Array[String] = []
	var worst: float = 0.0
	var seen_pieces: int = 0
	var measured: Array[String] = path_builders.duplicate()
	for id: String in builders:
		if measured.size() >= 60 + path_builders.size():
			break
		if not id in measured:
			measured.append(id)
	if path_builders.is_empty():
		push_warning("ways_ends: the bake draws no up/down way as a path; the float check is skipped")
		measured.clear()
	for id: String in measured:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var middle: Vector2 = layout.rect_of(id).get_center()
		var base := Vector3(middle.x * Grid.SIZE, layout.ground.stand_height(id), -middle.y * Grid.SIZE)
		for node: Node in view.find_children("GroundWay", "", true, false):
			if not str(node.get_meta("piece", "")) in ["path", "steps"]:
				continue
			for mesh_view: Node in node.find_children("Piece", "MeshInstance3D", true, false):
				var mesh: ArrayMesh = (mesh_view as MeshInstance3D).mesh
				if mesh == null or mesh.get_surface_count() == 0:
					continue
				var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				# Each box (a stone, a tread, a rail) is 36 vertices.
				var k: int = 0
				while k + 36 <= vertices.size():
					var low: float = INF
					var at := Vector3.ZERO
					for j: int in range(k, k + 36):
						at += vertices[j] / 36.0
						low = minf(low, vertices[j].y)
					var wide: float = 0.0
					for j: int in range(k, k + 36):
						wide = maxf(wide, Vector2(vertices[j].x - at.x, vertices[j].z - at.z).length())
					# Rails and rungs of a ladder are thin bars: only stones and treads (wide) are measured.
					if wide > 0.3:
						var under: float = layout.ground.at(at.x + base.x, at.z + base.z) - base.y
						worst = maxf(worst, low - under)
						seen_pieces += 1
						if low - under > FLOAT_MOST:
							floating.append("%s %.2f" % [id, low - under])
					k += 36
		view.queue_free()
	print("Stones and treads measured: %d, highest above the ground under: %.2f" % [seen_pieces, worst])
	print("Rooms drawing a path: %d %s" % [path_builders.size(), path_builders.slice(0, 12)])
	if not path_builders.is_empty():
		check(seen_pieces > 0 and floating.is_empty(), "no up/down piece floats more than %.1f over the ground (%d: %s)" % [FLOAT_MOST, floating.size(), floating.slice(0, 6)])
	# COMPASS: rooms with an exit along the ground whose old plan was steps or a ladder.
	var steep: Array[String] = []
	for id: String in world_ids:
		if steep.size() >= 12:
			break
		for side: String in Grid.SIDES:
			var found: bool = false
			for target: Variant in ExitRule.of_room(catalogue.rooms, id, side):
				var plan: Dictionary = GroundWays.plan(layout, id, str(target))
				if not plan.is_empty() and str(plan["piece"]) in ["steps", "ladder"] and str(plan["builder"]) == id:
					found = true
			if found:
				steep.append(id)
				break
	check(not steep.is_empty(), "the sample has rooms whose exits along the ground are steep (%d)" % steep.size())
	var stray: Array[String] = []
	for id: String in steep:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		for node: Node in view.find_children("SideWay_*", "", true, false):
			stray.append("%s:%s" % [id, node.name])
		view.queue_free()
	check(stray.is_empty(), "no compass exit has a generated piece (%s)" % [stray])
	# MOUTH: the plain entrances' ways down, and the Slag Pit.
	# 518 Foothills (FIX.524): a mine shaft on a hill's slope, whose way down the user saw as a black square standing up.
	var rooms: Array[String] = ["101262", "8551", "518"]
	for space: StringName in SpaceRead.space_ids(layout):
		for entrance: Variant in layout.portals_of(space):
			if str((entrance as Dictionary).get("by", "")) == "way" and str(entrance["dir"]) == "down" and rooms.size() < 15 and not str(entrance["room"]) in rooms:
				rooms.append(str(entrance["room"]))
	var buried: Array[String] = []
	var standing: Array[String] = []
	var mouths: int = 0
	var holes: int = 0
	for id: String in rooms:
		if not catalogue.rooms.has(id):
			continue
		# Built before it is in the tree, as the game builds a room.
		var view := MapRoomView.new()
		view.build_map_room(catalogue, overlay, id)
		root.add_child(view)
		var well: Node = view.find_child("Descent", true, false)
		if well == null:
			buried.append(id + " (no descent)")
		elif (view.surfaced and view.buried_way(well as Node3D) or id == "8551") and view.find_child("Mouth", true, false) == null \
				and not LandHoles.opening_of(view).has_area() and not ground_piece(catalogue, overlay, id, "down"):
			buried.append(id)
		elif view.find_child("Mouth", true, false) != null and id == "101262":
			var ring: Node3D = view.find_child("Mouth", true, false)
			var piece: Node = ring.get_node_or_null("Dark") if ring.has_node("Dark") else ring.get_node_or_null("Stones")
			var box: AABB = CeilingScript.box_in(piece as MeshInstance3D, view)
			var land: float = DrawnGround.in_room(view, box.get_center())
			check(box.position.y > land - 0.6 and box.size.y < 2.0, "101262's mouth stands on the land (from %.2f, land %.2f)" % [box.position.y, land])
		if LandHoles.opening_of(view).has_area():
			holes += 1   # seen through the land's hole (ADR 0247): no dark painted on the land
		for mouth: Node in view.find_children("Mouth", "Node3D", true, false):
			if str(mouth.get_meta(&"way_direction", "")) != "down":
				continue
			var dark: MeshInstance3D = (mouth as Node3D).get_node_or_null("Dark") as MeshInstance3D
			if dark != null and dark.mesh != null:
				mouths += 1
				var bad: String = dark_lies_on_land(view, dark)
				if not bad.is_empty():
					standing.append("%s: %s" % [id, bad])
		view.queue_free()
	check(buried.is_empty(), "every way down into a space keeps a visible piece (%d rooms built, buried: %s)" % [rooms.size(), buried])
	print("Ways down's dark openings measured: %d (and %d seen through the land's hole), standing or off the land: %s" % [mouths, holes, standing])
	# FIX.524 (518's mine shaft, the user 2026-11-15: "black squares"): a way down's opening in the land lies on it, never stands up.
	check(mouths + holes > 0 and standing.is_empty(), "every way down's dark opening lies on the land (%d mouths, %d holes): %s" % [mouths, holes, standing])

## How far a way down's dark opening may stand off the land under it (the flat disc of GroundWayBuilder.mouth() a stride across a
## slope).
const MOUTH_OFF_LAND: float = 0.6

## "" when the dark `dark` of a way down's mouth lies on the land of room `view`: none of its faces stands more upright than
## 45 degrees and each corner is within MOUTH_OFF_LAND of the land under it; else what is wrong.
func dark_lies_on_land(view: MapRoomView, dark: MeshInstance3D) -> String:
	var into := Transform3D.IDENTITY
	var walk: Node = dark
	while walk != null and walk != view:
		if walk is Node3D:
			into = (walk as Node3D).transform * into
		walk = walk.get_parent()
	var vertices: PackedVector3Array = dark.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var k: int = 0
	while k + 3 <= vertices.size():
		var a: Vector3 = into * vertices[k]
		var b: Vector3 = into * vertices[k + 1]
		var c: Vector3 = into * vertices[k + 2]
		var normal: Vector3 = (b - a).cross(c - a)
		if normal.length() > 0.000001 and absf(normal.normalized().y) < 0.7071:
			return "a face stands upright at %s" % [a]
		k += 3
	for at: Vector3 in vertices:
		var point: Vector3 = into * at
		var land: float = DrawnGround.in_room(view, point)
		if absf(point.y - land) > MOUTH_OFF_LAND:
			return "a corner %.2f off the land at %s" % [point.y - land, point]
	return ""

## STAIRS: every way over the ground drawn in its room whose piece is a stair model (GroundWayBuilder.stair_model(): a hand's model, or
## the kit's flight on a "steps" piece) is laid on its way, foot on the ground, top at the upper floor. Which ways are over the ground is
## read from the way records (RoomLayout.placed_ways(): `ground_way`, `drawn_here`), never a list of rooms (a list went stale when the
## cave shell's own ways took 6831 and 109529, FIX.795 step 3). The user, 2026-10-18 at 16292: "HEY Where did the moria stair go! This one
## MUST be there." -- a hand's model is never dropped (ADR 0216), so the Threshold's marble stair is checked wherever its way is drawn.
func check_stairs(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var bad: Array[String] = []
	var laid: int = 0
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var exits: Dictionary = catalogue.exits_of(id)
		for direction: String in MapLayout.VERTICAL:
			if not MapPresentation.visible_exit(exits.get(direction, {})):
				continue
			var anchor: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [direction]).get(direction, {})
			if not anchor.has("ground_way") or not bool(anchor.get("drawn_here", false)):
				continue
			var way: Dictionary = anchor["ground_way"]
			var piece: String = str(way.get("piece", ""))
			if piece != "model" and not (piece == "steps" and str(anchor.get("way_kind", "")) == "stairs"):
				continue
			var view := MapRoomView.new()
			view.build_map_room(catalogue, overlay, id)
			root.add_child(view)
			# What the drawer laid, read from the room it built (GroundWayBuilder.laid_stair(): a "GroundWay" with meta "model"); never
			# asked again after the build, when the room has let go of its map (MapRoomView drops _catalogue) and would answer none.
			var model: String = ""
			var found: MeshInstance3D = null
			var holder: Node3D = null
			var frame: Node3D = view.stair_frames.get(direction, null) as Node3D
			var well: Node = frame.get_parent() if frame != null else view   # this direction's way alone (MapRoomView: "Ascent"/"Descent")
			for node: Node in well.find_children("GroundWay", "Node3D", true, false):
				if str(node.get_meta("piece", "")) != "model":
					continue
				model = str(node.get_meta("model", ""))
				for foot_node: Node in node.find_children("GroundStair", "Node3D", false, false):
					for stair: Node in foot_node.find_children("StairModel", "MeshInstance3D", false, false):
						if (stair as MeshInstance3D).mesh == NatureMeshes.mesh(model):
							found = stair
							holder = foot_node
			if piece == "model" and model != str(way.get("model", "")):
				# The records draw a hand-picked model here (the user's "This one MUST be there"): the drawer must lay that one.
				bad.append("%s %s: the records draw %s here, the room has %s" % [id, direction, way.get("model", ""), "none" if model.is_empty() else model])
				view.queue_free()
				continue
			if model.is_empty():
				view.queue_free()   # a kit flight where none fits the way: the plain steps are drawn (GroundWayBuilder.stair_model())
				continue
			if found == null:
				bad.append("%s %s: no %s laid" % [id, direction, model])
				view.queue_free()
				continue
			laid += 1
			var points: PackedVector3Array = WayShape.local_profile(layout, id, way)
			var foot: Vector3 = points[0] if points[0].y <= points[points.size() - 1].y else points[points.size() - 1]
			var head: Vector3 = points[points.size() - 1] if foot == points[0] else points[0]
			var box: AABB = found.transform * found.mesh.get_aabb()
			var top: float = holder.position.y + box.end.y
			var standing: float = holder.position.y + GroundWayBuilder.MODEL_BED
			var placed: bool = holder.has_meta(Placement.META)
			# The ground drawn at the foot, the one query (DrawnGround.in_room() through the holder's place): a cave shell's floor may
			# roll over the way's profile, and the stair stands on what is drawn, not on the profile.
			var ground: float = float(Placement.under_ground(view, holder.get_parent() as Node3D).call(Vector3(foot.x, 0.0, foot.z)))
			if not placed or absf(standing - ground) > STAIR_TOLERANCE or absf(top - head.y) > STAIR_TOLERANCE:
				bad.append("%s %s %s: placed %s, foot %.2f (ground %.2f), top %.2f (floor %.2f)" % [id, direction, model, placed, standing, ground, top, head.y])
			view.queue_free()
	print("  stair models on ways over the ground: %d laid" % laid)
	check(laid > 0 and bad.is_empty(), "every stair model of a way over the ground is laid on it, foot on the ground, top at the floor (%d laid: %s)" % [laid, bad.slice(0, 8)])

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	check_treads()
	var everything: bool = OS.get_cmdline_user_args().has("--all")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	check(ground.has_fine(), "the fine ground is loaded (data/world/height_fine.bin)")

	var redhorn: Vector3i = layout.cell_of("15251") if catalogue.rooms.has("15251") else Vector3i.ZERO
	var world_ids: Array[String] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) == MapLayout.WORLD and not layout.realised(id) and not MapPresentation.is_indoor(catalogue, overlay, id, layout):
			world_ids.append(id)
	world_ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261017
	var sample: Dictionary = {}
	for id: String in world_ids:
		var cell: Vector3i = layout.cell_of(id)
		if BLOCK.has_point(Vector2i(cell.x, cell.y)) or (redhorn != Vector3i.ZERO and absi(cell.x - redhorn.x) <= 12 and absi(cell.y - redhorn.y) <= 12):
			sample[id] = true
	for i: int in range(RANDOM_ROOMS):
		sample[world_ids[rng.randi() % world_ids.size()]] = true

	var cache: Dictionary = {}
	var pieces: int = 0
	var in_sample: int = 0
	var ends_bad: Array = []
	var aim_bad: Array = []
	var once_bad: Array = []
	var top_bad: Array = []
	var by_piece: Dictionary = {}
	var piece_bad: Array = []
	var air_bad: Array = []
	var swum_bad: Array = []
	var swum: int = 0
	var exits_checked: int = 0
	var builders: Array[String] = []
	var path_builders: Array[String] = []
	for id: String in world_ids:
		var held_here: bool = everything or sample.has(id)
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
		var exits_here: Dictionary = catalogue.exits_of(id)
		for direction: String in ["up", "down"]:
			var anchor: Dictionary = placed.get(direction, {})
			if held_here and MapPresentation.visible_exit(exits_here.get(direction, {})):
				exits_checked += 1
				if anchor.is_empty() or not (anchor.has("ground_way") or anchor.has("way")):
					piece_bad.append({"id": id, "dir": direction})
			if anchor.is_empty() or not anchor.has("ground_way"):
				continue
			var way: Dictionary = anchor["ground_way"]
			var target: String = str(anchor["to"])
			pieces += 1
			if bool(anchor.get("drawn_here", false)) and held_here and str(way["piece"]) in ["path", "steps"] and not id in builders:
				builders.append(id)
			if bool(anchor.get("drawn_here", false)) and str(way["piece"]) == "path" and bool(way["land"]) and not id in path_builders:
				path_builders.append(id)
			if bool(anchor.get("drawn_here", false)) or str(way["piece"]) == "arrow":
				by_piece[str(way["piece"])] = int(by_piece.get(str(way["piece"]), 0)) + 1
			if held_here:
				in_sample += 1
			# SWUM: a way between two rooms of one body of water is swum, no path or steps (GroundWays.plan()).
			var reach: int = ground.reach_of(str(way["lo"]))
			if reach > 0 and reach == ground.reach_of(str(way["hi"])) and str(way.get("chosen_by", "")) != "hand":
				swum += 1
				if str(way["piece"]) != "arrow":
					swum_bad.append("%s %s %s" % [id, direction, way["piece"]])
			var row: Dictionary = {"id": id, "target": target, "dir": direction, "kind": str(way["piece"]), "lay": str(way["piece"]),
				"by": "ground", "in": held_here, "cell": [layout.cell_of(id).x, layout.cell_of(id).y]}
			# ENDS.
			var why: Array = []
			var lo: String = str(way["lo"])
			var hi: String = str(way["hi"])
			var aside: Vector3 = GroundWays.aside_of(layout, lo, hi, WayRules.fall_aside(catalogue, overlay, layout, lo, hi))
			var edges: Array[Vector3] = []
			for pair: Array in [[lo, hi], [hi, lo]]:
				var edge: Vector3 = GroundWays.end_of(layout, str(pair[0]), str(pair[1]))
				if aside != Vector3.ZERO and not way.has("model"):
					edge = GroundWays.shifted_end(layout, str(pair[0]), edge, aside)
				edges.append(edge)
			var on_land: Array[Vector3] = edges
			if not way.has("model"):
				edges = GroundWays.over_the_water(layout, lo, hi, edges[0], edges[1])
			# Only a way between two waters stands on their surfaces; one from a water to dry land still starts on the bed.
			var on_water: bool = edges != on_land
			for end: Array in [[lo, way["a"], edges[0]], [hi, way["b"], edges[1]]]:
				var expected: Vector3 = end[2]
				# A flight beside a deck has its own ends (GroundWays.beside_ends()).
				if way.has("beside"):
					expected = end[1]
				var at_end: Vector3 = end[1]
				# A rope from a deck hangs at the deck's edge: its foot is under its top, not at the lower room's own edge point.
				var hung: bool = str(way["piece"]) == "rope" and Vector2((way["a"] as Vector3).x - (way["b"] as Vector3).x,
					(way["a"] as Vector3).z - (way["b"] as Vector3).z).length() < 0.01
				if expected.distance_to(at_end) > 0.01 and not (hung and not ground.is_fixed(str(end[0]))):
					why.append("%s end off its edge point by %.2f" % [end[0], expected.distance_to(at_end)])
				var floor_there: float = ground.at(at_end.x, at_end.z)
				if on_water:
					floor_there = maxf(floor_there, ground.stand_height(str(end[0])))
				if bool(way["land"]) and absf(floor_there - at_end.y) > END_TOLERANCE:
					why.append("%s end %.2f off the ground" % [end[0], at_end.y - floor_there])
			if not why.is_empty():
				ends_bad.append(row.merged({"why": why}))
			# AIM.
			var here: Vector3 = way["a"] if lo == id else way["b"]
			var there: Vector3 = way["b"] if lo == id else way["a"]
			var along := Vector2(there.x - here.x, there.z - here.z)
			var away: Vector2 = (layout.rect_of(target).get_center() - layout.rect_of(id).get_center()) * Vector2(1.0, -1.0)
			if along.length() > 0.5 and away.length() > 0.05:
				var degrees: float = rad_to_deg(absf(along.angle_to(away)))
				if degrees > AIM_DEGREES:
					aim_bad.append(row.merged({"why": ["points %.0f degrees off its target" % degrees]}))
			# ONCE, counted from the lower id's end.
			if id == lo:
				var back_dir: String = "down" if direction == "up" else "up"
				var back: Dictionary = (RoomLayout.placed_ways(catalogue, overlay, target, [], cache) as Dictionary).get(back_dir, {})
				if not back.is_empty() and str(back.get("to", "")) == id:
					var drawn: int = int(bool(anchor.get("drawn_here", false))) + int(bool(back.get("drawn_here", false)))
					var same: bool = back.has("ground_way") and str((back["ground_way"] as Dictionary)["piece"]) == str(way["piece"])
					var drawers: int = 2 if str(way.get("branch", "")) == "side passage" and layout.storey_of(id) != layout.storey_of(target) else 1
					if not same or (drawn != drawers and str(way["piece"]) != "arrow"):
						once_bad.append({"id": id, "target": target, "in": held_here, "up_by": "ground", "down_by": str(back.get("placed_by", "")),
							"kind": str(way["piece"]), "drawn": drawn})
			# AIR: a ladder not climbing a face of the profile (a hand's ladder excepted).
			if str(way["piece"]) == "ladder" and RoomWays.hand_kind(catalogue, overlay, id, direction).is_empty():
				var shown: Array = way["face"]
				var rises: float = 0.0
				if shown.size() == 2:
					rises = absf((way["profile"] as PackedVector3Array)[int(shown[1])].y - (way["profile"] as PackedVector3Array)[int(shown[0])].y)
				# Off the land a ladder only where the rooms' words say one (GroundWays.choose(): the gulch's handholds, 113182).
				if (not bool(way["land"]) and str(way.get("chosen_by", "")) != "words") or rises < GroundWays.FACE_LEAST - 0.01:
					air_bad.append(row.merged({"land": bool(way["land"]), "rises": rises}))
			# TOP.
			if str(way["piece"]) == "ladder" and bool(way["land"]) and RoomWays.hand_kind(catalogue, overlay, id, direction).is_empty():
				var face: Array = way["face"]
				var profile: PackedVector3Array = way["profile"]
				var climb: float = absf(profile[int(face[1])].y - profile[int(face[0])].y) if face.size() == 2 else 0.0
				if climb < GroundWays.FACE_LEAST - 0.01:
					top_bad.append(row.merged({"land_climb": snappedf(climb, 0.01)}))
	print("Ways over the ground by piece (drawn once): ", by_piece)
	print("Pieces over land: %d (%d in the sample), ends off: %d, aim off: %d, pairs drawn twice: %d, climbed pieces with nothing at their top: %d" % [pieces, in_sample, ends_bad.size(), aim_bad.size(), once_bad.size(), top_bad.size()])
	var report: Dictionary = {"pieces": pieces, "ends_bad": ends_bad, "aim_bad": aim_bad, "once_bad": once_bad, "top_bad": top_bad}
	var out: String = OS.get_environment("WAYS_ENDS_REPORT")
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t"))
	var counts: Dictionary = {}
	for list_name: String in ["ends_bad", "aim_bad", "once_bad", "top_bad"]:
		var held: Array = (report[list_name] as Array).filter(func(row: Dictionary) -> bool: return bool(row["in"]))
		counts[list_name] = held.size()
		var by: Dictionary = {}
		for row: Dictionary in held:
			var key: String = "%s/%s" % [row.get("lay", row.get("kind", "")), row.get("by", row.get("up_by", ""))]
			by[key] = int(by.get(key, 0)) + 1
		print("  %s in the sample: %d %s" % [list_name, held.size(), by])
		for row: Dictionary in held.slice(0, 12):
			print("    ", row)
	print("Up and down exits checked in the sample: %d, without a piece: %d, ladders without a face: %d" % [exits_checked, piece_bad.size(), air_bad.size()])
	check(exits_checked > 0 and piece_bad.is_empty(), "every up or down exit of the sample has its piece (%d exits, %d without: %s)" % [exits_checked, piece_bad.size(), piece_bad.slice(0, 5)])
	check(swum_bad.is_empty(), "no way between two rooms of one body of water draws a piece (%d ways, %d drawn: %s)" % [swum, swum_bad.size(), swum_bad.slice(0, 5)])
	check(air_bad.is_empty(), "no ladder stands without a face behind it (%d: %s)" % [air_bad.size(), air_bad.slice(0, 5)])
	check(once_bad.filter(func(row: Dictionary) -> bool: return bool(row["in"])).is_empty(), "every up/down pair over the ground has exactly one piece")
	await check_built(catalogue, overlay, layout, world_ids, builders, path_builders)
	check_stairs(catalogue, overlay, layout)
	var ruled: Dictionary = {"ends_bad": 0, "aim_bad": 0, "once_bad": 0, "top_bad": 0}
	var ruled_file: String = "res://tests/golden/ways_ends_ruled.json"
	if FileAccess.file_exists(ruled_file):
		ruled = JSON.parse_string(FileAccess.get_file_as_string(ruled_file))
	for list_name: String in ["ends_bad", "aim_bad", "once_bad", "top_bad"]:
		check(int(counts[list_name]) <= int(ruled[list_name]), "%s in the sample: %d (ruled %d)" % [list_name, counts[list_name], ruled[list_name]])
	print("Ways ends smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Whether a room's way is a piece over the ground drawn by the room at its other end (GroundWays: 8551 Below a Ledge's climb down
## the cliff to 8563, a ladder up the whole face since point 24 of the review of 2026-10-18), which is its visible piece: the
## room's own way, and with it its mouth, is not built then.
func ground_piece(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	var anchor: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, []).get(direction, {})
	var planned: Dictionary = anchor.get("ground_way", {})
	return not planned.is_empty() and str(planned.get("piece", "arrow")) != "arrow"
