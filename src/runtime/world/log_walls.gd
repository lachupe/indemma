class_name LogWalls
extends RefCounted

const CASING: float = 0.3
const CASING_DEEP: float = 0.96
const SHORTEST_LOG: float = 0.2

static func set_in(box: AABB, normal: Vector3, near: float, far: float) -> AABB:
	var cut := SideKitDraw.FIELD * HouseWays.RECESS
	var size := box.size - normal.abs() * cut * (near + far)
	return AABB(box.get_center() + normal * cut * 0.5 * (near - far) - size * 0.5, size)

static func log_rows(finish: Dictionary, room: String, side: int) -> Array:
	if not finish.get("recess", false):
		return []
	var ground := TypedRead.arr(TypedRead.dict(finish, "plan"), "miniature_ground")
	var rows: Array = TypedRead.arr(HouseKitCrown.frame_of(finish, room, Grid.SIDES[side]), "rows").map(func(at: Variant) -> Dictionary: return ground[TypedRead.int_val(at)])
	return rows.filter(func(row: Dictionary) -> bool: return str(row["key"]).contains("/inside/"))

static func clear_of_way(rows: Array, middle: float, axis: int, width: float, height: float) -> Array:
	var low := middle - width * 0.5 - CASING + 0.02
	var high := middle + width * 0.5 + CASING - 0.02
	var kept: Array = []
	for row: Dictionary in rows:
		var origin := TypedRead.arr(row, "origin")
		var size := TypedRead.arr(row, "size")
		var at := TypedRead.num_of(origin[axis])
		var length := TypedRead.num_of(size[0])
		if TypedRead.num_of(origin[1]) - TypedRead.num_of(size[1]) * 0.5 > height + CASING - 0.02 or at + length * 0.5 <= low or at - length * 0.5 >= high:
			kept.append(row)
			continue
		for piece: Vector2 in [Vector2(at - length * 0.5, low), Vector2(high, at + length * 0.5)]:
			if piece.y - piece.x < SHORTEST_LOG:
				continue
			var moved := origin.duplicate()
			var sized := size.duplicate()
			moved[axis] = (piece.x + piece.y) * 0.5
			sized[0] = piece.y - piece.x
			kept.append(row.merged({"origin": moved, "size": sized, "key": "%s/%d" % [row["key"], kept.size()]}, true))
	return kept

static func casings(line: Vector3, seat: Vector3, spans: Array, window: Dictionary) -> Array[AABB]:
	var found: Array[AABB] = []
	var normal := RectIndex.side_normal(int(seat.z))
	var tangent := Vector3.UP.cross(normal)
	if not SideKitDraw.along_tile(line, normal):
		return found
	var height := TypedRead.num(window, "height", seat.y)
	var rise := height + CASING + SideKitDraw.foundation_drop()
	var post := tangent.abs() * CASING + Vector3.UP * rise + normal.abs() * CASING_DEEP
	for span: Dictionary in spans:
		if span["kind"] != "gate":
			continue
		var width := TypedRead.num(window, "width", TypedRead.num(span, "to") - TypedRead.num(span, "from"))
		var lintel := tangent.abs() * width + Vector3.UP * CASING + normal.abs() * CASING_DEEP
		for hand: float in [-1.0, 1.0]:
			var centre := Vector3(line.x, SideKitDraw.foundation_top(seat.x) + rise * 0.5, line.z) + tangent * hand * (width + CASING) * 0.5
			found.append(AABB(centre - post * 0.5, post))
		found.append(AABB(Vector3(line.x, seat.x + height + CASING * 0.5, line.z) - lintel * 0.5, lintel))
	return found

static func log_wall(holder: Node3D, pieces: SidePieces, catalogue: MapCatalogue, edge: String, finishes: Dictionary,
		seats: Array[Vector3], line: Vector3, tile: Vector4i, spans: Array, window: Dictionary, headers: Array[AABB]) -> Array:
	FrameBudget.begin(&"l.log_wall")
	var x_out: Array = x_log_wall(holder, pieces, catalogue, edge, finishes, seats, line, tile, spans, window, headers)
	FrameBudget.end(&"l.log_wall")
	return x_out

static func x_log_wall(holder: Node3D, pieces: SidePieces, catalogue: MapCatalogue, edge: String, finishes: Dictionary,
		seats: Array[Vector3], line: Vector3, tile: Vector4i, spans: Array, window: Dictionary, headers: Array[AABB]) -> Array:
	var faces: Array = []
	for face: Array in SidePieces.sides_of(edge):
		var room := str(face[0])
		var side := TypedRead.int_val(face[1])
		var rows := log_rows(TypedRead.dict(finishes, room), room, side) if side >= 0 else []
		if not rows.is_empty():
			faces.append([room, side, rows])
	if faces.is_empty():
		return []
	var near := float(seats.size() > 1 or faces.any(func(face: Array) -> bool: return face[1] == int(seats[0].z)))
	var far := float(seats.size() > 1 or faces.any(func(face: Array) -> bool: return face[1] != int(seats[0].z)))
	var normal := RectIndex.side_normal(int(seats[0].z))
	headers.assign(headers.map(func(box: AABB) -> AABB: return set_in(SideKitDraw.behind_frame(box, line, normal), normal, near, far)))
	headers.append_array(casings(line, seats[0], spans, window))
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	for face: Array in faces:
		var room: String = face[0]
		var side: int = face[1]
		var facing := RectIndex.side_normal(side)
		if not SideKitDraw.along_tile(line, facing) or SideKitDraw.frame_edge(pieces, catalogue, room, side) != "" \
				or SideKitDraw.frame_edge(pieces, catalogue, room, side, true) != edge:
			continue
		var finish := TypedRead.dict(finishes, room)
		var centre := SideKitDraw.frame_centre(catalogue.layout, room, side, tile) - facing * HouseKitCrown.frame_out(finish, room, Grid.SIDES[side])
		var socket: Vector2 = sockets[room]
		centre.y = socket.x - tile.y * Grid.LEVEL_HEIGHT
		var rows: Array = face[2]
		for span: Dictionary in spans:
			if span["kind"] != "gate":
				continue
			var offset := TypedRead.arr(finish, "offset")
			var shift := centre - Vector3(TypedRead.num_of(offset[0]), 0.0, -TypedRead.num_of(offset[1])) * Grid.SIZE
			var axis := 2 if side % 2 == 0 else 0
			var width := TypedRead.num(window, "width", TypedRead.num(span, "to") - TypedRead.num(span, "from"))
			rows = clear_of_way(rows, (line - shift)[axis], axis, width, TypedRead.num(window, "height", seats[0].y))
		HouseKitCrown.stand_frame(holder, finish, rows, centre)
	var kept := TypedRead.arr(TypedRead.dict(finishes, str(faces[0][0])), "framing")
	var halved: Array = ["halved"] if seats.size() > 1 and faces.size() > 1 else []
	return kept + ["planned"] + (["recessed"] if near > 0.0 else []) + (["behind"] if far > 0.0 else []) + halved
