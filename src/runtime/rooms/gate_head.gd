extends RefCounted

const CLEAR_OF_PLANE: float = 0.1
const SLIVER: float = 0.01

static func holes(view: MapRoomView, catalogue: MapCatalogue, turn: int, scale: float) -> Array:
	var made: Array = []
	var ways: BakedEdges = BakedEdges.of(catalogue)
	if ways == null:
		return made
	for side: int in range(Grid.SIDES.size()):
		var edge: EdgeWay = ways.record_at(view.id, side)
		if edge == null:
			continue
		var doorway := TypedRead.dict(edge.kit_facts, "doorway")
		var opening := TypedRead.dict(doorway, "opening")
		var height := TypedRead.num(opening, "height")
		if TypedRead.text(doorway, "piece") != "gate" or height <= WallPieces.HEIGHT:
			continue
		var at := window_at(WayRecords.side_row(catalogue, view.id, Grid.SIDES[side]), view.id)
		made.append(hole(side, turn, at, TypedRead.num(opening, "width"), height, scale))
	return made

static func window_at(row: Dictionary, id: String) -> Vector2:
	for face: Variant in TypedRead.dict(row, "faces").values():
		var held := TypedRead.dict_of(face)
		var at := TypedRead.arr(TypedRead.dict(held, "window"), "at")
		if TypedRead.text(held, "room") == id and at.size() == 2:
			return Vector2(TypedRead.num_of(at[0]), -TypedRead.num_of(at[1]))
	return Vector2.ZERO

static func hole(side: int, turn: int, at: Vector2, width: float, height: float, scale: float = 1.0) -> Array:
	var normals: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var normal := normals[side]
	var axis := Vector3(absf(normal.z), 0.0, absf(normal.x))
	var centre := normal * Grid.SIZE * 0.5 + axis * Vector3(at.x, 0.0, at.y).dot(axis)
	return [Basis(Vector3.UP, -turn * PI / 2.0) * centre, width * 0.5, height / scale]

static func panels(gates: Array, from: Vector3, to: Vector3, normal: Vector3, bottom: float, top: float) -> Array:
	var run := to - from
	var length := run.length()
	var unit := run / length
	for gate: Array in gates:
		var off: Vector3 = (gate[0] as Vector3) - from
		var half: float = gate[1]
		var head: float = gate[2]
		var low := clampf(off.dot(unit) - half, 0.0, length)
		var high := clampf(off.dot(unit) + half, 0.0, length)
		if absf(off.dot(normal)) > CLEAR_OF_PLANE or bottom >= head or high - low < SLIVER:
			continue
		var made: Array = []
		if low > SLIVER:
			made.append([from, from + unit * low, bottom, top])
		if length - high > SLIVER:
			made.append([from + unit * high, to, bottom, top])
		if head < top:
			made.append([from + unit * low, from + unit * high, head, top])
		return made
	return [[from, to, bottom, top]]
