class_name ShaftOutline
extends RefCounted

const REACH: float = 9.5
const MOVED: float = 5.0
const SOFT: int = 2
const MIRROR := Vector2(1.0, -1.0)

var loops: Array[PackedVector2Array] = []
var bounds: Array[Rect2] = []
var _spot := Vector2.ZERO
var _away := Vector2.ZERO
var _far: float = INF

static func of(catalogue: MapCatalogue, frame: StringName, storey: int) -> ShaftOutline:
	var made := ShaftOutline.new()
	var frames: Dictionary = TileStore.of(catalogue).frames
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(frames, str(frame)), "shafts")
	for loop: Variant in TypedRead.arr(rows, str(storey)):
		var line := PackedVector2Array()
		for point: Array in loop as Array:
			line.append(Vector2(float(point[0]), float(point[1])))
		made.add(line)
	return made

static func about(catalogue: MapCatalogue, frame: StringName, cells: Array[Vector2i]) -> ShaftOutline:
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(TileStore.of(catalogue).frames, str(frame)), "shafts")
	var storeys: Array[int] = []
	for storey: String in rows:
		storeys.append(int(storey))
	storeys.sort()
	for storey: int in storeys:
		var made: ShaftOutline = of(catalogue, frame, storey)
		if cells.all(made.holds):
			return made
	return ShaftOutline.new()

func holds(cell: Vector2i) -> bool:
	return within(Vector2(cell) * Grid.SIZE)

func within(at: Vector2) -> bool:
	var crossed: int = 0
	for line: PackedVector2Array in loops:
		crossed += 1 if Geometry2D.is_point_in_polygon(at, line) else 0
	return crossed % 2 == 1

static func beside(catalogue: MapCatalogue, frame: StringName, cell: Vector3i, normal: Vector3) -> ShaftOutline:
	var made: ShaftOutline = of(catalogue, frame, cell.z)
	return made if made.holds(Vector2i(cell.x + roundi(normal.x), cell.y - roundi(normal.z))) else ShaftOutline.new()

func bent(column: Array[Vector3], at: Vector3, toward: Vector3, centre: Vector2) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var line: Vector2 = centre + Vector2(at.x, at.z)
	var out := Vector2(toward.x, toward.z)
	var foot: Vector2 = onto(line, -out, 0.0)
	var ahead: Vector2 = onto(line, -out, -1.0) - foot
	for point: Vector3 in column:
		var off := Vector2(point.x - at.x, point.z - at.z)
		var stand: Vector2 = foot + ahead * off.dot(out) + ahead.orthogonal() * off.dot(out.orthogonal()) - centre
		found.append(Vector3(stand.x, point.y, stand.y))
	return found

func add(line: PackedVector2Array) -> void:
	var box := Rect2(line[0], Vector2.ZERO)
	for point: Vector2 in line:
		box = box.expand(point)
	loops.append(line)
	bounds.append(box.grow(REACH))

func seek(at: Vector2) -> bool:
	_far = INF
	for k: int in range(loops.size()):
		if not bounds[k].has_point(at):
			continue
		var line: PackedVector2Array = loops[k]
		var count: int = line.size()
		for i: int in range(count):
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, line[i], line[(i + 1) % count])
			var far: float = at.distance_to(near)
			if far < _far:
				_far = far
				_spot = near
				_away = (line[(i + SOFT) % count] - line[posmod(i - 1, count)]).normalized().orthogonal()
	return _far <= REACH

func onto(at: Vector2, away: Vector2, back: float) -> Vector2:
	return (_spot + _away * back) * MIRROR if seek(at * MIRROR) and _far <= MOVED else at + away * back

func inside(at: Vector2) -> float:
	if not seek(at * MIRROR):
		return REACH if loops.is_empty() or within(at * MIRROR) else -REACH
	return _far if (at * MIRROR - _spot).dot(_away) <= 0.0 else -_far
