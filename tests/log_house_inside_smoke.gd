# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const LOG: String = "vale_log"
const OPENINGS: Array[String] = ["window", "window_sill", "door"]
const BASE := Vector3(64.0, 0.0, -64.0)
const ACROSS: float = 0.23
const UP: float = 0.05
const BOARD_SHARE: float = 0.12
const RELIEF: float = 0.11
const NEAREST: float = 0.5
const CASING: float = 0.3
const WOOD: String = "GroundFrame"
const LEAF_SIDE: float = 0.2
const UNWALLED: Array[String] = ["9557 north"]
const OTHER_GENERATOR: Dictionary[String, String] = {"9702": "FIX.2228", "9704": "FIX.2228"}

var failed: bool = false
var walls: int = 0
var doors: int = 0
var walless: PackedStringArray = []
var kit := SideKitDraw.new()
var map: MapCatalogue
var pieces: SidePieces

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var seen: int = 0
	for file: String in DirAccess.get_files_at(HouseKitCrown.PLOT_FOLDER):
		if file.get_extension() != "json":
			continue
		var design := TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PLOT_FOLDER + file))
		var ground := TypedRead.arr(design, "miniature_ground")
		if not ground.any(func(row: Dictionary) -> bool: return row["part"] == LOG):
			continue
		seen += 1
		check_upstairs(file, design)
		await process_frame
	check(seen > 0, "log houses are shipped")
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	map = loaded["catalogue"]
	var ways: BakedEdges = BakedEdges.of(map)
	pieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null:
		skip("the checkout has no side_pieces.bin")
		return
	var buildings := BuildingIndex.new()
	buildings.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	var finishes := BuildingIndex.resolved(map, "finishes")
	var rooms: int = 0
	for room: String in finishes:
		var plan := TypedRead.dict(TypedRead.dict(finishes, room), "plan")
		if not TypedRead.arr(plan, "miniature_ground").any(func(row: Dictionary) -> bool: return row["part"] == LOG):
			continue
		if OTHER_GENERATOR.has(room):
			print("left out: room %s is drawn by another generator, %s" % [room, OTHER_GENERATOR[room]])
			continue
		if WholeHouse.is_whole(plan):
			print("left out: room %s is a whole house, whole_house_smoke judges it" % room)
			continue
		rooms += 1
		for side: int in 4:
			check_wall(room, side, TypedRead.dict(finishes, room))
		await process_frame
	check(rooms > 0, "the map has rooms in log houses")
	check(walls >= rooms * 3, "%d walls of %d rooms were drawn" % [walls, rooms])
	var unexpected := Array(walless).filter(func(side: String) -> bool: return not UNWALLED.has(side))
	check(unexpected.is_empty(), "sides that lay no wall at all: %s" % ", ".join(unexpected))
	check(doors > 0, "a door between two log rooms was looked through")
	end_test(1 if failed else 0)

