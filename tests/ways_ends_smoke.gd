# tier: map
extends "res://tests/test_support.gd"

const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
const MapSource = preload("res://tests/map_source.gd")

const END_TOLERANCE: float = 0.3
const AIM_DEGREES: float = 30.0
const HEAD_ON_SIDE: float = 1.2
const BLOCK: Rect2i = Rect2i(430, -75, 40, 35)
const RANDOM_ROOMS: int = 300
const FLOAT_MOST: float = 0.3
const STAIR_TOLERANCE: float = 0.3

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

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

func check_built(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, world_ids: Array[String], builders: Array[String],
		path_builders: Array[String], own_down: Array[String]) -> void:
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
	var steep: Array[String] = []
	for id: String in world_ids:
		if steep.size() >= 12:
			break
		for side: String in Grid.SIDES:
			var found: bool = false
			for target: Variant in catalogue.room_table.leads(id, side):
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
	var rooms: Array[String] = []
	for space: StringName in SpaceRead.space_ids(layout):
		for entrance: Variant in layout.portals_of(space):
			if str((entrance as Dictionary).get("by", "")) == "way" and str(entrance["dir"]) == "down" and rooms.size() < 15 and not str(entrance["room"]) in rooms:
				rooms.append(str(entrance["room"]))
	var buried: Array[String] = []
	var standing: Array[String] = []
	var mouths: int = 0
	var holes: int = 0
	var looked: Array[String] = rooms.duplicate()
	for id: String in own_down:
		if not id in looked:
			looked.append(id)
	for id: String in looked:
		if not catalogue.room_table.has(id):
			continue
		var view := MapRoomView.new()
		view.build_map_room(catalogue, overlay, id)
		root.add_child(view)
		if id in rooms:
			var well: Node = view.find_child("Descent", true, false)
			if well == null:
				buried.append(id + " (no descent)")
			elif view.surfaced and view.buried_way(well as Node3D) and view.find_child("Mouth", true, false) == null \
					and not LandHoles.opening_of(view).has_area() and not ground_piece(catalogue, overlay, id, "down"):
				buried.append(id)
		if LandHoles.opening_of(view).has_area():
			holes += 1
		for mouth: Node in view.find_children("Mouth", "Node3D", true, false):
			if str(mouth.get_meta(&"way_direction", "")) != "down":
				continue
			var dark: MeshInstance3D = (mouth as Node3D).get_node_or_null("Dark") as MeshInstance3D
			var stones: MeshInstance3D = (mouth as Node3D).get_node_or_null("Stones") as MeshInstance3D
			var bad: String = "no stones"
			if stones != null and stones.mesh != null:
				bad = stones_lie_on_land(view, stones)
			if bad.is_empty() and dark != null and dark.mesh != null:
				bad = dark_lies_on_land(view, dark)
			mouths += 1
			if not bad.is_empty():
				standing.append("%s: %s" % [id, bad])
		view.queue_free()
	check(buried.is_empty(), "every way down into a space keeps a visible piece (%d rooms built, buried: %s)" % [rooms.size(), buried])
	print("Ways down's mouths measured: %d (and %d seen through the land's hole), standing or off the land: %s" % [mouths, holes, standing])
	check(mouths + holes > 0 and standing.is_empty(), "every way down's mouth lies on the land (%d mouths, %d holes): %s" % [mouths, holes, standing])

const MOUTH_OFF_LAND: float = 0.6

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

func stones_lie_on_land(view: MapRoomView, stones: MeshInstance3D) -> String:
	var box: AABB = CeilingScript.box_in(stones, view)
	var land: float = DrawnGround.in_room(view, box.get_center())
	if box.size.y >= 2.0 or box.position.y > land + MOUTH_OFF_LAND or box.end.y < land - MOUTH_OFF_LAND:
		return "stones from %.2f to %.2f, land %.2f" % [box.position.y, box.end.y, land]
	return ""

