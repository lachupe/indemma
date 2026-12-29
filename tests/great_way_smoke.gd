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
const BODY := 0.4
const LANE := 0.013
const BODY_HIGH := 1.9
const GUARD_HIGH := 0.6
const GUARD_MOST := 1.2
const CUT_CLEAR := 8.0
const ARCH_FOOT := 0.6
const LINE_LIMIT := 0.025
const LANE_LOW := 0.05
const LANE_SHARE := 0.55
const CUT_LIMIT := 0.001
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
	_check_place("fork", _Place.build(fork))
	_check_place("scary", _Place.build(_Place.read("scary")))
	_check_place("bridge", _Place.build(_Place.read("bridge")))
	print("great_way_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "ok"])
	end_test(1 if failed else 0)


func _check_place(label: String, built: _Place.Built) -> void:
	var soup := Soup.new()
	for child: Node in built.root.get_children():
		var instance := child as MeshInstance3D
		if instance != null and instance.mesh is ArrayMesh:
			_pour(soup, instance.mesh as ArrayMesh, instance.transform)
	check(soup.points.size() / 3 == built.triangles(), "%s: %d triangles built, %d drawn" % [label, built.triangles(), soup.points.size() / 3])
	_check_stands(label, built, soup)
	_check_stops(label, built, soup)
	_check_lamps(label, built)
	_check_walks(label, built, soup)
	_check_cutaways(label, built)
	_check_cheeks(label, built)
	_check_lanes(label, built)
	_check_guardians(label, built)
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
		_check_square(tag, way)
		_check_drawn_line(tag, way, soup)
		if way.style.floored and way.style.apron > 0.0:
			_check_guarded(tag, way, soup)
		if way.style.closed() and way.style.floored:
			_check_courses(tag, way)
			_check_closed(tag, way)
		_check_facing(tag, way, eyes)
	for stone: _GreatWay.Sheet in [built.stone, built.paving, built.dressed, built.arches]:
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


func _check_stands(label: String, built: _Place.Built, soup: Soup) -> void:
	var off := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		var stand := built.point(TypedRead.arr(picture, "stand"))
		var near := INF
		for level: float in soup.vertical(stand + Vector3.UP * EYE, Vector3.DOWN):
			near = minf(near, absf(level - stand.y))
		if near > STAND_LIMIT:
			off.append("%s by %.2f" % [TypedRead.text(picture, "name"), near])
	_none(off, label + ": the figure of every picture stands on the floor")


func _check_stops(label: String, built: _Place.Built, soup: Soup) -> void:
	var off := PackedStringArray()
	var stops: Dictionary[int, Vector3] = {}
	for entry: Variant in TypedRead.arr(built.data, "stops"):
		var stop := TypedRead.dict_of(entry)
		var room := TypedRead.int_of(stop, "room")
		var way := built.ways[TypedRead.text(stop, "road")]
		var s := TypedRead.num(stop, "along")
		var spot := built.point(TypedRead.arr(stop, "at"))
		stops[room] = spot
		var centre := way.at(s).centre
		if Vector2(centre.x - spot.x, centre.z - spot.z).length() > 0.02 or absf(way.floor_at(s) - spot.y) > 0.01:
			off.append("%d: road at %v height %.2f, room at %v" % [room, centre, way.floor_at(s), spot])
		var level := TypedRead.num(stop, "level", 0.0)
		for i: int in 21:
			var beside := s + lerpf(-level, level, i / 20.0)
			if absf(way.floor_at(beside) - spot.y) > 0.01:
				off.append("%d: %.2f along is at %.2f" % [room, beside, way.floor_at(beside)])
			var here := way.at(clampf(beside + 0.003, 0.02, way.length - 0.02))
			for lane: float in [-0.7, LANE, 0.7]:
				var seat := here.centre + here.side * lane * here.hw
				seat.y = spot.y
				if absf(_floor_under(soup, seat + Vector3.UP * FLOOR_REACH) - spot.y) > STAND_LIMIT:
					off.append("%d: no level floor at %v" % [room, seat])
	_none(off, label + ": every stop lies level at its room's own height")
	var strayed := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		if not picture.has("stop"):
			continue
		var room := TypedRead.int_of(picture, "stop")
		var stand := built.point(TypedRead.arr(picture, "stand"))
		if not stops.has(room) or stops[room].distance_to(stand) > STAND_LIMIT or TypedRead.text(picture, "kind") != "game":
			strayed.append(TypedRead.text(picture, "name"))
	_none(strayed, label + ": every stop's picture is the game camera at that stop")


func _floor_under(soup: Soup, from: Vector3) -> float:
	var found := -INF
	for y: float in soup.vertical(from, Vector3.DOWN):
		found = maxf(found, y)
	return found


func _check_lamps(label: String, built: _Place.Built) -> void:
	var bad := PackedStringArray()
	var held: Array[Dictionary] = []
	for entry: Variant in TypedRead.arr(built.data, "lamps"):
		var lamp := TypedRead.dict_of(entry)
		if lamp.has("road"):
			var along := TypedRead.num(lamp, "along")
			if along < 0.0 or along > built.ways[TypedRead.text(lamp, "road")].length:
				bad.append("outside its road: %s" % lamp)
		if lamp in held:
			bad.append("twice: %s" % lamp)
		held.append(lamp)
	_none(bad, label + ": every lamp has its own place on its road")


func _check_cutaways(label: String, built: _Place.Built) -> void:
	var bad := PackedStringArray()
	var pose: Vector2 = CameraController.PRESETS[CameraController.HIGH_VIEW]
	var away := pose.y / (2.0 * tan(deg_to_rad(20.0)))
	for entry: Variant in TypedRead.arr(built.data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		if not picture.has("stop"):
			continue
		var stand := built.point(TypedRead.arr(picture, "stand"))
		var ahead := built.point(TypedRead.arr(picture, "look")) - stand
		ahead.y = 0.0
		var eye := stand + OrbitRig.FOLLOW_OFFSET - ahead.normalized() * away * cos(pose.x) + Vector3.UP * away * sin(pose.x)
		var road := _Place.stop_road(built.data, TypedRead.int_of(picture, "stop"))
		var cut := _Place.cutaway(built, road, stand, eye)
		var tag := TypedRead.text(picture, "name")
		if cut.solids.is_empty() or not cut.ways.has(road):
			bad.append("%s: nothing cut" % tag)
			cut.root.free()
			continue
		var blocks := Soup.new()
		for held: PackedVector3Array in cut.solids:
			for i: int in 4:
				if held[i + 4].y <= held[i].y:
					bad.append("%s: a stone without height at %v" % [tag, held[i]])
			blocks.add(held[4], held[5], held[6])
			blocks.add(held[4], held[6], held[7])
			for i: int in 4:
				var j := (i + 1) % 4
				blocks.add(held[i], held[j], held[j + 4])
				blocks.add(held[i], held[j + 4], held[i + 4])
		for i: int in range(0, cut.ways[road].line.size(), 5):
			var spot := cut.ways[road].line[i]
			if spot.distance_to(stand) < CUT_CLEAR and _blocked(blocks.points, eye, spot + Vector3.UP * 0.2):
				bad.append("%s: stone hides the road at %v" % [tag, spot])
		cut.root.free()
	_none(bad, label + ": every cutaway is solid stone and leaves its own road in sight")


func _check_cheeks(label: String, built: _Place.Built) -> void:
	var bad := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "cheeks"):
		var cheek := TypedRead.dict_of(entry)
		var way := built.ways[TypedRead.text(cheek, "road")]
		var from := TypedRead.num(cheek, "from")
		var to := TypedRead.num(cheek, "to")
		if from < 0.0 or to > way.length or from >= to:
			bad.append("outside its road: %s" % cheek)
		if not cheek.has("level") and absf(way.floor_at(to) - way.floor_at(from)) < STEP_LIMIT:
			bad.append("steps beside a level road: %s" % cheek)
	for name: String in built.ways:
		var style := built.ways[name].style
		if style.fissure.y > 0.0 and (not style.fissure.x in built.ways[name].knots or not style.fissure.y in built.ways[name].knots):
			bad.append("%s: the fissure does not begin and end at a station" % name)
	_none(bad, label + ": stepped copings follow a climb or a fall, a fissure its stations")


func _check_lanes(label: String, built: _Place.Built) -> void:
	var bad := PackedStringArray()
	for solid: PackedVector3Array in built.solids:
		var low := INF
		var high := -INF
		var ring := PackedVector2Array()
		for spot: Vector3 in solid:
			low = minf(low, spot.y)
			high = maxf(high, spot.y)
			ring.append(Vector2(spot.x, spot.z))
		var hull := Geometry2D.convex_hull(ring)
		hull.remove_at(hull.size() - 1)
		for name: String in built.ways:
			var way := built.ways[name]
			if not way.style.floored:
				continue
			for i: int in range(0, way.line.size(), 3):
				var here := way.line[i]
				if high < here.y + LANE_LOW or low > here.y + BODY_HIGH:
					continue
				var section := way.at(way.line_along[i])
				var side := section.side * section.hw * LANE_SHARE
				if _crosses(hull, here - side, here + side):
					bad.append("%s s %.1f by a stone at %v" % [name, way.line_along[i], solid[0]])
					break
	_none(bad, label + ": no carved stone stands in the middle of a road")


func _check_guardians(label: String, built: _Place.Built) -> void:
	var bad := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "guardians"):
		var guardian := TypedRead.dict_of(entry)
		var parts := TypedRead.arr(guardian, "lost").duplicate()
		for piece: Variant in TypedRead.arr(guardian, "pieces"):
			parts.append_array(TypedRead.arr(TypedRead.dict_of(piece), "parts"))
		var shares: Array[Array] = []
		for part: Variant in parts:
			var planes := _Place.Figure.planes_of(TypedRead.arr_of(part))
			shares.append(planes)
			var held := built.figure.part(planes)
			if held.points.is_empty() or not planes.is_empty() and not held.fresh.has(1):
				bad.append("no broken face: %s" % part)
			for plane: Plane in planes:
				for point: Vector3 in held.points:
					if plane.distance_to(point) > CUT_LIMIT:
						bad.append("stone past its break at %v: %s" % [point, part])
						break
		for point: Vector3 in built.figure.whole.points:
			var inside := 0
			var near := false
			for share: Array in shares:
				var most := -INF
				for plane: Plane in share:
					most = maxf(most, plane.distance_to(point))
				near = near or absf(most) < CUT_LIMIT
				inside += 1 if most <= 0.0 else 0
			if inside != 1 and not near:
				bad.append("stone at %v belongs to %d pieces" % [point, inside])
	_none(bad, label + ": every guardian's pieces and lost stone make up the whole figure once and show raw stone at the break")


