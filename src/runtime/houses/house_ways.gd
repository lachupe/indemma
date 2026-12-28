class_name HouseWays
extends RefCounted

const RECESS: float = 0.28
const CASING: float = 0.3
const CASING_DEEP: float = 0.96
const SHORTEST_LOG: float = 0.2
const DOORS := "doors"
const PAINTED := "painted"

static func on_rooms(design: Dictionary, rooms: Array) -> Array[Dictionary]:
	var cells := TypedRead.arr(design, "rooms")
	var parts: Array[Dictionary] = []
	for part: Dictionary in TypedRead.arr(design, DOORS):
		parts.append(part_on_rooms(part, cells, rooms))
	return parts

static func part_on_rooms(part: Dictionary, cells: Array, rooms: Array) -> Dictionary:
	var stood := part.duplicate()
	stood["ways"] = TypedRead.arr(part, "ways").map(func(cell: String) -> String: return str(rooms[cells.find(cell)]))
	var frames := {}
	var made := TypedRead.dict(part, "frames")
	for cell: String in made:
		frames[str(rooms[cells.find(cell)])] = {TypedRead.text(part, "side"): made[cell]}
	stood["frames"] = frames
	var front := cells.find(TypedRead.text(part, "front"))
	stood["front"] = str(rooms[front]) if front >= 0 else ""
	return stood

static func house_rooms(plan: Dictionary) -> Array:
	var members := TypedRead.arr(plan, "members")
	return members if not members.is_empty() else TypedRead.arr(plan, "rooms")


static func painted_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	var part := TypedRead.dict(plan, PAINTED)
	return part if TypedRead.text(part, "side") == side and catalogue.house_shut(house_rooms(plan)) else {}

static func known_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Array[String]:
	var known: Array[String] = []
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		if TypedRead.text(part, "side") != side:
			continue
		for room: String in TypedRead.arr(part, "ways"):
			if not known.has(room) and not WayRecords.side_concealed(catalogue, room, side):
				known.append(room)
	return known

static func part_on(catalogue: MapCatalogue, plan: Dictionary, side: String) -> Dictionary:
	var known := known_on(catalogue, plan, side)
	if known.is_empty():
		return painted_on(catalogue, plan, side)
	for part: Dictionary in TypedRead.arr(plan, DOORS):
		var ways := TypedRead.arr(part, "ways")
		if TypedRead.text(part, "side") == side and ways.size() == known.size() and ways.all(func(room: String) -> bool: return known.has(room)):
			return part
	return {}

static func opened_by(plan: Dictionary, part: Dictionary) -> Dictionary:
	return plan.merged({"miniature_ground": TypedRead.arr(part, "ground"), "frames": TypedRead.dict(part, "frames")}, true)

static func glass_of(plan: Dictionary, room: String, side: int) -> Array:
	var at := TypedRead.arr(plan, "rooms").find(room)
	var offsets := TypedRead.arr(plan, "offsets")
	var offset := TypedRead.arr_of(offsets[at]) if at >= 0 and at < offsets.size() else []
	return TypedRead.arr(BuildingIndex.ground_windows(plan, offset, BuildingIndex.span_in(TypedRead.arr(plan, "spans"), at)), side)

static func windows_ever(finish: Dictionary, room: String, side: int) -> Array:
	var windows := TypedRead.arr(TypedRead.dict(finish, "windows"), side).duplicate()
	var plan := TypedRead.dict(finish, "plan")
	for part: Dictionary in TypedRead.arr(plan, DOORS) + [TypedRead.dict(plan, PAINTED)]:
		if TypedRead.text(part, "side") != Grid.SIDES[side]:
			continue
		for glass: Rect2 in glass_of(opened_by(plan, part), room, side):
			if not windows.has(glass):
				windows.append(glass)
	return windows

