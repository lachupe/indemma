# tier: fast
extends "res://tests/test_support.gd"


const _Place = preload("res://tools/great_way_stage/place.gd")
const _First = preload("res://tools/great_way_stage/first_place.gd")
const Soup = preload("res://tests/great_way_soup.gd")
const FLOOR := 4.6
const STEP_LIMIT := 0.2101
const FLAT := 0.02
const REACH := 0.35
const HEADROOM := 4.5
const NORTH_HEADROOM := 3.0
const CLEAR_WALK := 6.95
const STAIR_TOP := 14.5
const FIRST_FOOT := 19.1
const GAP := 0.13
const PITCH := 0.8
const VIEW_SIZE := 21.0
const VIEW_FOV := 40.0
const BLACK := 0.005
const LIT := 0.3
const FAR := 24.0
const AIM_TRIANGLES := 60000


var failed: bool = false


func run() -> void:
	var data := _Place.read("first")
	var built := _First.build(data, Vector2.ZERO, false)
	var soup := Soup.new()
	soup.pour_all(built.root)
	check(soup.points.size() / 3 == built.triangles(), "%d triangles built, %d drawn" % [built.triangles(), soup.points.size() / 3])
	_check_stops(data, soup)
	_check_walks(soup)
	_check_mouth(soup)
	_check_pictures(data, built)
	_check_return(data, built)
	_check_night(built)
	_check_day(data)
	print("great_way_first_hall_smoke: %d triangles, aim under %d" % [built.triangles(), AIM_TRIANGLES])
	print("great_way_first_hall_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "ok"])
	built.root.free()
	end_test(1 if failed else 0)


func _check_stops(data: Dictionary, soup: Soup) -> void:
	for entry: Variant in TypedRead.arr(data, "stops"):
		var stop := TypedRead.dict_of(entry)
		var spot := TypedRead.arr(stop, "at")
		var high := TypedRead.num_of(spot[2])
		var level := soup.top(Vector3(TypedRead.num_of(spot[0]) + 0.013, high + REACH, 0.011))
		check(absf(level - high) < FLAT, "room %d: floor at %.3f, not %.1f" % [TypedRead.int_of(stop, "room"), level, high])


func _walk(soup: Soup, from: Vector3, to: Vector3, room: float) -> PackedStringArray:
	var bad := PackedStringArray()
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var last := from.y
	for i: int in ceili(flat.length() / GAP) + 1:
		var spot := from + flat.normalized() * minf(flat.length(), GAP * i + 0.003)
		var level := soup.top(Vector3(spot.x, last + REACH, spot.z))
		if absf(level - last) > STEP_LIMIT:
			bad.append("at %v from %.3f to %.3f" % [spot, last, level])
			continue
		last = level
		for y: float in soup.vertical(Vector3(spot.x, level + 0.03, spot.z), Vector3.UP):
			if y < level + room:
				bad.append("at %v blocked %.2f over the floor" % [spot, y - level])
	if absf(last - to.y) > FLAT:
		bad.append("ends at %.3f, not %.3f" % [last, to.y])
	return bad


func _check_walks(soup: Soup) -> void:
	for lane: float in [-CLEAR_WALK, -3.1, 0.013, 3.1, CLEAR_WALK]:
		var low := Vector3(-7.0, 0.0, lane)
		var high := Vector3(18.9, FLOOR, lane)
		_none(_walk(soup, low, high, HEADROOM), "up the Broad Stair %.1f off its middle" % lane)
		_none(_walk(soup, high, low, HEADROOM), "down the Broad Stair %.1f off its middle" % lane)
	for side: float in [-2.4, 0.013, 2.4]:
		_none(_walk(soup, Vector3(15.0, FLOOR, side), Vector3(60.0, FLOOR, side), HEADROOM), "along the hall and through the broken doors, %.1f off the middle" % side)
	for side: float in [-11.5, 11.5]:
		check(absf(soup.top(Vector3(STAIR_TOP - 0.2, FLOOR + REACH, side)) - FLOOR) < FLAT, "the stair head reaches the hall's full width at %.1f" % side)
	for side: float in [-0.9, 0.013, 0.9]:
		_none(_walk(soup, Vector3(32.0 + side, FLOOR, 0.0), Vector3(32.0 + side, FLOOR, -19.0), NORTH_HEADROOM), "through the north passage")


func _check_mouth(soup: Soup) -> void:
	var bad := PackedStringArray()
	for i: int in 9:
		var x := lerpf(STAIR_TOP + 0.1, FIRST_FOOT, i / 8.0)
		bad.append_array(_walk(soup, Vector3(x, FLOOR, -CLEAR_WALK), Vector3(x, FLOOR, CLEAR_WALK), HEADROOM))
	_none(bad, "nothing stands in the 14 wide walk between the stair head and the first piers")


func _eye(stand: Vector3, look: Vector3) -> Vector3:
	var ahead := Vector3(look.x - stand.x, 0.0, look.z - stand.z).normalized()
	var away := VIEW_SIZE / (2.0 * tan(deg_to_rad(VIEW_FOV) * 0.5))
	return stand + OrbitRig.FOLLOW_OFFSET - ahead * away * cos(PITCH) + Vector3.UP * away * sin(PITCH)


func _seen_from(built: _Place.Built, eye: Vector3) -> Soup:
	var gone := _First.hidden_sides(built, eye)
	var soup := Soup.new()
	for child: Node in built.root.get_children():
		var side := child as Node3D
		if gone.has(side):
			continue
		var instance := child as MeshInstance3D
		if instance != null:
			soup.pour(instance.mesh as ArrayMesh, instance.transform)
		else:
			soup.pour_all(child)
	return soup


func _check_pictures(data: Dictionary, built: _Place.Built) -> void:
	var hidden := PackedStringArray()
	for entry: Variant in TypedRead.arr(data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		var stand := built.point(TypedRead.arr(picture, "stand"))
		var game := TypedRead.text(picture, "kind") == "game"
		var eye := _eye(stand, built.point(TypedRead.arr(picture, "look"))) if game else built.point(TypedRead.arr(picture, "eye"))
		var soup := _seen_from(built, eye)
		for target: Vector3 in [Vector3(0.0, 0.3, 0.0), Vector3(0.0, 1.8, 0.0)]:
			if soup.blocked(eye, stand + target):
				hidden.append("%s: stone before %v" % [TypedRead.text(picture, "name"), stand + target])
	_none(hidden, "every picture shows whoever carries the light")


func _check_return(data: Dictionary, built: _Place.Built) -> void:
	var stand := Vector3(16.0, FLOOR, 0.0)
	var eye := _eye(stand, Vector3.ZERO)
	var soup := _seen_from(built, eye)
	check(_First.hidden_sides(built, eye).is_empty(), "no wall is hidden from a camera inside the hall")
	var below := _First.hidden_sides(built, _eye(Vector3.ZERO, Vector3(14.0, 0.0, 0.0)))
	check(below.size() == 1 and below[0].name == &"west", "at the stair foot only the west wall behind the camera is hidden")
	var hidden := PackedStringArray()
	for n: float in [-6.0, 0.013, 6.0]:
		for x: float in [15.0, 18.0]:
			if soup.blocked(eye, Vector3(x, FLOOR + 0.1, n)):
				hidden.append("x %.1f n %.1f" % [x, n])
	_none(hidden, "looking back down the stair the way between the first piers is open")
	var first := TypedRead.num_of(TypedRead.arr(TypedRead.dict(data, "piers"), "along")[0])
	check(first < eye.x and first > stand.x, "the first pair at %.1f stands between the camera at %.1f and the stair head" % [first, eye.x])


func _tones(node: Node, seen: Callable) -> void:
	for child: Node in node.get_children():
		var instance := child as MeshInstance3D
		if instance != null and instance.name not in [&"sky", &"night"]:
			var faces := (instance.mesh as ArrayMesh).surface_get_arrays(0)
			var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
			var colours: PackedColorArray = faces[Mesh.ARRAY_COLOR]
			for i: int in points.size():
				seen.call(points[i], colours[i].get_luminance())
		_tones(child, seen)


func _check_night(built: _Place.Built) -> void:
	var lit := PackedStringArray()
	_tones(built.root, func(spot: Vector3, level: float) -> void:
		if Vector2(spot.x, spot.z).length() > FAR and level > BLACK:
			lit.append("%v %.3f" % [spot, level]))
	_none(lit, "at night the lantern's light ends %.0f away" % FAR)


func _check_day(data: Dictionary) -> void:
	var built := _First.build(data, Vector2(16.0, 0.0), true)
	var dark := PackedStringArray()
	var lit := PackedStringArray()
	_tones(built.root, func(spot: Vector3, level: float) -> void:
		if spot.x > 48.0 and spot.x < 55.0 and absf(spot.y - FLOOR) < 0.001 and absf(spot.z) < 6.0 and level < LIT:
			dark.append("%v %.3f" % [spot, level])
		if spot.x < -7.9 and level > BLACK and Vector2(spot.x - 16.0, spot.z).length() > FAR:
			lit.append("%v %.3f" % [spot, level]))
	_none(dark, "by day the floor before the broken doors is lit")
	_none(lit, "the day does not reach the iron door")
	check(built.root.find_children("*", "SpotLight3D", true, false).size() == 3, "three shafts of daylight")
	built.root.free()


func _none(found: PackedStringArray, message: String) -> void:
	check(found.is_empty(), "%s: %d, first: %s" % [message, found.size(), "; ".join(found.slice(0, 4))])