func check_wall(room: String, side: int, finish: Dictionary) -> void:
	var layout := map.layout
	var rect := layout.rect_of(room)
	var normal := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(normal)
	var half: float = (rect.size.x if side % 2 == 0 else rect.size.y) * Grid.SIZE * 0.5
	var along: float = (rect.size.y if side % 2 == 0 else rect.size.x) * Grid.SIZE * 0.5
	var span := RectIndex.side_span(rect, side)
	var middle := RectIndex.stretch_middle(rect, side, span) - normal * half
	middle.y = 0.0
	var sockets := BuildingIndex.resolved(map, "sockets")
	var socket: Vector2 = sockets[room]
	var floor_y: float = socket.x
	var holes: Array = []
	var ways_through: Array[Rect2] = []
	var stood := Node3D.new()
	var drawn: int = 0
	for key: String in pieces.keys_along(BakedEdges.of(map), layout, room, side):
		if not pieces.draws(key):
			continue
		drawn += 1
		var line := SideKitDraw.wall_line(pieces, key, sockets, layout, Vector4i.ZERO)
		var tiles: Array[Vector4i] = []
		for end: float in [-1.0, 0.0, 1.0]:
			var spot := Vector3(line.x, line.y, line.z) + across * line.w * end
			var tile := Vector4i(0, 0, floori(spot.x / SidePieces.TILE), floori(-spot.z / SidePieces.TILE))
			if not tiles.has(tile):
				tiles.append(tile)
		for tile: Vector4i in tiles:
			var holder := Node3D.new()
			holder.position = Vector3(tile.z * SidePieces.TILE, 0.0, -tile.w * SidePieces.TILE)
			stood.add_child(holder)
			kit.build(pieces, holder, {"groups": {key: {}}, "lines": {}, "locals": {}, "tile": tile}, map)
		var way := TypedRead.dict(WayRecords.sides(map), key)
		var shared := SidePieces.sides_of(key).filter(func(face: Array) -> bool: return logged(str(face[0]))).size() == 2
		for face: Dictionary in TypedRead.dict(way, "faces").values():
			if not sockets.has(TypedRead.text(face, "room")):
				continue
			var window := TypedRead.dict(face, "window")
			for part: Dictionary in SideKitDraw.edge_spans(map, pieces, key):
				if part["kind"] != "gate":
					continue
				var width := TypedRead.num(window, "width", TypedRead.num(part, "to") - TypedRead.num(part, "from")) + CASING * 2.0
				var centre := (Vector3(line.x, 0.0, line.z) - middle).dot(across)
				holes.append(Rect2(centre - width * 0.5, floor_y - 1.0, width, TypedRead.num(window, "height", socket.y) + CASING + 1.0))
				if shared:
					var clear := width - (CASING + LEAF_SIDE) * 2.0
					ways_through.append(Rect2(centre - clear * 0.5, floor_y + 0.3, clear, TypedRead.num(window, "height", socket.y) - 0.6))
			break
	if drawn == 0:
		stood.free()
		return
	var frame := HouseKitCrown.frame_of(finish, room, Grid.SIDES[side])
	if not frame.is_empty():
		var ground := TypedRead.arr(TypedRead.dict(finish, "plan"), "miniature_ground")
		var rows: Array = TypedRead.arr(frame, "rows").map(func(at: Variant) -> Dictionary: return ground[int(float(at))])
		var centre := SideKitDraw.frame_centre(layout, room, side, Vector4i.ZERO) - normal * HouseKitCrown.frame_out(finish, room, Grid.SIDES[side])
		centre.y = floor_y
		holes.append_array(openings(finish, rows, centre, middle, normal))
	var wood := PackedVector3Array()
	var board := PackedVector3Array()
	gather(stood, Transform3D.IDENTITY, middle, normal, wood, board)
	stood.free()
	if wood.is_empty() and board.is_empty():
		walless.append("%s %s" % [room, Grid.SIDES[side]])
		return
	check(not board.is_empty(), "room %s %s: the game draws this wall" % [room, Grid.SIDES[side]])
	walls += 1
	for way_through: Rect2 in ways_through:
		doors += 1
		check(clear_through(wood, way_through), "room %s %s: a log lies across the door" % [room, Grid.SIDES[side]])
	judge("room %s %s" % [room, Grid.SIDES[side]], wood, board, along, half, Vector2(floor_y + 0.55, floor_y + 3.3), holes)

func logged(room: String) -> bool:
	var plan := TypedRead.dict(TypedRead.dict(BuildingIndex.resolved(map, "finishes"), room), "plan")
	return TypedRead.arr(plan, "miniature_ground").any(func(row: Dictionary) -> bool: return row["part"] == LOG)

func clear_through(wood: PackedVector3Array, way_through: Rect2) -> bool:
	var size := Vector2i((way_through.size / Vector2(ACROSS, UP)).floor()) + Vector2i.ONE
	var found := depths(wood, Rect2(way_through.position, Vector2(ACROSS, UP)), size)
	return Array(found).all(func(depth: float) -> bool: return depth == INF)