static func painted_leaf(plan: Dictionary, room: String, side: int) -> float:
	var part := TypedRead.dict(plan, PAINTED)
	if TypedRead.text(part, "side") != Grid.SIDES[side] or TypedRead.text(part, "front") != room:
		return 0.0
	for piece: Dictionary in TypedRead.arr(part, "hung"):
		if TypedRead.text(piece, "part") == "painted_leaf":
			return TypedRead.num_of(TypedRead.arr(piece, "size")[0])
	return 0.0

static func finish_on(catalogue: MapCatalogue, finish: Dictionary, room: String, side: int) -> Dictionary:
	var plan := TypedRead.dict(finish, "plan")
	if side < 0 or not (plan.has(DOORS) or plan.has(PAINTED)):
		return finish
	var part := part_on(catalogue, plan, Grid.SIDES[side])
	if part.is_empty():
		return finish
	var opened := opened_by(plan, part)
	var windows := {}
	windows.merge(TypedRead.dict(finish, "windows"))
	windows[side] = glass_of(opened, room, side)
	return finish.merged({"plan": opened, "windows": windows, "part": part}, true)

static func inside_unknown(catalogue: MapCatalogue, room: String) -> bool:
	return catalogue.discovering() and not catalogue.drawn(room)

static func hidden_inside(finish: Dictionary) -> Dictionary:
	return finish.merged({"lining": TypedRead.text(finish, "material"), "inside_colour": TypedRead.text(finish, "colour"), "wainscot": 0.0, "faces": {}}, true)

static func finishes_on(catalogue: MapCatalogue, edge: String, finishes: Dictionary) -> Dictionary:
	var told := finishes
	for face: Array in SidePieces.sides_of(edge):
		var room := str(face[0])
		if not finishes.has(room):
			continue
		var kept := TypedRead.dict(finishes, room)
		var finish := finish_on(catalogue, kept, room, TypedRead.int_val(face[1]))
		if inside_unknown(catalogue, room):
			finish = hidden_inside(finish)
		if not is_same(finish, kept):
			told = told.merged({room: finish}, true)
	return told

static func side_state(catalogue: MapCatalogue, edge: String) -> Array:
	var state: Array = []
	var finishes := BuildingIndex.resolved(catalogue, "finishes")
	for face: Array in SidePieces.sides_of(edge):
		var room := str(face[0])
		var side := TypedRead.int_val(face[1])
		if side >= 0 and finishes.has(room):
			var plan := TypedRead.dict(TypedRead.dict(finishes, room), "plan")
			var facing := Grid.SIDES[side]
			state.append([room, inside_unknown(catalogue, room), known_on(catalogue, plan, facing), not painted_on(catalogue, plan, facing).is_empty()])
	return state

static func hang_front(holder: Node3D, finish: Dictionary, room: String, centre: Vector3) -> void:
	var part := TypedRead.dict(finish, "part")
	if TypedRead.text(part, "front") == room:
		HouseKitCrown.stand_rows(holder, finish, TypedRead.arr(part, "hung"), centre, "PaintedDoor" if TypedRead.arr(part, "ways").is_empty() else "HouseTrade")

static func lined(pose: Transform3D, framing: Array) -> Transform3D:
	var near := float("recessed" in framing)
	var far := float("behind" in framing)
	if "halved" in framing:
		near = 2.0
		far = 0.0
	if near + far == 0.0:
		return pose
	return pose.translated(pose.basis.z * RECESS * 0.5 * (near - far)).scaled_local(Vector3(1.0, 1.0, 1.0 - RECESS * (near + far)))

static func set_in(box: AABB, normal: Vector3, near: float, far: float) -> AABB:
	var cut := SideKitDraw.FIELD * RECESS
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
	headers.assign(headers.map(func(box: AABB) -> AABB: return set_in(SideKitDraw.slimmed(box, normal), normal, near, far)))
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

static func planned_framing(framing: Array, finish: Dictionary) -> Array:
	return framing + (["planned", "recessed"] if finish.get("recess", false) else ["planned"])
