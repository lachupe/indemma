class_name OutsideGate

const PATH: String = "res://data/render/outside_gates.json"
const OPENED: String = "opened_sides"
const COMPOSED: String = "pieces"
const GATE_NAME: String = "gate_frame"
const ANY_FAMILY: String = "default"
const OVER_EDGE: float = 1.3
const STANDING: float = 0.6
const SLIVER: float = 0.05
const OUTWARD: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)]
const SHIFTS: Array[float] = [0.0, 1.0, -1.0, 2.0, -2.0]

static func of(map: MapCatalogue, space: StringName) -> int:
	if map == null or map.layout == null:
		return 0
	return found(map, space, CampOutside.row_of(map.layout.space(space)))

static func found(map: MapCatalogue, space: StringName, row: Dictionary) -> int:
	if TypedRead.text(row, "sides") != COMPOSED:
		return 0
	var mask: int = 0
	for way: Dictionary in map.layout.portals_of(space):
		var room: String = str(way.get("room", ""))
		var direction: String = str(way.get("dir", ""))
		var side: int = side_of_way(map, space, direction)
		if side >= 0 and KnownWays.secret_of(map, room, direction) and not DiscoveryPolicy.of(map).way_unknown(map, room, direction):
			mask |= 1 << side
	return mask

static func side_of_way(map: MapCatalogue, space: StringName, direction: String) -> int:
	var front: int = MapLayout.HORIZONTAL.find(str(map.layout.front_way(space).get("dir", "")))
	var side: int = MapLayout.HORIZONTAL.find(direction)
	return -1 if front < 0 or side < 0 else posmod(side - front, 4)

static func replaces(map: MapCatalogue, space: StringName, room: String, direction: String) -> bool:
	var side: int = side_of_way(map, space, direction)
	return side >= 0 and of(map, space) & (1 << side) != 0 and KnownWays.secret_of(map, room, direction)

static func opened(row: Dictionary, mask: int) -> Dictionary:
	var pieces: Array = TypedRead.arr(row, "pieces").duplicate()
	for side: int in range(4):
		if mask & (1 << side) != 0:
			open_side(pieces, side)
	var made: Dictionary = row.duplicate()
	made["pieces"] = pieces
	return made

static func open_side(pieces: Array, side: int) -> void:
	var along: int = side % 2
	var run: Array[Dictionary] = []
	var tallest: Dictionary = {}
	var low: float = INF
	var high: float = -INF
	for piece: Variant in pieces:
		var spec: Dictionary = TypedRead.dict_of(piece)
		if side_of(spec) != side:
			continue
		if TypedRead.text(spec, "piece").contains(GATE_NAME):
			return
		if not TypedRead.flag(spec, "edge"):
			continue
		run.append(spec)
		var middle: float = at_of(spec)[along]
		var half: float = size_of(spec).x * 0.5
		low = minf(low, middle - half)
		high = maxf(high, middle + half)
		if tallest.is_empty() or size_of(spec).y > size_of(tallest).y:
			tallest = spec
	if run.is_empty():
		return
	var table: Dictionary = TypedRead.dict_of(JsonFile.fixed(PATH))
	var family: Dictionary = TypedRead.dict(table, TypedRead.text(tallest, "piece"))
	if family.is_empty():
		family = TypedRead.dict(table, ANY_FAMILY)
	var frame: Vector3 = vector_of(TypedRead.arr(family, "size"))
	var size: Vector3 = frame * (maxf(frame.y, size_of(tallest).y * OVER_EDGE) / frame.y)
	var out: float = at_of(run[0])[1 - along]
	var centre: float = clear_spot(pieces, along, out, size, low, high)
	for spec: Dictionary in run:
		cut(pieces, spec, along, centre - size.x * 0.5, centre + size.x * 0.5)
	pieces.append(piece_at(TypedRead.text(family, "piece"), along, centre, out, 90.0 * along, size))
	var leaf: Dictionary = TypedRead.dict(family, "leaf")
	if not leaf.is_empty():
		pieces.append(piece_at(TypedRead.text(leaf, "piece"), along, centre + TypedRead.num(leaf, "along") * size.x,
			out - signf(out) * TypedRead.num(leaf, "inward") * size.x, float(posmod(270 - 90 * side, 360)),
			vector_of(TypedRead.arr(leaf, "size")) * size.x))

static func clear_spot(pieces: Array, along: int, out: float, size: Vector3, low: float, high: float) -> float:
	var middle: float = (low + high) * 0.5
	for shift: float in SHIFTS:
		var centre: float = middle + shift * size.x
		if centre - size.x * 0.5 < low or centre + size.x * 0.5 > high:
			continue
		var opening := Rect2()
		opening.position[along] = centre - size.x * 0.5
		opening.position[1 - along] = out - size.z * 0.5
		opening.size[along] = size.x
		opening.size[1 - along] = size.z
		if not pieces.any(func(piece: Variant) -> bool: return stands_in(TypedRead.dict_of(piece), opening)):
			return centre
	return middle

static func stands_in(spec: Dictionary, opening: Rect2) -> bool:
	var size: Vector3 = size_of(spec)
	if TypedRead.flag(spec, "edge") or size.y <= STANDING:
		return false
	var turn: float = deg_to_rad(TypedRead.num(spec, "turn"))
	var across := Vector2(size.x * absf(cos(turn)) + size.z * absf(sin(turn)), size.x * absf(sin(turn)) + size.z * absf(cos(turn)))
	return Rect2(at_of(spec) - across * 0.5, across).intersects(opening)

static func cut(pieces: Array, spec: Dictionary, along: int, from: float, to: float) -> void:
	var at: Vector2 = at_of(spec)
	var size: Vector3 = size_of(spec)
	var low: float = at[along] - size.x * 0.5
	var high: float = at[along] + size.x * 0.5
	if high <= from or low >= to:
		return
	var index: int = pieces.find(spec)
	pieces.remove_at(index)
	for left: Vector2 in [Vector2(low, minf(high, from)), Vector2(maxf(low, to), high)]:
		if left.y - left.x <= SLIVER:
			continue
		var part: Dictionary = spec.duplicate()
		var middle: Vector2 = at
		middle[along] = (left.x + left.y) * 0.5
		part["at"] = [middle.x, middle.y]
		part["size"] = [left.y - left.x, size.y, size.z]
		pieces.insert(index, part)
		index += 1

static func piece_at(piece: String, along: int, middle: float, out: float, turn: float, size: Vector3) -> Dictionary:
	var at := Vector2()
	at[along] = middle
	at[1 - along] = out
	return {"piece": piece, "at": [at.x, at.y], "turn": turn, "size": [size.x, size.y, size.z]}

static func side_of(spec: Dictionary) -> int:
	var at: Vector2 = at_of(spec)
	var best: int = 0
	for side: int in range(1, 4):
		if at.dot(OUTWARD[side]) > at.dot(OUTWARD[best]):
			best = side
	return best

static func at_of(spec: Dictionary) -> Vector2:
	var at: Array = TypedRead.arr(spec, "at")
	return Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]))

static func size_of(spec: Dictionary) -> Vector3:
	return vector_of(TypedRead.arr(spec, "size"))

static func vector_of(three: Array) -> Vector3:
	return Vector3(TypedRead.num_of(three[0]), TypedRead.num_of(three[1]), TypedRead.num_of(three[2]))
