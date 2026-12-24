class_name PieceFloor
extends RefCounted

const META: StringName = &"piece_floor"
const RECORD: String = "piece"
const FLOOR: String = "floor"
const ROUTE: String = "floor_route"
const DOOR: String = "floor_door"
const FEET: float = 0.3
const REACH: float = 0.6
const LEVEL: float = 1.2
const OUTER: float = 0.4
const HANG: float = 2.0
const LOWERED: float = 0.04
const STRAIGHT: float = 0.6
const SETTLE: float = 0.5
const STEP_OFF: float = 1.0
const WELL: Array = [0.4, 0.4]

class Strip:
	extends RefCounted

	var piece: String = ""
	var way: String = ""
	var own: bool = true
	var place: Transform3D = Transform3D.IDENTITY
	var line: PackedVector3Array = PackedVector3Array()
	var reached: PackedFloat32Array = PackedFloat32Array()
	var half: float = 1.0
	var stand_from: float = 0.0
	var stand_to: float = 0.0
	var foot: float = 0.0
	var entry: float = 0.0
	var stand: Vector3 = Vector3.ZERO

	func take(points: PackedVector3Array) -> void:
		line = points
		reached = PackedFloat32Array([0.0])
		for k: int in range(1, points.size()):
			reached.append(reached[k - 1] + Vector2(points[k].x - points[k - 1].x, points[k].z - points[k - 1].z).length())

	func stretch(s: float) -> int:
		var last: int = line.size() - 2
		for k: int in range(last):
			if s < reached[k + 1]:
				return k
		return last

	func middle(k: int) -> float:
		return (reached[k] + reached[k + 1]) * 0.5

	func project(point: Vector3) -> Vector3:
		var at := Vector2(point.x, point.z)
		var found := Vector3(0.0, 0.0, INF)
		for k: int in range(line.size() - 1):
			var from := Vector2(line[k].x, line[k].z)
			var along: Vector2 = Vector2(line[k + 1].x, line[k + 1].z) - from
			var share: float = clampf((at - from).dot(along) / along.length_squared(), 0.0, 1.0)
			var off: Vector2 = at - from - along * share
			if off.length() < found.z:
				found = Vector3(reached[k] + along.length() * share, off.dot(Vector2(-along.y, along.x).normalized()), off.length())
		return found

	func tread(s: float) -> float:
		return line[stretch(s)].y

	func ramp(s: float) -> float:
		var k: int = stretch(s)
		var other: int = clampi(k + (1 if s > middle(k) else -1), 0, line.size() - 2)
		if other == k:
			return line[k].y
		return lerpf(line[k].y, line[other].y, clampf((s - middle(k)) / (middle(other) - middle(k)), 0.0, 1.0))

	func at(s: float, across: float) -> Vector3:
		var k: int = stretch(s)
		var from := Vector2(line[k].x, line[k].z)
		var along: Vector2 = (Vector2(line[k + 1].x, line[k + 1].z) - from).normalized()
		var on: Vector2 = from + along * (s - reached[k]) + Vector2(-along.y, along.x) * across
		return Vector3(on.x, ramp(s), on.y)

	func holds(point: Vector3, radius: float) -> bool:
		if not own:
			return false
		var on: Vector3 = project(point)
		return on.x >= stand_from and on.x <= stand_to and on.z <= half - radius + 0.001

	func joins(point: Vector3) -> bool:
		return joined(point, project(point))

	func joined(point: Vector3, on: Vector3) -> bool:
		if on.z > half + PieceFloor.REACH:
			return false
		return own or (on.y > -PieceFloor.FEET and absf(point.y - ramp(on.x)) < PieceFloor.LEVEL)

	func level(point: Vector3) -> float:
		var on: Vector3 = project(point)
		return tread(on.x) if on.z <= half + PieceFloor.REACH else NAN

	func height(point: Vector3, goal: Vector3) -> float:
		var on: Vector3 = project(point)
		if not joined(point, on):
			return NAN
		var left: float = Vector2(point.x - goal.x, point.z - goal.z).length()
		return lerpf(tread(on.x), ramp(on.x), clampf(left / PieceFloor.SETTLE, 0.0, 1.0))

	func path(from: Vector3, to: Vector3) -> PackedVector3Array:
		var points := PackedVector3Array()
		var start: Vector3 = project(from)
		var end: Vector3 = project(to)
		var leaves: bool = own or joined(from, start)
		var comes: bool = own or joined(to, end)
		if not leaves and not comes:
			return points
		var side: float = half - PieceFloor.FEET
		var first: float = start.x if leaves else entry
		var last: float = end.x if comes else entry
		var across := Vector2(clampf(start.y, -side, side) if leaves else PieceFloor.OUTER, clampf(end.y, -side, side) if comes else PieceFloor.OUTER)
		if own:
			last = clampf(last, 0.0, stand_to)
		var goal: Vector3 = at(last, across.y) if comes else to
		if comes:
			goal.y = tread(last)
			if end.z <= side and last == end.x:
				goal = Vector3(to.x, goal.y, to.z)
		if absf(last - first) <= PieceFloor.STRAIGHT and leaves == comes:
			if not goal.is_equal_approx(Vector3(to.x, goal.y, to.z)):
				points.append(goal)
			return points
		if not leaves:
			points.append(at(first, across.x))
		var forward: bool = last > first
		for n: int in range(line.size() - 1):
			var k: int = n if forward else line.size() - 2 - n
			var s: float = middle(k)
			if s > minf(first, last) + 0.05 and s < maxf(first, last) - 0.05:
				points.append(at(s, lerpf(across.x, across.y, (s - first) / (last - first))))
		if not comes:
			points.append(at(last, across.y))
		points.append(goal)
		return points

	func door() -> Vector3:
		return at(0.0 if own else middle(line.size() - 2), PieceFloor.OUTER)

	func top() -> Vector3:
		return at(entry, PieceFloor.OUTER)

	func mark() -> Vector3:
		return at(foot if own else entry, 0.0)

	func arrival() -> Vector3:
		if own:
			return stand
		var sides: Array[Vector3] = [at(entry, half + PieceFloor.STEP_OFF), at(entry, -half - PieceFloor.STEP_OFF)]
		return sides[0] if sides[0].length() < sides[1].length() else sides[1]

	func route() -> PackedVector3Array:
		var from: Vector3 = door()
		var points := PackedVector3Array([from])
		points.append_array(path(from, arrival()))
		return points