func check_upstairs(file: String, design: Dictionary) -> void:
	var cells := TypedRead.arr(design, "rooms")
	var rooms: Array = range(1, cells.size() + 1).map(func(id: int) -> String: return str(id))
	var plan := HouseKitCrown.stood_on(rooms, design)
	var panels: Array = TypedRead.arr(plan, "placements").filter(func(row: Dictionary) -> bool:
		return str(row["key"]).begins_with("s1/") and str(row["part"]) in ["wall", "wall_half", "plain_end"] and not "post/" in str(row["key"]))
	var upper_logs: Array = TypedRead.arr(plan, "placements").filter(func(row: Dictionary) -> bool:
		return str(row["key"]).begins_with("s1/") and str(row["part"]) == LOG)
	for room: String in rooms:
		var rect := BuildingIndex.room_rect(plan, room)
		var middle := Vector3(rect.get_center().x, 0.0, -rect.get_center().y) * Grid.SIZE
		var finish := {"plan": plan, "offset": [rect.get_center().x, rect.get_center().y]}
		for side: int in 4:
			var normal := RectIndex.side_normal(side)
			var across := Vector3.UP.cross(normal)
			var half: float = absf(Vector3(rect.size.x, 0.0, rect.size.y).dot(normal)) * Grid.SIZE * 0.5
			var along: float = absf(Vector3(rect.size.x, 0.0, rect.size.y).dot(across)) * Grid.SIZE * 0.5
			var above := panels.filter(func(row: Dictionary) -> bool: return str(row["key"]).begins_with("s1/%s/" % Grid.SIDES[side]))
			var own := above.filter(func(row: Dictionary) -> bool:
				return absf((vector(row["origin"]) - middle).dot(across)) < along)
			if own.is_empty():
				continue
			var foot: float = own.map(func(row: Dictionary) -> float:
				return vector(row["origin"]).y - vector(row["size"]).y * 0.5).min()
			var high: float = own.map(func(row: Dictionary) -> float:
				return vector(row["origin"]).y + vector(row["size"]).y * 0.5).max()
			var up_logs := Node3D.new()
			var up_board := Node3D.new()
			HouseKitCrown.stand_rows(up_logs, finish, upper_logs, BASE + middle, "Upper")
			HouseKitCrown.stand_rows(up_board, finish, panels, BASE + middle, "Upper")
			var wood := PackedVector3Array()
			var board := PackedVector3Array()
			var unused := PackedVector3Array()
			gather(up_logs, Transform3D.IDENTITY, BASE + middle, normal, unused, wood)
			gather(up_board, Transform3D.IDENTITY, BASE + middle, normal, unused, board)
			judge("%s room %s %s upstairs" % [file, room, Grid.SIDES[side]], wood, board, along, half,
				Vector2(foot + 0.3, high - 0.3), [])
			for holder: Node3D in [up_logs, up_board]:
				holder.free()

static func vector(value: Variant) -> Vector3:
	var parts := TypedRead.arr_of(value)
	return Vector3(TypedRead.num_of(parts[0]), TypedRead.num_of(parts[1]), TypedRead.num_of(parts[2]))

func judge(what: String, logs: PackedVector3Array, lining: PackedVector3Array, along: float, half: float, heights: Vector2, holes: Array) -> void:
	var columns := int((along - 1.0) * 2.0 / ACROSS) + 1
	var lines := int((heights.y - heights.x) / UP) + 1
	var grid := Rect2(-(along - 1.0), heights.x, ACROSS, UP)
	var wood := depths(logs, grid, Vector2i(columns, lines))
	var board := depths(lining, grid, Vector2i(columns, lines))
	var bare: int = 0
	var met: int = 0
	var nearest: float = INF
	var reliefs: Array[float] = []
	for column: int in columns:
		var found: Array[float] = []
		for line: int in lines:
			var at := line * columns + column
			var point := grid.position + grid.size * Vector2(column, line)
			if holes.any(func(hole: Rect2) -> bool: return hole.has_point(point)):
				continue
			if minf(wood[at], board[at]) == INF:
				continue
			met += 1
			nearest = minf(nearest, minf(wood[at], board[at]))
			if board[at] < wood[at]:
				bare += 1
			else:
				found.append(wood[at])
		if found.size() > lines / 2:
			found.sort()
			reliefs.append(found[int(found.size() * 0.9)] - found[int(found.size() * 0.05)])
	reliefs.sort()
	var share: float = float(bare) / met if met > 0 else 1.0
	var relief: float = reliefs[reliefs.size() / 2] if not reliefs.is_empty() else 0.0
	check(share <= BOARD_SHARE, "%s: flat board shows on %.0f%% of the wall" % [what, share * 100.0])
	check(relief >= RELIEF, "%s: the logs stand %.2f proud of their seams" % [what, relief])
	check(nearest >= half - NEAREST, "%s: the wall comes %.2f into the room" % [what, half - nearest])

