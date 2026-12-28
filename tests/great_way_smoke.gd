# tier: fast
extends "res://tests/test_support.gd"


const _Place = preload("res://tools/great_way_stage/place.gd")
const _GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const EYE := 1.6
const STEP_LIMIT := 0.25
const FLOOR_REACH := 0.35
const CELL := 4.0
const LEDGE := 2.0
const SIGHT := 40.0
const BEYOND := 8.0
const CROSS_SPACING := 0.77
const CROSS_RAYS := 36
const STAND_LIMIT := 0.1
const LINE_GAP := 0.15
const STRETCH := Vector2(0.6, 1.6)

var failed: bool = false


class Soup extends RefCounted:
	var points := PackedVector3Array()
	var cells: Dictionary[Vector2i, PackedInt32Array] = {}

	func add(a: Vector3, b: Vector3, c: Vector3) -> void:
		var index := points.size()
		points.append(a)
		points.append(b)
		points.append(c)
		var low := a.min(b).min(c)
		var high := a.max(b).max(c)
		for i: int in range(floori(low.x / CELL), floori(high.x / CELL) + 1):
			for j: int in range(floori(low.z / CELL), floori(high.z / CELL) + 1):
				var seat := Vector2i(i, j)
				var held: PackedInt32Array = cells.get(seat, PackedInt32Array())
				held.append(index)
				cells[seat] = held

	func vertical(from: Vector3, direction: Vector3) -> PackedFloat32Array:
		var found := PackedFloat32Array()
		var held: PackedInt32Array = cells.get(Vector2i(floori(from.x / CELL), floori(from.z / CELL)), PackedInt32Array())
		for index: int in held:
			var met: Variant = Geometry3D.ray_intersects_triangle(from, direction, points[index], points[index + 1], points[index + 2])
			if met != null:
				var spot: Vector3 = met
				found.append(spot.y)
		return found


