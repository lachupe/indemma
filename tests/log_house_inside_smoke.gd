# tier: fast
extends "res://tests/test_support.gd"


const LOG: String = "vale_log"
const OPENINGS: Array[String] = ["window", "window_sill", "door"]
const BASE := Vector3(64.0, 0.0, -64.0)
const ACROSS: float = 0.23
const UP: float = 0.05
const BOARD_SHARE: float = 0.12
const RELIEF: float = 0.11
const NEAREST: float = 0.5

var failed: bool = false
var kit := SideKitDraw.new()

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
		check_house(file, design)
		await process_frame
	check(seen > 0, "log houses are shipped")
	end_test(1 if failed else 0)

func check_house(file: String, design: Dictionary) -> void:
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
			var frame := HouseKitCrown.frame_of(finish, room, Grid.SIDES[side])
			if frame.is_empty():
				continue
			var normal := RectIndex.side_normal(side)
			var half: float = absf(Vector3(rect.size.x, 0.0, rect.size.y).dot(normal)) * Grid.SIZE * 0.5
			var ground := TypedRead.arr(plan, "miniature_ground")
			var rows: Array = TypedRead.arr(frame, "rows").map(func(at: Variant) -> Dictionary: return ground[int(float(at))])
			var centre := BASE + middle + normal * (HouseKitCrown.PROUD - TypedRead.num(frame, "out"))
			var logs := Node3D.new()
			var others := Node3D.new()
			var lining := Node3D.new()
			HouseKitCrown.stand_frame(logs, finish, rows.filter(func(row: Dictionary) -> bool: return row["part"] == LOG), centre)
			HouseKitCrown.stand_frame(others, finish, rows.filter(func(row: Dictionary) -> bool: return row["part"] != LOG), centre)
			var holes := openings(finish, rows, centre, BASE + middle, normal)
			var seats: Array[Vector3] = [Vector3(0.0, TypedRead.num(plan, "wall_top"), side)]
			var bases: Array[AABB] = []
			var shared := TypedRead.dict(plan, "finish")
			var framing := HouseWays.planned_framing(TypedRead.arr(shared, "framing"), shared)
			kit.planned_panels(lining, [{"kind": "wall", "from": -half, "to": half}], seats, BASE + middle + normal * half, 0.0,
				HouseScans.material_for("plank"), bases, framing, [])
			judge("%s room %s %s" % [file, room, Grid.SIDES[side]], logs, others, lining, BASE + middle, normal, half, Vector2(0.55, 3.3), holes)
			for holder: Node3D in [logs, others, lining]:
				holder.free()
			var above := panels.filter(func(row: Dictionary) -> bool: return str(row["key"]).begins_with("s1/%s/" % Grid.SIDES[side]))
			var across := Vector3.UP.cross(normal)
			var own := above.filter(func(row: Dictionary) -> bool:
				return absf((HouseKitCrown._as_vec3(row["origin"]) - middle).dot(across)) < half)
			if own.is_empty():
				continue
			var foot: float = own.map(func(row: Dictionary) -> float:
				return HouseKitCrown._as_vec3(row["origin"]).y - HouseKitCrown._as_vec3(row["size"]).y * 0.5).min()
			var high: float = own.map(func(row: Dictionary) -> float:
				return HouseKitCrown._as_vec3(row["origin"]).y + HouseKitCrown._as_vec3(row["size"]).y * 0.5).max()
			var up_logs := Node3D.new()
			var up_others := Node3D.new()
			var up_board := Node3D.new()
			HouseKitCrown.stand_rows(up_logs, finish, upper_logs, BASE + middle, "Upper")
			HouseKitCrown.stand_rows(up_board, finish, panels, BASE + middle, "Upper")
			judge("%s room %s %s upstairs" % [file, room, Grid.SIDES[side]], up_logs, up_others, up_board, BASE + middle, normal, half,
				Vector2(foot + 0.3, high - 0.3), [])
			for holder: Node3D in [up_logs, up_others, up_board]:
				holder.free()

func judge(what: String, logs: Node3D, others: Node3D, lining: Node3D, middle: Vector3, normal: Vector3, half: float, heights: Vector2, holes: Array) -> void:
	var columns := int((half - 1.0) * 2.0 / ACROSS) + 1
	var lines := int((heights.y - heights.x) / UP) + 1
	var grid := Rect2(-(half - 1.0), heights.x, ACROSS, UP)
	var wood := depths(logs, middle, normal, grid, Vector2i(columns, lines))
	var rest := depths(others, middle, normal, grid, Vector2i(columns, lines))
	var board := depths(lining, middle, normal, grid, Vector2i(columns, lines))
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
			if rest[at] < minf(wood[at], board[at]) or minf(wood[at], board[at]) == INF:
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
		if not str(row["part"]) in OPENINGS or HouseKitCrown._as_vec3(row["size"]).y <= 0.0:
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
	var flat := PackedVector3Array()
	var across := Vector3.UP.cross(normal)
	for node: Node in holder.get_children():
		var mesh: Mesh
		var poses: Array = []
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			poses = [(node as MeshInstance3D).transform]
		elif node is MultiMeshInstance3D:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
			poses = BatchPoses.of(node)
		var faces := mesh.get_faces()
		for pose: Transform3D in poses:
			for vertex: Vector3 in faces:
				var from := pose * vertex - middle
				flat.append(Vector3(from.dot(across), from.y, from.dot(normal)))
	return flat

func depths(holder: Node3D, middle: Vector3, normal: Vector3, grid: Rect2, count: Vector2i) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	found.resize(count.x * count.y)
	found.fill(INF)
	var flat := corners(holder, middle, normal)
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