static func piece_of(catalogue: MapCatalogue, id: String) -> String:
	return TypedRead.text(PlayZone.of(catalogue, id), RECORD) if catalogue != null and not id.is_empty() else ""

static func stands(catalogue: MapCatalogue, id: String) -> bool:
	return not piece_of(catalogue, id).is_empty()

static func floor_row(piece: String) -> Dictionary:
	return TypedRead.dict_of(ImportedPieces.value(piece, FLOOR, {}))

static func strip_of(catalogue: MapCatalogue, id: String) -> Strip:
	var piece: String = piece_of(catalogue, id)
	if piece.is_empty():
		return null
	var row: Dictionary = floor_row(piece)
	var points: PackedVector3Array = points_of(TypedRead.arr(row, "line"))
	if points.size() < 3:
		push_error("PieceFloor: %s of room %s has no floor line" % [piece, id])
		return null
	var strip := Strip.new()
	strip.piece = piece
	strip.way = TypedRead.text(row, "way")
	strip.half = TypedRead.num(row, "half", 1.0)
	strip.take(points)
	strip.entry = strip.reached[1] * 0.5
	var span: Array = TypedRead.arr(row, "stand")
	strip.stand_from = strip.reached[TypedRead.int_val(span[0])]
	strip.stand_to = strip.reached[TypedRead.int_val(span[1])]
	strip.foot = strip.reached[TypedRead.int_of(row, "foot")]
	strip.stand = PlayZone.stand_of(PlayZone.of(catalogue, id))
	return strip