func run() -> void:
	var fork := _Place.read("fork")
	_check_place("fork slope", _Place.build(fork, {"right": "slope"}), {})
	_check_place("fork steps", _Place.build(fork, {"right": "steps"}), {"right": "steps"})
	_check_place("scary", _Place.build(_Place.read("scary"), {}), {})
	_check_place("bridge", _Place.build(_Place.read("bridge"), {}), {})
	print("great_way_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "ok"])
	end_test(1 if failed else 0)


func _check_place(label: String, built: _Place.Built, versions: Dictionary) -> void:
	var soup := Soup.new()
	for child: Node in built.root.get_children():
		var instance := child as MeshInstance3D
		if instance != null and instance.mesh is ArrayMesh:
			_pour(soup, instance.mesh as ArrayMesh, instance.transform)
	check(soup.points.size() / 3 == built.triangles(), "%s: %d triangles built, %d drawn" % [label, built.triangles(), soup.points.size() / 3])
	_check_stands(label, built, versions, soup)
	var eyes := PackedVector3Array()
	for way: _GreatWay.Way in built.ways.values():
		for i: int in range(0, way.line.size(), 5):
			eyes.append(way.line[i] + Vector3.UP * EYE)
	for entry: Variant in TypedRead.arr(built.data, "floors"):
		_stand_on(eyes, TypedRead.arr_of(entry))
	for entry: Variant in TypedRead.arr(built.data, "eyes"):
		eyes.append(built.point(TypedRead.arr_of(entry)))
	if built.data.has("span"):
		_check_span(label, built, soup, eyes)
	for name: String in built.ways:
		var way := built.ways[name]
		var tag := "%s %s" % [label, name]
		_check_floor(tag, way, soup)
		if way.style.closed() and way.style.floored:
			_check_courses(tag, way)
			_check_closed(tag, way)
		_check_facing(tag, way, eyes)
	for stone: _GreatWay.Sheet in [built.stone, built.paving, built.dressed]:
		_check_stone(label, stone, eyes)
	print("great_way_smoke: %s: %d triangles" % [label, built.triangles()])
	built.root.free()


func _check_span(label: String, built: _Place.Built, soup: Soup, eyes: PackedVector3Array) -> void:
	var span := TypedRead.dict(built.data, "span")
	var rift := TypedRead.dict(built.data, "rift")
	var half := TypedRead.num(span, "half", 7.5)
	var rise := TypedRead.num(span, "rise", 0.9)
	var from := -half - TypedRead.num(rift, "west_floor", 9.0) * 0.6
	var to := half + TypedRead.num(rift, "east_floor", 4.0) * 0.8
	var holes := PackedStringArray()
	var jumps := PackedStringArray()
	var rails := PackedStringArray()
	var lanes: Array[float] = [-0.45, 0.013, 0.47]
	for lane: float in lanes:
		var last := NAN
		for i: int in ceili((to - from) / LINE_GAP) + 1:
			var x := minf(to, from + LINE_GAP * i) + 0.003
			var expected := _GreatWay.span_top(x, half, rise)
			var spot := Vector3(x, expected, lane)
			var floor_y := -INF
			for y: float in soup.vertical(spot + Vector3.UP * FLOOR_REACH, Vector3.DOWN):
				if y >= expected - FLOOR_REACH:
					floor_y = maxf(floor_y, y)
			if floor_y == -INF:
				holes.append("at %s" % spot)
				last = NAN
				continue
			if not is_nan(last) and absf(floor_y - last) > STEP_LIMIT:
				jumps.append("at %s: %.3f" % [spot, floor_y - last])
			last = floor_y
			if not soup.vertical(Vector3(x, floor_y + 0.02, lane), Vector3.UP).is_empty():
				rails.append("at %s" % spot)
			eyes.append(Vector3(x, floor_y + EYE, lane))
	_none(holes, label + ": floor under the walked line")
	_none(jumps, label + ": no step too high on the walked line")
	_none(rails, label + ": nothing stands on or over the walked line")


func _stand_on(eyes: PackedVector3Array, rect: Array) -> void:
	var values: Array[float] = []
	values.assign(rect)
	for i: int in 5:
		for j: int in 13:
			eyes.append(Vector3(lerpf(values[0], values[1], i / 4.0), values[4] + EYE, -lerpf(values[2], values[3], j / 12.0)))


func _pour(soup: Soup, mesh: ArrayMesh, xform: Transform3D) -> void:
	for surface: int in mesh.get_surface_count():
		var faces := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var order := PackedInt32Array()
		if faces[Mesh.ARRAY_INDEX] != null:
			order = faces[Mesh.ARRAY_INDEX]
		if order.is_empty():
			for i: int in points.size():
				order.append(i)
		for i: int in range(0, order.size(), 3):
			soup.add(xform * points[order[i]], xform * points[order[i + 1]], xform * points[order[i + 2]])


func _check_floor(tag: String, way: _GreatWay.Way, soup: Soup) -> void:
	var holes := PackedStringArray()
	var jumps := PackedStringArray()
	var low_places := PackedStringArray()
	var least := INF
	var lanes: Array[float] = [0.013]
	if way.style.floored:
		lanes.append_array([-0.49, 0.51])
	for lane: float in lanes:
		var last := NAN
		for i: int in way.line.size():
			var s := clampf(way.line_along[i] + 0.003, 0.02, way.length - 0.02)
			var section := way.at(s)
			var spot := section.centre + section.side * lane * section.hw
			spot.y = way.floor_at(s)
			var floor_y := -INF
			for y: float in soup.vertical(spot + Vector3.UP * FLOOR_REACH, Vector3.DOWN):
				if y >= spot.y - FLOOR_REACH:
					floor_y = maxf(floor_y, y)
			if floor_y == -INF:
				holes.append("s %.2f lane %.1f at %s" % [s, lane, spot])
				last = NAN
				continue
			if not is_nan(last) and absf(floor_y - last) > STEP_LIMIT:
				jumps.append("s %.2f lane %.1f: %.3f" % [s, lane, floor_y - last])
			last = floor_y
			var from := Vector3(spot.x, floor_y + 0.3, spot.z)
			for y: float in soup.vertical(from, Vector3.UP):
				var clear := y - floor_y
				least = minf(least, clear)
				if clear < way.style.least_clear - 0.05:
					low_places.append("s %.2f lane %.1f: %.2f" % [s, lane, clear])
	_none(holes, tag + ": floor under the whole line")
	_none(jumps, tag + ": no step over %.2f" % STEP_LIMIT)
	_none(low_places, tag + ": clear height at least %.2f" % way.style.least_clear)
	print("great_way_smoke: %s: length %.1f m, least clear %s" % [tag, way.length, "open above" if least == INF else "%.2f m" % least])


func _check_courses(tag: String, way: _GreatWay.Way) -> void:
	var faces := GpuReadback.arrays(way.shell.mesh(null), 0)
	var spots: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var seats: PackedVector2Array = faces[Mesh.ARRAY_TEX_UV]
	var stretched := PackedStringArray()
	for i: int in range(0, spots.size() - 2, 3):
		var drawn := (spots[i + 1] - spots[i]).cross(spots[i + 2] - spots[i]).length()
		var laid := absf((seats[i + 1] - seats[i]).cross(seats[i + 2] - seats[i]))
		if drawn > 0.01 and (laid < drawn * STRETCH.x or laid > drawn * STRETCH.y):
			stretched.append("%v %.2f" % [spots[i], laid / drawn])
	_none(stretched, "%s: wall blocks stretched" % tag)


func _check_closed(tag: String, way: _GreatWay.Way) -> void:
	var points := PackedVector3Array()
	for sheet: _GreatWay.Sheet in [way.floor_sheet, way.shell, way.ends]:
		points.append_array(sheet.points)
	var open := PackedStringArray()
	var s := way.style.apron + 0.3
	while s < way.length - 0.3:
		var section := way.at(s)
		var from := section.centre
		from.y = way.floor_at(s) + EYE
		for i: int in CROSS_RAYS:
			var angle := TAU * (i + 0.37) / CROSS_RAYS
			var direction := section.side.normalized() * cos(angle) + Vector3.UP * sin(angle)
			if not _hit(points, from, direction):
				open.append("s %.2f at %d degrees from %s" % [s, roundi(rad_to_deg(angle)), from])
		s += CROSS_SPACING
	_none(open, tag + ": no opening in the walls, vault or floor")


func _hit(points: PackedVector3Array, from: Vector3, direction: Vector3) -> bool:
	for i: int in range(0, points.size(), 3):
		if Geometry3D.ray_intersects_triangle(from, direction, points[i], points[i + 1], points[i + 2]) != null:
			return true
	return false


func _check_facing(tag: String, way: _GreatWay.Way, eyes: PackedVector3Array) -> void:
	var wound := PackedStringArray()
	for sheet: _GreatWay.Sheet in way.sheets():
		for i: int in sheet.count():
			var a := sheet.points[i * 3]
			if (sheet.points[i * 3 + 2] - a).cross(sheet.points[i * 3 + 1] - a).dot(sheet.normals[i]) <= 0.0:
				wound.append("triangle at %s" % a)
	_none(wound, tag + ": winding agrees with the normal")
	var away := PackedStringArray()
	for i: int in way.shell.count():
		var middle := _middle(way.shell, i)
		var nearest := eyes[0]
		for point: Vector3 in way.line:
			if middle.distance_squared_to(point + Vector3.UP * EYE) < middle.distance_squared_to(nearest):
				nearest = point + Vector3.UP * EYE
		if way.shell.normals[i].dot(nearest - middle) <= 0.0:
			away.append("wall or vault at %s, normal %s" % [middle, way.shell.normals[i]])
	_none(away, tag + ": walls and vault face the walker")
	var down := PackedStringArray()
	var level := way.style.apron + 0.3
	while level < way.length - 0.3 and way.style.floored:
		var spot := way.at(level).centre
		spot.y = way.floor_at(level)
		for i: int in way.floor_sheet.count():
			var a := way.floor_sheet.points[i * 3]
			var b := way.floor_sheet.points[i * 3 + 1]
			var c := way.floor_sheet.points[i * 3 + 2]
			if absf(a.y - spot.y) > 1.0:
				continue
			var met: Variant = Geometry3D.ray_intersects_triangle(spot + Vector3.UP * FLOOR_REACH, Vector3.DOWN, a, b, c)
			if met == null:
				continue
			var hit: Vector3 = met
			if hit.y >= spot.y - FLOOR_REACH and way.floor_sheet.normals[i].y <= 0.0:
				down.append("floor at %s" % a)
		level += CROSS_SPACING * 3.0
	_none(down, tag + ": the walked floor faces up")


func _check_stands(label: String, built: _Place.Built, versions: Dictionary, soup: Soup) -> void:
	var off := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		if TypedRead.dict(picture, "versions") != versions:
			continue
		var stand := built.point(TypedRead.arr(picture, "stand"))
		var near := INF
		for level: float in soup.vertical(stand + Vector3.UP * EYE, Vector3.DOWN):
			near = minf(near, absf(level - stand.y))
		if near > STAND_LIMIT:
			off.append("%s by %.2f" % [TypedRead.text(picture, "name"), near])
	_none(off, label + ": the figure of every picture stands on the floor")


func _check_stone(label: String, stone: _GreatWay.Sheet, eyes: PackedVector3Array) -> void:
	var away := PackedStringArray()
	var lowest := INF
	var highest := -INF
	for eye: Vector3 in eyes:
		lowest = minf(lowest, eye.y)
		highest = maxf(highest, eye.y)
	for i: int in stone.count():
		var middle := _middle(stone, i)
		if middle.y < lowest - BEYOND or middle.y > highest + BEYOND or stone.normals[i].y > 0.9 and middle.y > LEDGE:
			continue
		var near := false
		var seen := false
		for eye: Vector3 in eyes:
			if eye.distance_squared_to(middle) < SIGHT * SIGHT:
				near = true
				if stone.normals[i].dot(eye - middle) > 0.0:
					seen = true
					break
		if near and not seen:
			away.append("at %s, normal %s" % [middle, stone.normals[i]])
	_none(away, label + ": the place's own stone faces a walker")


func _middle(sheet: _GreatWay.Sheet, i: int) -> Vector3:
	return (sheet.points[i * 3] + sheet.points[i * 3 + 1] + sheet.points[i * 3 + 2]) / 3.0


func _none(found: PackedStringArray, message: String) -> void:
	check(found.is_empty(), "%s: %d, first: %s" % [message, found.size(), "; ".join(found.slice(0, 4))])