func check_stairs(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var bad: Array[String] = []
	var laid: int = 0
	var ids: Array = catalogue.room_table.ids()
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
			var model: String = ""
			var found: MeshInstance3D = null
			var holder: Node3D = null
			var frame: Node3D = view.stair_frames.get(direction, null) as Node3D
			var well: Node = frame.get_parent() if frame != null else view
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
				bad.append("%s %s: the records draw %s here, the room has %s" % [id, direction, way.get("model", ""), "none" if model.is_empty() else model])
				view.queue_free()
				continue
			if model.is_empty():
				view.queue_free()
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

	var world_ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if layout.frame_of(id) == MapLayout.WORLD and not layout.realised(id) and not MapPresentation.is_indoor(catalogue, overlay, id, layout):
			world_ids.append(id)
	world_ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261017
	var sample: Dictionary = {}
	for id: String in world_ids:
		var cell: Vector3i = layout.cell_of(id)
		if BLOCK.has_point(Vector2i(cell.x, cell.y)):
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
	var own_down: Array[String] = []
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
			if held_here and direction == "down" and anchor.has("way") and not anchor.has("ground_way"):
				own_down.append(id)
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
			var reach: int = ground.reach_of(str(way["lo"]))
			if reach > 0 and reach == ground.reach_of(str(way["hi"])) and str(way.get("chosen_by", "")) != "hand":
				swum += 1
				if str(way["piece"]) != "arrow":
					swum_bad.append("%s %s %s" % [id, direction, way["piece"]])
			var row: Dictionary = {"id": id, "target": target, "dir": direction, "kind": str(way["piece"]), "lay": str(way["piece"]),
				"by": "ground", "in": held_here, "cell": [layout.cell_of(id).x, layout.cell_of(id).y]}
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
			var on_water: bool = edges != on_land
			for end: Array in [[lo, way["a"], edges[0]], [hi, way["b"], edges[1]]]:
				var expected: Vector3 = end[2]
				if way.has("beside"):
					expected = end[1]
				var at_end: Vector3 = end[1]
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
			var here: Vector3 = way["a"] if lo == id else way["b"]
			var there: Vector3 = way["b"] if lo == id else way["a"]
			var along := Vector2(there.x - here.x, there.z - here.z)
			var away: Vector2 = (layout.rect_of(target).get_center() - layout.rect_of(id).get_center()) * Vector2(1.0, -1.0)
			if along.length() > 0.5 and away.length() > 0.05:
				var degrees: float = rad_to_deg(absf(along.angle_to(away)))
				if degrees > AIM_DEGREES:
					aim_bad.append(row.merged({"why": ["points %.0f degrees off its target" % degrees]}))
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
			if str(way["piece"]) == "ladder" and RoomWays.hand_kind(catalogue, overlay, id, direction).is_empty():
				var shown: Array = way["face"]
				var rises: float = 0.0
				if shown.size() == 2:
					rises = absf((way["profile"] as PackedVector3Array)[int(shown[1])].y - (way["profile"] as PackedVector3Array)[int(shown[0])].y)
				if (not bool(way["land"]) and str(way.get("chosen_by", "")) not in ["words", "aloft"]) or rises < GroundWays.FACE_LEAST - 0.01:
					air_bad.append(row.merged({"land": bool(way["land"]), "rises": rises}))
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
	await check_built(catalogue, overlay, layout, world_ids, builders, path_builders, own_down)
	check_stairs(catalogue, overlay, layout)
	var ruled: Dictionary = {"ends_bad": 0, "aim_bad": 0, "once_bad": 0, "top_bad": 0}
	var ruled_file: String = "res://tests/golden/ways_ends_ruled.json"
	if FileAccess.file_exists(ruled_file):
		ruled = JSON.parse_string(FileAccess.get_file_as_string(ruled_file))
	for list_name: String in ["ends_bad", "aim_bad", "once_bad", "top_bad"]:
		check(int(counts[list_name]) <= int(ruled[list_name]), "%s in the sample: %d (ruled %d)" % [list_name, counts[list_name], ruled[list_name]])
	print("Ways ends smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func ground_piece(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	var anchor: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, []).get(direction, {})
	var planned: Dictionary = anchor.get("ground_way", {})
	return not planned.is_empty() and str(planned.get("piece", "arrow")) != "arrow"