static func points_of(raw: Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for entry: Variant in raw:
		var at: Array = TypedRead.arr_of(entry)
		points.append(Vector3(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]), TypedRead.num_of(at[2])))
	return points

static func strips(catalogue: MapCatalogue, id: String, vertical_exits: Array[String]) -> Array[Strip]:
	var found: Array[Strip] = []
	var own: Strip = strip_of(catalogue, id)
	if own != null:
		found.append(own)
	for direction: String in vertical_exits:
		if own != null and own.way == direction:
			continue
		var hung: Strip = hung_strip(catalogue, id, direction)
		if hung != null:
			found.append(hung)
	return found

static func hung_strip(catalogue: MapCatalogue, id: String, direction: String) -> Strip:
	var far: String = BakedRooms.exit_word(catalogue, id, direction, "far_end")
	if piece_of(catalogue, far).is_empty() or catalogue.layout.frame_of(far) != catalogue.layout.frame_of(id):
		return null
	var strip: Strip = strip_of(catalogue, far)
	if strip == null or strip.way != BakedRooms.opposite(direction):
		return null
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	strip.own = false
	strip.way = direction
	strip.place = Transform3D(Basis.IDENTITY, Vector3.DOWN * LOWERED) * RectIndex.room_transform(layout, id, frame, cell).affine_inverse() \
		* RectIndex.room_transform(layout, far, frame, cell)
	var points := PackedVector3Array()
	for point: Vector3 in strip.line:
		points.append(strip.place * point)
		if points[0].y - points[points.size() - 1].y > HANG:
			break
	strip.take(points)
	return strip

static func hangs(catalogue: MapCatalogue, id: String) -> bool:
	for direction: String in ["up", "down"]:
		if hung_strip(catalogue, id, direction) != null:
			return true
	return false

static func lay(found: Array[Strip], places: Dictionary) -> void:
	for strip: Strip in found:
		if strip.own:
			for key: String in places.keys():
				if key.begins_with("spot:"):
					places[key] = {"at": [strip.stand.x, -strip.stand.z], "facing": 0.0}
		var name: String = "exit:" + strip.way
		if places.has(name):
			places[name] = anchor_of(strip, TypedRead.dict(places, name))

static func anchor_of(strip: Strip, baked: Dictionary) -> Dictionary:
	var anchor: Dictionary = baked.duplicate(true)
	for key: String in ["facing_way", "ground_way", "ground_route", "border", "shell_cut"]:
		anchor.erase(key)
	var mark: Vector3 = strip.mark()
	anchor.merge({"at": [mark.x, -mark.z], "size": WELL, WayShape.REACH: Grid.LEVEL_HEIGHT, "no_opening": true, WayShape.MOUTH_AT: [0.0, 0.0]}, true)
	var turned: Vector3 = Basis(Vector3.UP, WayShape.exit_turn(strip.way, anchor)).inverse() * (strip.arrival() - Vector3(mark.x, 0.0, mark.z))
	anchor[WayShape.ARRIVE_AT] = [turned.x, turned.z]
	anchor[ROUTE] = strip.route()
	anchor[DOOR] = strip.door()
	return anchor

static func all_of(room: Node) -> Array[Strip]:
	var found: Array[Strip] = []
	if room != null and room.has_meta(META):
		found.assign(TypedRead.arr_of(room.get_meta(META)))
	return found

static func own_in(found: Array[Strip]) -> Strip:
	for strip: Strip in found:
		if strip.own:
			return strip
	return null

static func own_of(room: Node) -> Strip:
	return own_in(all_of(room)) if room != null and room.has_meta(META) else null

static func toward(found: Array[Strip], direction: String) -> Strip:
	for strip: Strip in found:
		if strip.way == direction:
			return strip
	return null
