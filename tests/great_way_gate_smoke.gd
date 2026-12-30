# tier: fast
extends "res://tests/test_support.gd"


const _Place = preload("res://tools/great_way_stage/place.gd")
const _Gate = preload("res://tools/great_way_stage/gate_place.gd")
const STOPS: Array[Vector3] = [Vector3(-16.0, 0.0, 0.0), Vector3(16.0, 4.6, 0.0), Vector3(40.0, 9.2, 0.0)]
const STEP_LIMIT := 0.2101
const BODY := 0.4
const BODY_HIGH := 2.6
const LINE_GAP := 0.1
const FLOOR_REACH := 0.35
const CELL := 4.0
const TREAD := 0.6
const RISE := 0.2
const FLIGHT_STEPS := 23
const SECOND_FLIGHT := 18.2
const HALF_STEPS := 30.0
const WEAR := 0.03
const VIEW_SIZE := 21.0
const VIEW_FOV := 40.0
const PITCH := 0.8
const BLACK := 0.005
const LIT := 0.02
const AIM_TRIANGLES := 60000
const HALF_LANE := 5.0
const HALF_SOUTH_LINE := 2.0
const HALF_MOUTH := 2.4
const PIER_ALONG: Array[float] = [-24.0, -8.0]
const PIER_OFF := 10.0
const GROOVE_OFF := 0.7524
const GROOVE_IN := 1.27
const FOOT_TOP := 2.85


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

	func top(from: Vector3) -> float:
		var found := -INF
		for y: float in vertical(from, Vector3.DOWN):
			found = maxf(found, y)
		return found

	func blocked(from: Vector3, to: Vector3) -> bool:
		for i: int in range(0, points.size(), 3):
			var front := (points[i + 2] - points[i]).cross(points[i + 1] - points[i])
			if front.dot(from - points[i]) > 0.0 and Geometry3D.segment_intersects_triangle(from, to, points[i], points[i + 1], points[i + 2]) != null:
				return true
		return false