func _crosses(hull: PackedVector2Array, from: Vector3, to: Vector3) -> bool:
	return not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(from.x, from.z), Vector2(to.x, to.z)]), hull).is_empty()


func _blocked(points: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i: int in range(0, points.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, points[i], points[i + 1], points[i + 2]) != null:
			return true
	return false


func _check_walks(label: String, built: _Place.Built, soup: Soup) -> void:
	var bad := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "walks"):
		var route := PackedVector3Array()
		for spot: Variant in TypedRead.arr_of(entry):
			route.append(built.way_of(TypedRead.arr_of(spot)))
		for lane: float in [-BODY, LANE, BODY]:
			var last := 0.0
			for i: int in route.size() - 1:
				var ahead := (route[i + 1] - route[i]).normalized()
				var aside := ahead.cross(Vector3.UP) * lane
				var parts := ceili(route[i].distance_to(route[i + 1]) / LINE_GAP)
				for j: int in parts:
					var spot := route[i].lerp(route[i + 1], (j + 0.02) / parts) + aside
					var level := _floor_under(soup, Vector3(spot.x, last + FLOOR_REACH, spot.z))
					if absf(level - last) > STEP_LIMIT:
						bad.append("at %v from %.2f to %.2f" % [spot, last, level])
						continue
					last = level
					for y: float in soup.vertical(Vector3(spot.x, level + 0.02, spot.z), Vector3.UP):
						if y < level + BODY_HIGH:
							bad.append("at %v blocked at %.2f over the floor" % [spot, y - level])
	_none(bad, label + ": the crossing walks have floor and room for a body")


