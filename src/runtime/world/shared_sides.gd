class_name SharedSides
extends RefCounted

const BESIDE := HouseDoor.BESIDE
const SPANS := HouseDoor.SPANS
const JOINTS := "joints"
const VIEWERS := "viewers"
const HOSTS := "corner_hosts"
const OWNER_META: StringName = &"side_kit_owner"
const SHOWN_META: StringName = &"side_kit_shown_by"
const FACED: Array[String] = ["kit_wall", "kit_lining"]
const PIER := "kit_post"
const SHARERS: int = 2
const FIRST_BIT: int = 16

static func besides(catalogue: MapCatalogue, edge: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(BuildingIndex.resolved(catalogue, "courses"), edge), BESIDE)

static func owners_on(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	var owners := PackedStringArray([""])
	for room: String in besides(catalogue, edge):
		owners.append(room)
	return owners

static func is_baked(record: Dictionary) -> bool:
	return not record.has(SPANS)

static func lays_baked(catalogue: MapCatalogue, edge: String) -> bool:
	var found := besides(catalogue, edge)
	return found.keys().any(func(room: String) -> bool:
		var record := TypedRead.dict(found, room)
		return is_baked(record) and not record.has(VIEWERS) and HouseKitCrown.owned_in(PackedStringArray([room])).is_empty())

static func only(facts: Dictionary, room: String) -> Dictionary:
	return {room: facts[room]} if facts.has(room) else {}

static func name_on(pieces: SidePieces, catalogue: MapCatalogue, edge: String, sockets: Dictionary, whole: Dictionary, length: float) -> Dictionary:
	for face: Array in SidePieces.sides_of(edge):
		var room := str(face[0])
		var side := TypedRead.int_val(face[1])
		if side < 0 or whole.has(room):
			continue
		if pieces.covers(catalogue, edge, room):
			return {room: {VIEWERS: pieces.covered_rooms(catalogue, edge)}}
		if not sockets.has(room):
			return {room: {}} if BakedRooms.sky(catalogue, room) == BakedRooms.ROOFED and pieces.kit_edges[pieces.edge_index[edge]] == 1 else {}
		var laid := pieces.wall_spans(pieces.wall_layout(edge))
		var way := SideKitDraw.way_on(pieces, catalogue, edge, room, side)
		if laid.is_empty() and not pieces.held.has(edge):
			laid = SideKitDraw.course_spans(way, room, length, SideKitDraw.stretch_offset(catalogue.layout, room, side, pieces.stretch_of(catalogue.layout, edge, room)))
		return {room: {} if laid.is_empty() or SideKitDraw.low_side(catalogue, edge) else {SPANS: laid, "way": way}}
	return {}

static func viewers(catalogue: MapCatalogue, edge: String, owner: String) -> PackedStringArray:
	var record := TypedRead.dict(besides(catalogue, edge), owner)
	if record.has(VIEWERS):
		var seen: PackedStringArray = record[VIEWERS]
		return seen
	return HouseKitCrown.owned_in(PackedStringArray([owner]))

static func keep_piers(pieces: SidePieces, catalogue: MapCatalogue, courses: Dictionary, whole: Dictionary) -> void:
	var layout := catalogue.layout
	var found: Array[Array] = []
	for edge: String in courses:
		var named := TypedRead.dict(TypedRead.dict(courses, edge), BESIDE)
		for room: String in named:
			if is_baked(TypedRead.dict(named, room)):
				found.append([edge, room])
	for pair: Array in found:
		var edge: String = pair[0]
		var room: String = pair[1]
		for face: Array in SidePieces.sides_of(edge):
			var id := str(face[0])
			var side := TypedRead.int_val(face[1])
			if not whole.has(id) or side < 0:
				continue
			var stretch := pieces.stretch_of(layout, edge, id)
			var middle := pieces.way_middle(layout, edge, id, side)
			for next: int in [(side + 1) % 4, (side + 3) % 4]:
				var joint := middle + RectIndex.side_normal(next) * (stretch.y - stretch.x) * Grid.SIZE * 0.5
				var street := next_along(pieces, catalogue, edge, id, side, next, joint)
				if street.is_empty() and SideKitDraw.ends_at(stretch, RectIndex.side_line(layout.rect_of(id), next)):
					street = SideKitDraw.corner_edge(pieces, catalogue, id, side, next)
				if not courses.has(street):
					continue
				var course := TypedRead.dict(courses, street)
				if not course.has(BESIDE):
					course[BESIDE] = {}
				var named := TypedRead.dict(course, BESIDE)
				if not named.has(room):
					named[room] = {}
				var record := TypedRead.dict(named, room)
				record[JOINTS] = TypedRead.arr(record, JOINTS) + [joint]
				if pieces.covers(catalogue, edge, room):
					record[VIEWERS] = pieces.covered_rooms(catalogue, edge)

static func next_along(pieces: SidePieces, catalogue: MapCatalogue, edge: String, id: String, side: int, next: int, joint: Vector3) -> String:
	for key: String in pieces.keys_along(BakedEdges.of(catalogue), catalogue.layout, id, side):
		var stretch := pieces.stretch_of(catalogue.layout, key, id)
		var start := pieces.way_middle(catalogue.layout, key, id, side) - RectIndex.side_normal(next) * (stretch.y - stretch.x) * Grid.SIZE * 0.5
		if key != edge and pieces.draws(key) and RectIndex.flat(start - joint, false).length() <= JoinedWalls.PIER_REACH:
			return key
	return ""

static func keeps(role: String, pose: Transform3D, edge: String, room: String, record: Dictionary, tile: Vector4i) -> bool:
	for face: Array in SidePieces.sides_of(edge):
		if str(face[0]) == room:
			return not role in FACED or pose.basis.z.dot(RectIndex.side_normal(TypedRead.int_val(face[1]))) > 0.0
	var corner := Vector3(tile.z * SidePieces.TILE, 0.0, -tile.w * SidePieces.TILE)
	return role == PIER and TypedRead.arr(record, JOINTS).any(func(joint: Vector3) -> bool:
		return RectIndex.flat(pose.origin + corner - joint, false).length() <= JoinedWalls.PIER_REACH)

static func known(catalogue: MapCatalogue, room: String) -> bool:
	return catalogue.drawn(room) or BuildingIndex.outside_stands(catalogue, room)

static func shown_by(catalogue: MapCatalogue, edge: String, own: int) -> int:
	var named := besides(catalogue, edge)
	var rooms := SidePieces.sides_of(edge).map(func(face: Array) -> String: return str(face[0]))
	var shared := rooms.any(func(room: String) -> bool: return named.has(room))
	var shown := own if not shared or rooms.any(func(room: String) -> bool: return not named.has(room) and known(catalogue, room)) else 0
	for room: String in named:
		if known(catalogue, room):
			shown |= bit_of(catalogue, edge, room)
	return shown

static func guests_on(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	var ends := SidePieces.rooms_of(edge)
	return PackedStringArray(besides(catalogue, edge).keys().filter(func(room: String) -> bool: return not room in ends))

static func lent_by(catalogue: MapCatalogue, edge: String) -> int:
	var shown := 0
	for room: String in guests_on(catalogue, edge):
		if known(catalogue, room):
			shown |= bit_of(catalogue, edge, room)
	return shown

static func hosts(courses: Dictionary) -> Dictionary:
	var found := {}
	for edge: String in courses:
		var beside := TypedRead.dict(TypedRead.dict(courses, edge), BESIDE)
		if beside.is_empty():
			continue
		var ends := SidePieces.rooms_of(edge)
		for room: String in beside:
			if room in ends:
				continue
			if not found.has(room):
				found[room] = PackedStringArray()
			if not ends[0] in (found[room] as PackedStringArray):
				found[room] = (found[room] as PackedStringArray) + PackedStringArray([ends[0]])
	return found

static func hosts_of(catalogue: MapCatalogue, rooms: Array) -> Array[String]:
	var carried := BuildingIndex.resolved(catalogue, HOSTS)
	var found: Array[String] = []
	for room: String in rooms:
		for host: String in carried.get(room, PackedStringArray()):
			if not host in found:
				found.append(host)
	return found

static func bit_of(catalogue: MapCatalogue, edge: String, room: String) -> int:
	return FIRST_BIT << besides(catalogue, edge).keys().find(room)

static func own_half(boxes: Array[AABB], line: Vector3, normal: Vector3) -> Array[AABB]:
	var axis := normal.abs().max_axis_index()
	var kept: Array[AABB] = []
	for box: AABB in boxes:
		var low := box.position
		var high := box.end
		if normal[axis] > 0.0:
			high[axis] = minf(high[axis], line[axis])
		else:
			low[axis] = maxf(low[axis], line[axis])
		if high[axis] > low[axis]:
			kept.append(AABB(low, high - low))
	return kept

static func outer_rows(finish: Dictionary, room: String, side: int, window: Dictionary) -> Array:
	return HouseKitCrown.ground_frame(finish, room, Grid.SIDES[side], window).filter(func(row: Dictionary) -> bool: return not TypedRead.text(row, "key").contains("/inside/"))

static func stand_outer(holder: Node3D, pieces: SidePieces, catalogue: MapCatalogue, edge: String, finish: Dictionary, room: String, seat: Vector3, line: Vector3, tile: Vector4i,
		rows: Array, cuts: HouseKitParts.Cuts) -> void:
	var side := int(seat.z)
	var normal := RectIndex.side_normal(side)
	if rows.is_empty() or not SideKitDraw.along_tile(line, normal) or SideKitDraw.frame_edge(pieces, catalogue, room, side, true) != edge:
		return
	var centre := SideKitDraw.frame_centre(catalogue.layout, room, side, tile) - normal * (HouseKitCrown.PROUD + HouseKitCrown.frame_out(finish, room, Grid.SIDES[side]))
	HouseKitCrown.stand_frame(holder, finish, rows, Vector3(centre.x, seat.x, centre.z), cuts)