func run() -> void:
	var data := _Place.read("gate")
	var built := _Gate.build(data, 34356)
	var soup := Soup.new()
	var cut := Soup.new()
	for child: Node in built.root.get_children():
		var instance := child as MeshInstance3D
		if instance != null:
			_pour(soup, instance.mesh as ArrayMesh, instance.transform)
			if instance.name != &"lintel":
				_pour(cut, instance.mesh as ArrayMesh, instance.transform)
	check(soup.points.size() / 3 == built.triangles(), "%d triangles built, %d drawn" % [built.triangles(), soup.points.size() / 3])
	_check_stops(soup)
	var floors := Soup.new()
	var laid := built.root.get_node(^"floors") as MeshInstance3D
	_pour(floors, laid.mesh as ArrayMesh, laid.transform)
	var cheeks := built.root.get_node(^"cheeks") as MeshInstance3D
	_pour(floors, cheeks.mesh as ArrayMesh, cheeks.transform)
	_check_steps(floors)
	_check_clear(built)
	_check_walks(soup)
	_check_grooves(soup)
	_check_mouth(soup)
	_check_lintel(built)
	_check_lanes(data)
	_check_carrier(data, 34355, ^"plaza", STOPS[2].x)
	_check_carrier(data, 34357, ^"floors", STOPS[0].x)
	_check_return(data)
	_check_pictures(built, soup, cut)
	_check_dark(built, "stair", 0.06, 27.0)
	_check_seen(data, 34357, "hall", -32.0, 11.0, Vector2(1.0, 5.0))
	_check_seen(data, 34355, "plaza", 10.0, 64.0, Vector2(16.0, 31.0))
	print("great_way_gate_smoke: %d triangles, aim under %d" % [built.triangles(), AIM_TRIANGLES])
	print("great_way_gate_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "ok"])
	built.root.free()
	end_test(1 if failed else 0)


func _away() -> float:
	return VIEW_SIZE / (2.0 * tan(deg_to_rad(VIEW_FOV) * 0.5))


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


func _check_stops(soup: Soup) -> void:
	for stop: Vector3 in STOPS:
		var level := soup.top(stop + Vector3(0.013, FLOOR_REACH, 0.011))
		check(absf(level - stop.y) <= WEAR, "stop %v: floor at %.3f" % [stop, level])


func _check_steps(soup: Soup) -> void:
	var off := PackedStringArray()
	var narrow := PackedStringArray()
	for flight: int in 2:
		for k: int in FLIGHT_STEPS:
			var x := (0.0 if flight == 0 else SECOND_FLIGHT) + TREAD * (k + 0.5)
			var height := RISE * (flight * FLIGHT_STEPS + k + 1)
			for n: float in [-29.9, -12.0, 0.0, 12.0, 29.9]:
				var level := soup.top(Vector3(x, height + FLOOR_REACH, n + 0.011))
				if absf(level - height) > WEAR:
					off.append("x %.2f n %.1f: %.3f, not %.2f" % [x, n, level, height])
			for n: float in [-HALF_STEPS - 0.1, HALF_STEPS + 0.1]:
				if soup.top(Vector3(x, height + 2.0, n)) - height < RISE:
					narrow.append("x %.2f n %.1f" % [x, n])
	_none(off, "46 steps of 0.2 rise and 0.6 tread")
	_none(narrow, "steps 60 wide between cheeks")


func _check_clear(built: _Place.Built) -> void:
	var loose := PackedStringArray()
	for piece: String in ["things", "bones", "trees", "statue", "stump", "fallen"]:
		var instance := built.root.get_node_or_null(NodePath(piece)) as MeshInstance3D
		if instance == null:
			loose.append("no " + piece)
			continue
		var soup := Soup.new()
		_pour(soup, instance.mesh as ArrayMesh, instance.transform)
		var line_half := HALF_MOUTH if piece in ["things", "bones", "trees"] else HALF_SOUTH_LINE
		for spot: Vector3 in soup.points:
			if absf(spot.z) < HALF_LANE or (spot.z > 0.0 and absf(spot.x - STOPS[2].x) < line_half):
				loose.append("%s at %v" % [piece, spot])
	_none(loose, "no rubble, bones or statue in the 10 wide lane or on the plaza line south")


func _check_walks(soup: Soup) -> void:
	var walks: Array[PackedVector3Array] = [
		PackedVector3Array([Vector3(-31.0, 0.0, 0.0), Vector3(63.0, 9.2, 0.0)]),
		PackedVector3Array([Vector3(63.0, 9.2, 0.0), Vector3(-31.0, 0.0, 0.0)]),
		PackedVector3Array([Vector3(40.0, 9.2, 0.0), Vector3(40.0, 9.2, 39.5)]),
		PackedVector3Array([Vector3(-16.0, 0.0, 24.0), Vector3(-16.0, 0.0, 39.5)])]
	var bad := PackedStringArray()
	for route: PackedVector3Array in walks:
		var ahead := Vector3(route[1].x - route[0].x, 0.0, route[1].z - route[0].z)
		var long := ahead.length()
		ahead /= long
		for lane: float in [-BODY, 0.013, BODY]:
			var last := route[0].y
			for i: int in ceili(long / LINE_GAP) + 1:
				var spot := route[0] + ahead * minf(long, LINE_GAP * i + 0.003) + ahead.cross(Vector3.UP) * lane
				var level := soup.top(Vector3(spot.x, last + FLOOR_REACH, spot.z))
				if absf(level - last) > STEP_LIMIT:
					bad.append("at %v from %.3f to %.3f" % [spot, last, level])
					continue
				last = level
				for y: float in soup.vertical(Vector3(spot.x, level + 0.03, spot.z), Vector3.UP):
					if y < level + BODY_HIGH:
						bad.append("at %v blocked %.2f over the floor" % [spot, y - level])
			if absf(last - route[1].y) > WEAR:
				bad.append("ends at %.3f, not %.3f" % [last, route[1].y])
	_none(bad, "the axis both ways, the plaza south line through its mouth and the throat walk with no step over 0.21 and no gap")


func _check_grooves(soup: Soup) -> void:
	var open := PackedStringArray()
	for x: float in PIER_ALONG:
		for n: float in [-PIER_OFF, PIER_OFF]:
			for along: float in [-GROOVE_OFF, GROOVE_OFF]:
				for hand: float in [-1.0, 1.0]:
					for spot: Vector3 in [Vector3(x + GROOVE_IN * hand, FOOT_TOP + 1.0, n + along), Vector3(x + along, FOOT_TOP + 1.0, n + GROOVE_IN * hand)]:
						var level := soup.top(spot)
						if absf(level - FOOT_TOP) > WEAR:
							open.append("%v falls to %.2f" % [spot, level])
	_none(open, "every groove of the four piers ends on a closed foot")


func _check_mouth(soup: Soup) -> void:
	var shut := PackedStringArray()
	for x: float in [-2.8, 0.0, 2.8]:
		for high: float in [0.4, 1.8, 6.5]:
			var from := STOPS[2] + Vector3(x, high, 24.0)
			var to := STOPS[2] + Vector3(x, high, 39.5)
			if soup.blocked(from, to) or soup.blocked(to, from):
				shut.append("x %.1f height %.1f" % [x, high])
	_none(shut, "the plaza's south mouth is open 6 wide between its load piers")
	var flush := PackedStringArray()
	for x: float in [-1.7, 1.7]:
		for z: float in [7.3, 18.1, 30.7]:
			var level := soup.top(STOPS[2] + Vector3(x, FLOOR_REACH, z))
			if level < STOPS[2].y + 0.006 or level > STOPS[2].y + 0.0101:
				flush.append("x %.1f z %.1f: %.3f" % [x, z, level])
	_none(flush, "the dark courses are laid, flush in the plaza")


func _check_lanes(data: Dictionary) -> void:
	var lanes := TypedRead.arr(TypedRead.dict(data, "age"), "lanes")
	var half := TypedRead.num(TypedRead.dict(data, "bounds"), "half")
	var west := TypedRead.num(TypedRead.dict(data, "bounds"), "west")
	var blind := PackedStringArray()
	for i: int in lanes.size():
		var lane := TypedRead.arr_of(lanes[i])
		for k: int in [0, 2]:
			var spot := Vector2(TypedRead.num_of(lane[k]), TypedRead.num_of(lane[k + 1]))
			var goes := spot.x < west + 1.5 and absf(spot.y) < 1.0
			for name: String in ["throat", "mouth"]:
				var door := TypedRead.dict(data, name)
				goes = goes or (spot.y < -half and absf(spot.x - TypedRead.num(door, "x")) < TypedRead.num(door, "width") * 0.5)
			for j: int in lanes.size():
				var other := TypedRead.arr_of(lanes[j])
				var near := Geometry2D.get_closest_point_to_segment(spot, Vector2(TypedRead.num_of(other[0]), TypedRead.num_of(other[1])),
					Vector2(TypedRead.num_of(other[2]), TypedRead.num_of(other[3])))
				goes = goes or (j != i and near.distance_to(spot) < 0.1)
			if not goes:
				blind.append("%v" % spot)
	_none(blind, "every worn lane ends at an open way or in another lane, never at a blank wall")


func _check_carrier(data: Dictionary, room: int, sheet: NodePath, x: float) -> void:
	var held := Vector2(x, -29.0)
	var built := _Gate.build(data, room, held)
	var laid := (built.root.get_node(sheet) as MeshInstance3D).mesh as ArrayMesh
	var faces := laid.surface_get_arrays(0)
	var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = faces[Mesh.ARRAY_COLOR]
	var black := PackedStringArray()
	var far := PackedStringArray()
	for i: int in points.size():
		var off := Vector2(points[i].x, -points[i].z) - held
		var level := colours[i].get_luminance()
		if off.length() < 3.0 and level < LIT:
			black.append("%v %.3f" % [points[i], level])
		if absf(off.y) > 30.0 and level > BLACK:
			far.append("%v %.3f" % [points[i], level])
	_none(black, "whoever carries the light to the south side of room %d does not stand on black floor" % room)
	_none(far, "the dark still closes in 30 from the carrier in room %d" % room)
	built.root.free()


func _check_return(data: Dictionary) -> void:
	var built := _Gate.build(data, 34357, Vector2(-3.0, 0.0))
	var laid := (built.root.get_node(^"floors") as MeshInstance3D).mesh as ArrayMesh
	var faces := laid.surface_get_arrays(0)
	var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = faces[Mesh.ARRAY_COLOR]
	var black := PackedStringArray()
	for i: int in points.size():
		if points[i].x > -22.1 and points[i].x < -3.0 and absf(points[i].z) < HALF_LANE and colours[i].get_luminance() < LIT:
			black.append("%v" % points[i])
	_none(black, "from the foot of the stair the hall floor is seen back to x -22")
	_check_dark(built, "foot of the stair", -28.0, 22.0)
	built.root.free()


func _check_lintel(built: _Place.Built) -> void:
	var instance := built.root.get_node(^"lintel") as MeshInstance3D
	var lintel := Soup.new()
	_pour(lintel, instance.mesh as ArrayMesh, instance.transform)
	var hidden := PackedStringArray()
	for hand: float in [-1.0, 1.0]:
		for i: int in 79:
			var stand := STOPS[2] + Vector3(0.0, 0.0, 0.5 * i)
			var eye := stand + OrbitRig.FOLLOW_OFFSET + Vector3(0.0, sin(PITCH), cos(PITCH) * hand) * _away()
			if not _Gate.lintel_shown(built.data, eye, stand):
				continue
			for high: float in [0.3, 1.0, 1.8]:
				if lintel.blocked(eye, stand + Vector3.UP * high):
					hidden.append("z %.1f height %.1f" % [stand.z, high])
	_none(hidden, "the lintel never hides the figure from the game camera on the way through the mouth")
	check(_Gate.lintel_shown(built.data, STOPS[2] + Vector3(0.0, 20.0, -20.0), STOPS[2]), "the lintel stands seen from the plaza")


func _check_pictures(built: _Place.Built, soup: Soup, cut: Soup) -> void:
	var off := PackedStringArray()
	var hidden := PackedStringArray()
	for entry: Variant in TypedRead.arr(built.data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		var tag := TypedRead.text(picture, "name")
		var stand := built.point(TypedRead.arr(picture, "stand"))
		if absf(soup.top(stand + Vector3(0.013, FLOOR_REACH, 0.011)) - stand.y) > WEAR:
			off.append(tag)
		if TypedRead.text(picture, "kind") != "game":
			continue
		var ahead := built.point(TypedRead.arr(picture, "look")) - stand
		ahead.y = 0.0
		var eye := stand + OrbitRig.FOLLOW_OFFSET - ahead.normalized() * _away() * cos(PITCH) + Vector3.UP * _away() * sin(PITCH)
		var seen := soup if _Gate.lintel_shown(built.data, eye, stand) else cut
		print("great_way_gate_smoke: %s camera at x %.1f north %.1f height %.1f" % [tag, eye.x, -eye.z, eye.y])
		for way: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			if seen.blocked(eye, eye + way):
				hidden.append("%s: stone within 1.0 of the camera" % tag)
		for target: Vector3 in [Vector3(0.0, 0.3, 0.0), Vector3(0.0, 1.8, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0),
				Vector3(0.0, 1.0, 1.0), Vector3(0.0, 1.0, -1.0)]:
			if seen.blocked(eye, stand + target):
				hidden.append("%s: stone between camera and %v" % [tag, stand + target])
	_none(off, "every picture stand is on the floor")
	_none(hidden, "the game camera has a clear way to every stop")


func _check_seen(data: Dictionary, room: int, tag: String, from: float, to: float, stair: Vector2) -> void:
	var built := _Gate.build(data, room)
	_check_dark(built, tag, from, to)
	var faint := PackedStringArray()
	var faces := ((built.root.get_node(^"floors") as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = faces[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = faces[Mesh.ARRAY_COLOR]
	for i: int in points.size():
		var spot := points[i]
		if normals[i].y > 0.99 and absf(spot.z) < HALF_LANE and spot.x > stair.x and spot.x < stair.y and colours[i].get_luminance() < LIT:
			faint.append("%v %.3f" % [spot, colours[i].get_luminance()])
	_none(faint, "from the %s the stair is seen" % tag)
	built.root.free()


func _check_dark(built: _Place.Built, tag: String, from: float, to: float) -> void:
	var lit := PackedStringArray()
	var floors := built.root.get_node(^"floors") as MeshInstance3D
	var faces := (floors.mesh as ArrayMesh).surface_get_arrays(0)
	var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = faces[Mesh.ARRAY_COLOR]
	for i: int in points.size():
		var spot := points[i]
		var edge := absf(spot.z) > 29.95 or spot.x < -31.95 or spot.x > 63.95 or spot.x < from or spot.x > to
		if edge and colours[i].get_luminance() > BLACK:
			lit.append("%v %.3f" % [spot, colours[i].get_luminance()])
	_none(lit, "from the %s the floor edges and the far end of the stair are black" % tag)


func _none(found: PackedStringArray, message: String) -> void:
	check(found.is_empty(), "%s: %d, first: %s" % [message, found.size(), "; ".join(found.slice(0, 4))])