func _check_square(tag: String, way: _GreatWay.Way) -> void:
	var skewed := PackedStringArray()
	for stations: PackedFloat32Array in [way.rib_stations, way.grip_stations]:
		for s: float in stations:
			var run := way.at(s + 0.05).centre - way.at(s - 0.05).centre
			run.y = 0.0
			if absf(way.at(s).side.normalized().dot(run.normalized())) > 0.02:
				skewed.append("s %.2f" % s)
	_none(skewed, tag + ": ribs and grips stand square to the walk")


func _check_drawn_line(tag: String, way: _GreatWay.Way, soup: Soup) -> void:
	if not way.style.floored or way.style.stepped:
		return
	var off := PackedStringArray()
	for i: int in range(1, way.line.size() - 1):
		if absf(way.line[i - 1].y + way.line[i + 1].y - 2.0 * way.line[i].y) > 0.01:
			continue
		var section := way.at(way.line_along[i])
		var level := _floor_under(soup, way.line[i] + section.side * LANE + Vector3.UP * FLOOR_REACH)
		for lane: float in [-0.49, 0.51]:
			var beside := way.line[i] + section.side * lane * section.hw + section.ahead() * 0.0001
			beside.y += way.wear_at(way.line_along[i]) * (1.0 - exp(-lane * lane * 6.0))
			if absf(_floor_under(soup, beside + Vector3.UP * FLOOR_REACH) - beside.y) > LINE_LIMIT:
				off.append("s %.2f lane %.2f" % [way.line_along[i], lane])
		if absf(level - way.line[i].y) > LINE_LIMIT:
			off.append("s %.2f: line %.3f, drawn %.3f" % [way.line_along[i], way.line[i].y, level])
	_none(off, tag + ": the walked line lies on the drawn floor")


func _check_guarded(tag: String, way: _GreatWay.Way, soup: Soup) -> void:
	var open := PackedStringArray()
	var s := 0.05
	while s < way.style.apron - ARCH_FOOT:
		var section := way.at(s)
		var level := way.floor_at(s)
		if absf(level - way.style.apron_level) > STEP_LIMIT:
			var high := maxf(level, way.style.apron_level)
			for hand: float in [-1.0, 1.0]:
				var edge := section.centre + section.side * hand * (section.hw + 0.22)
				edge.y = high + GUARD_HIGH * 0.5
				var lowest := INF
				for y: float in soup.vertical(edge, Vector3.UP):
					lowest = minf(lowest, y)
				if lowest - high < GUARD_HIGH - 0.05 or lowest - high > GUARD_MOST:
					open.append("s %.2f hand %d" % [s, int(hand)])
		s += 0.1
	_none(open, tag + ": every open drop beside the road has a rail")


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
