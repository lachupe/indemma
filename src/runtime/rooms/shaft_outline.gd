class_name ShaftOutline
extends RefCounted
const LapSpy_shaft_outline = preload("res://tools/lap_spy.gd")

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
	LapSpy_shaft_outline.lap("shaft_outline:16")
	var made := ShaftOutline.new()
	LapSpy_shaft_outline.lap("shaft_outline:17")
	var frames: Dictionary = TileStore.of(catalogue).frames
	LapSpy_shaft_outline.lap("shaft_outline:18")
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(frames, str(frame)), "shafts")
	LapSpy_shaft_outline.lap("shaft_outline:19")
	for loop: Variant in TypedRead.arr(rows, str(storey)):
		LapSpy_shaft_outline.lap("shaft_outline:20")
		var line := PackedVector2Array()
		LapSpy_shaft_outline.lap("shaft_outline:21")
		for point: Array in loop as Array:
			LapSpy_shaft_outline.lap("shaft_outline:22")
			line.append(Vector2(float(point[0]), float(point[1])))
		LapSpy_shaft_outline.lap("shaft_outline:23")
		made.add(line)
	LapSpy_shaft_outline.lap("shaft_outline:24")
	return made

static func about(catalogue: MapCatalogue, frame: StringName, cells: Array[Vector2i]) -> ShaftOutline:
	LapSpy_shaft_outline.lap("shaft_outline:27")
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(TileStore.of(catalogue).frames, str(frame)), "shafts")
	LapSpy_shaft_outline.lap("shaft_outline:28")
	var storeys: Array[int] = []
	LapSpy_shaft_outline.lap("shaft_outline:29")
	for storey: String in rows:
		LapSpy_shaft_outline.lap("shaft_outline:30")
		storeys.append(int(storey))
	LapSpy_shaft_outline.lap("shaft_outline:31")
	storeys.sort()
	LapSpy_shaft_outline.lap("shaft_outline:32")
	for storey: int in storeys:
		LapSpy_shaft_outline.lap("shaft_outline:33")
		var made: ShaftOutline = of(catalogue, frame, storey)
		LapSpy_shaft_outline.lap("shaft_outline:34")
		if cells.all(made.holds):
			LapSpy_shaft_outline.lap("shaft_outline:35")
			return made
	LapSpy_shaft_outline.lap("shaft_outline:36")
	return ShaftOutline.new()

func holds(cell: Vector2i) -> bool:
	LapSpy_shaft_outline.lap("shaft_outline:39")
	return within(Vector2(cell) * Grid.SIZE)

func within(at: Vector2) -> bool:
	LapSpy_shaft_outline.lap("shaft_outline:42")
	var crossed: int = 0
	LapSpy_shaft_outline.lap("shaft_outline:43")
	for line: PackedVector2Array in loops:
		LapSpy_shaft_outline.lap("shaft_outline:44")
		crossed += 1 if Geometry2D.is_point_in_polygon(at, line) else 0
	LapSpy_shaft_outline.lap("shaft_outline:45")
	return crossed % 2 == 1

static func beside(catalogue: MapCatalogue, frame: StringName, cell: Vector3i, normal: Vector3) -> ShaftOutline:
	LapSpy_shaft_outline.lap("shaft_outline:48")
	var made: ShaftOutline = of(catalogue, frame, cell.z)
	LapSpy_shaft_outline.lap("shaft_outline:49")
	return made if made.holds(Vector2i(cell.x + roundi(normal.x), cell.y - roundi(normal.z))) else ShaftOutline.new()

func bent(column: Array[Vector3], at: Vector3, toward: Vector3, centre: Vector2) -> Array[Vector3]:
	LapSpy_shaft_outline.lap("shaft_outline:52")
	var found: Array[Vector3] = []
	LapSpy_shaft_outline.lap("shaft_outline:53")
	var line: Vector2 = centre + Vector2(at.x, at.z)
	LapSpy_shaft_outline.lap("shaft_outline:54")
	var out := Vector2(toward.x, toward.z)
	LapSpy_shaft_outline.lap("shaft_outline:55")
	var foot: Vector2 = onto(line, -out, 0.0)
	LapSpy_shaft_outline.lap("shaft_outline:56")
	var ahead: Vector2 = onto(line, -out, -1.0) - foot
	LapSpy_shaft_outline.lap("shaft_outline:57")
	for point: Vector3 in column:
		LapSpy_shaft_outline.lap("shaft_outline:58")
		var off := Vector2(point.x - at.x, point.z - at.z)
		LapSpy_shaft_outline.lap("shaft_outline:59")
		var stand: Vector2 = foot + ahead * off.dot(out) + ahead.orthogonal() * off.dot(out.orthogonal()) - centre
		LapSpy_shaft_outline.lap("shaft_outline:60")
		found.append(Vector3(stand.x, point.y, stand.y))
	LapSpy_shaft_outline.lap("shaft_outline:61")
	return found

func add(line: PackedVector2Array) -> void:
	LapSpy_shaft_outline.lap("shaft_outline:64")
	var box := Rect2(line[0], Vector2.ZERO)
	LapSpy_shaft_outline.lap("shaft_outline:65")
	for point: Vector2 in line:
		LapSpy_shaft_outline.lap("shaft_outline:66")
		box = box.expand(point)
	LapSpy_shaft_outline.lap("shaft_outline:67")
	loops.append(line)
	LapSpy_shaft_outline.lap("shaft_outline:68")
	bounds.append(box.grow(REACH))

func seek(at: Vector2) -> bool:
	LapSpy_shaft_outline.lap("shaft_outline:71")
	_far = INF
	LapSpy_shaft_outline.lap("shaft_outline:72")
	for k: int in range(loops.size()):
		LapSpy_shaft_outline.lap("shaft_outline:73")
		if not bounds[k].has_point(at):
			LapSpy_shaft_outline.lap("shaft_outline:74")
			continue
		LapSpy_shaft_outline.lap("shaft_outline:75")
		var line: PackedVector2Array = loops[k]
		LapSpy_shaft_outline.lap("shaft_outline:76")
		var count: int = line.size()
		LapSpy_shaft_outline.lap("shaft_outline:77")
		for i: int in range(count):
			LapSpy_shaft_outline.lap("shaft_outline:78")
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, line[i], line[(i + 1) % count])
			LapSpy_shaft_outline.lap("shaft_outline:79")
			var far: float = at.distance_to(near)
			LapSpy_shaft_outline.lap("shaft_outline:80")
			if far < _far:
				LapSpy_shaft_outline.lap("shaft_outline:81")
				_far = far
				LapSpy_shaft_outline.lap("shaft_outline:82")
				_spot = near
				LapSpy_shaft_outline.lap("shaft_outline:83")
				_away = (line[(i + SOFT) % count] - line[posmod(i - 1, count)]).normalized().orthogonal()
	LapSpy_shaft_outline.lap("shaft_outline:84")
	return _far <= REACH

func onto(at: Vector2, away: Vector2, back: float) -> Vector2:
	LapSpy_shaft_outline.lap("shaft_outline:87")
	return (_spot + _away * back) * MIRROR if seek(at * MIRROR) and _far <= MOVED else at + away * back

func inside(at: Vector2) -> float:
	LapSpy_shaft_outline.lap("shaft_outline:90")
	if not seek(at * MIRROR):
		LapSpy_shaft_outline.lap("shaft_outline:91")
		return REACH if loops.is_empty() or within(at * MIRROR) else -REACH
	LapSpy_shaft_outline.lap("shaft_outline:92")
	return _far if (at * MIRROR - _spot).dot(_away) <= 0.0 else -_far