func openings(finish: Dictionary, rows: Array, centre: Vector3, middle: Vector3, normal: Vector3) -> Array:
	var found: Dictionary = {}
	for row: Dictionary in rows:
		if not str(row["part"]) in OPENINGS or vector(row["size"]).y <= 0.0:
			continue
		var holder := Node3D.new()
		HouseKitCrown.stand_frame(holder, finish, [row], centre)
		var group := str(row["key"]).get_base_dir()
		for vertex: Vector3 in corners(holder, middle, normal):
			var point := Vector2(vertex.x, vertex.y)
			found[group] = (found[group] as Rect2).expand(point) if found.has(group) else Rect2(point, Vector2.ZERO)
		holder.free()
	return found.values()

func corners(holder: Node3D, middle: Vector3, normal: Vector3) -> PackedVector3Array:
	var wood := PackedVector3Array()
	var rest := PackedVector3Array()
	gather(holder, Transform3D.IDENTITY, middle, normal, wood, rest)
	wood.append_array(rest)
	return wood

func gather(node: Node, under: Transform3D, middle: Vector3, normal: Vector3, wood: PackedVector3Array, rest: PackedVector3Array) -> void:
	var across := Vector3.UP.cross(normal)
	var placed := under * (node as Node3D).transform if node is Node3D else under
	var mesh: Mesh = null
	var poses: Array = []
	var from := under
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
		poses = [(node as MeshInstance3D).transform]
	elif node is MultiMeshInstance3D:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
		poses = BatchPoses.of(node)
		from = placed
	if mesh != null:
		var faces := mesh.get_faces()
		var timber := str(node.name).contains(WOOD)
		for pose: Transform3D in poses:
			for vertex: Vector3 in faces:
				var at := from * pose * vertex - middle
				var flat := Vector3(at.dot(across), at.y, at.dot(normal))
				if timber:
					wood.append(flat)
				else:
					rest.append(flat)
	for child: Node in node.get_children():
		gather(child, placed, middle, normal, wood, rest)

func depths(flat: PackedVector3Array, grid: Rect2, count: Vector2i) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	found.resize(count.x * count.y)
	found.fill(INF)
	for start: int in range(0, flat.size(), 3):
		press(found, flat[start], flat[start + 1], flat[start + 2], grid, count)
	return found

func press(found: PackedFloat32Array, a: Vector3, b: Vector3, c: Vector3, grid: Rect2, count: Vector2i) -> void:
	if maxf(a.z, maxf(b.z, c.z)) <= 0.0:
		return
	var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
	var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
	var first := Vector2i(((low - grid.position) / grid.size).ceil()).max(Vector2i.ZERO)
	var last := Vector2i(((high - grid.position) / grid.size).floor()).min(count - Vector2i.ONE)
	var area := (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
	if absf(area) < 1e-9:
		return
	for line: int in range(first.y, last.y + 1):
		for column: int in range(first.x, last.x + 1):
			var point := grid.position + grid.size * Vector2(column, line)
			var u := ((point.x - a.x) * (c.y - a.y) - (c.x - a.x) * (point.y - a.y)) / area
			var v := ((b.x - a.x) * (point.y - a.y) - (point.x - a.x) * (b.y - a.y)) / area
			if u < -1e-6 or v < -1e-6 or u + v > 1.0 + 1e-6:
				continue
			var depth: float = a.z + (b.z - a.z) * u + (c.z - a.z) * v
			var at := line * count.x + column
			if depth > 0.0 and depth < found[at]:
				found[at] = depth
