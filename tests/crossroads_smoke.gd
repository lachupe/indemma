# tier: fast
extends "res://tests/test_support.gd"

const _Place = preload("res://tools/crossroads_stage/place.gd")
const _GreatWaySmoke = preload("res://tests/great_way_smoke.gd")
const _GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const BODY := 0.3
const BODY_HIGH := 1.9
const SPACING := 0.9
const REST := 0.7
const STEP := 0.22
const HEADROOM := 2.0
const REACH := 0.35
const LEVEL := 0.03
const WALK := 0.15
const STAIR_LANE := 5.3
const ASPECT := 1.6
const LEAST_RESTING := 4

var failed: bool = false


func run() -> void:
	var data := _Place.read()
	var built := _Place.build(data)
	var soup := _soup([built])
	_check_piers(data)
	_check_floor(data, built, soup)
	_check_crowd(data)
	_check_routes(data, built, soup)
	_check_stair(soup)
	_check_well(soup)
	_check_views(data, built, soup)
	_check_figures(data)
	print("crossroads_smoke: %d triangles, %d checks, %s" % [built.triangles(), checks_run, "FAILED" if failed else "ok"])
	built.root.free()
	end_test(1 if failed else 0)


func _soup(parts: Array[_Place.Built]) -> _GreatWaySmoke.Soup:
	var soup := _GreatWaySmoke.Soup.new()
	for built: _Place.Built in parts:
		for sheet: _GreatWay.Sheet in built.sheets():
			for i: int in range(0, sheet.points.size(), 3):
				soup.add(sheet.points[i], sheet.points[i + 1], sheet.points[i + 2])
	return soup


func _check_piers(data: Dictionary) -> void:
	var size := _Place.pier_size(data)
	var stop := _Place.plan_of(TypedRead.arr(data, "stop"))
	var rim := TypedRead.num(data, "rim")
	var former := TypedRead.dict(data, "former_north")
	var piers := TypedRead.arr(data, "piers")
	for hand: float in [-1.0, 1.0]:
		var old := former.duplicate()
		if hand < 0.0:
			old["bearing"] = 180.0 - TypedRead.num(former, "bearing")
		for reach: float in [rim, rim + BODY]:
			var from := Vector2(hand * reach, 0.0)
			check(_Place.sight_gap(old, size, from, stop) < 0.0, "the former pier stands in the line from %v to the stop" % from)
			var least := INF
			for entry: Variant in piers:
				least = minf(least, _Place.sight_gap(TypedRead.dict_of(entry), size, from, stop))
			print("crossroads_smoke: rim line from %v clears every pier by %.2f" % [from, least])
			check(least >= BODY, "from %v every pier leaves %.2f beside the line to the stop, a body needs %.2f" % [from, least, BODY])
	var east := TypedRead.dict_of(piers[0])
	var west := TypedRead.dict_of(piers[1])
	check(is_equal_approx(TypedRead.num(east, "bearing") + TypedRead.num(west, "bearing"), 180.0)
		and is_equal_approx(TypedRead.num(east, "radius"), TypedRead.num(west, "radius")), "the north piers stand as a mirrored pair")


func _check_floor(data: Dictionary, built: _Place.Built, soup: _GreatWaySmoke.Soup) -> void:
	var zone := TypedRead.arr(data, "floor")
	var low := Vector2(TypedRead.num_of(zone[0]), TypedRead.num_of(zone[1]))
	var high := Vector2(TypedRead.num_of(zone[2]), TypedRead.num_of(zone[3]))
	var bad := PackedStringArray()
	var step := 0.25
	var seats := 0
	for i: int in int((high.x - low.x) / step):
		for j: int in int((high.y - low.y) / step):
			var plan := low + Vector2(i + 0.5, j + 0.5) * step
			var level := _under(soup, _Place.at(plan + Vector2(0.003, 0.007), BODY_HIGH))
			if absf(level) > LEVEL or _blocked_by(built.solids, plan, 0.0, BODY) != "":
				bad.append("%v" % plan)
			else:
				seats += 1
	_none(bad, "the gathering floor is level and empty")
	var lane := TypedRead.num(data, "approach") * 2.0
	print("crossroads_smoke: gathering floor %.1f m2 level and clear, %.1f m2 of it the open approach" % [seats * step * step, lane * (high.y - low.y)])
	check(high.x - low.x >= 12.0 and high.y - low.y >= 10.0 and lane >= 3.0, "the gathering floor keeps 12 by 10 and a 3 m approach")


func _check_crowd(data: Dictionary) -> void:
	var crowd := TypedRead.arr(data, "crowd")
	var zone := TypedRead.arr(data, "floor")
	var bad := PackedStringArray()
	for i: int in crowd.size():
		var person := TypedRead.dict_of(crowd[i])
		var plan := _Place.plan_of(TypedRead.arr(person, "at"))
		var wide := _width(person)
		var tag := TypedRead.text(person, "name")
		if plan.x - wide < TypedRead.num_of(zone[0]) or plan.x + wide > TypedRead.num_of(zone[2]) \
				or plan.y - wide < TypedRead.num_of(zone[1]) or plan.y + wide > TypedRead.num_of(zone[3]):
			bad.append(tag + " stands off the floor")
		if absf(plan.x) - wide < TypedRead.num(data, "approach"):
			bad.append(tag + " stands in the approach")
		if not ResourceLoader.exists(_Place.BODIES % TypedRead.text(person, "body")):
			bad.append(tag + " has no body")
		for j: int in i:
			var other := TypedRead.dict_of(crowd[j])
			if plan.distance_to(_Place.plan_of(TypedRead.arr(other, "at"))) < maxf(SPACING, wide + _width(other)):
				bad.append("%s stands in %s" % [tag, TypedRead.text(other, "name")])
	_none(bad, "every figure has its own place beside the approach")
	var most := 0
	for population: Variant in TypedRead.arr(data, "populations"):
		var players := int(TypedRead.num_of(population))
		most = maxi(most, players)
		var resting := 0
		for i: int in mini(players - 1, crowd.size()):
			resting += int(TypedRead.text(TypedRead.dict_of(crowd[i]), "pose") != "standing")
		check(resting >= LEAST_RESTING and resting < players - 1, "%d players: %d rest and the others stand" % [players, resting])
	check(most == crowd.size() + 1, "the largest company is the crowd and the observer")


func _check_routes(data: Dictionary, built: _Place.Built, soup: _GreatWaySmoke.Soup) -> void:
	var walls := _walls(data, TypedRead.dict_of(TypedRead.arr(data, "views")[0]))
	var solids := built.solids.duplicate()
	solids.append_array(walls.solids)
	var routes := TypedRead.dict(data, "routes")
	var bad := PackedStringArray()
	for name: String in routes:
		var line := TypedRead.arr(routes, name)
		for i: int in line.size() - 1:
			var from := _Place.plan_of(TypedRead.arr_of(line[i]))
			var to := _Place.plan_of(TypedRead.arr_of(line[i + 1]))
			var parts := ceili(from.distance_to(to) / WALK)
			for j: int in parts + 1:
				var plan := from.lerp(to, float(j) / maxi(parts, 1)) + Vector2(0.003, 0.004)
				var met := _blocked_by(solids, plan, 0.0, BODY)
				if met != "":
					bad.append("%s meets a %s at %v" % [name, met, plan])
				if absf(_under(soup, _Place.at(plan, REACH))) > LEVEL:
					bad.append("%s has no floor at %v" % [name, plan])
				for entry: Variant in TypedRead.arr(data, "crowd"):
					var person := TypedRead.dict_of(entry)
					if plan.distance_to(_Place.plan_of(TypedRead.arr(person, "at"))) < BODY + _width(person):
						bad.append("%s walks through %s" % [name, TypedRead.text(person, "name")])
	_none(bad, "every way in reaches the stop past the full company")
	walls.root.free()


func _check_stair(soup: _GreatWaySmoke.Soup) -> void:
	var bad := PackedStringArray()
	var least := INF
	var first := TypedRead.num_of(_Place.FLIGHTS[0][1])
	var end := TypedRead.num_of(_Place.FLIGHTS[_Place.FLIGHTS.size() - 1][2])
	for lane: float in [STAIR_LANE - BODY, STAIR_LANE, STAIR_LANE + BODY]:
		var last := 0.0
		var turn := first + 1.6
		while turn < end + 4.0:
			var plan := _Place.polar(lane, turn)
			var level := _under(soup, _Place.at(plan, last + REACH))
			if absf(level - last) > STEP:
				bad.append("at %.1f degrees from %.2f to %.2f" % [turn, last, level])
				break
			last = level
			for over: float in soup.vertical(_Place.at(plan, level + 0.05), Vector3.UP):
				least = minf(least, over - level)
			turn += 0.5
		check(absf(last - _Place.FOOT) < LEVEL, "the Long Stair walked at %.1f from the axis ends on the foot, at %.2f" % [lane, last])
	_none(bad, "every step of the Long Stair follows the one before")
	print("crossroads_smoke: Long Stair least headroom %.2f" % least)
	check(least >= HEADROOM, "the Long Stair keeps %.2f of headroom" % least)


func _check_well(soup: _GreatWaySmoke.Soup) -> void:
	var bad := PackedStringArray()
	for i: int in 24:
		for radius: float in [0.4, 2.0, _Place.EYE_OF_WELL - 0.1]:
			var plan := _Place.polar(radius, i * 15.0 + 1.0)
			var level := _under(soup, _Place.at(plan, 6.0))
			if absf(level - _Place.FOOT) > LEVEL:
				bad.append("%v at %.2f" % [plan, level])
	_none(bad, "the eye of the well is open to its foot")


func _check_views(data: Dictionary, built: _Place.Built, soup: _GreatWaySmoke.Soup) -> void:
	var crowd := TypedRead.arr(data, "crowd")
	var stop := _Place.spot(TypedRead.arr(data, "stop"))
	var views := TypedRead.arr(data, "views")
	check(views.size() == 5, "four approaches and the gathering floor are seen")
	for entry: Variant in views:
		var view := TypedRead.dict_of(entry)
		var name := TypedRead.text(view, "name")
		var stand := _Place.spot(TypedRead.arr(view, "stand"))
		var eye := _Place.eye_of(stand, _Place.spot(TypedRead.arr(view, "look")))
		var pose := Transform3D(Basis.IDENTITY, eye).looking_at(stand + OrbitRig.FOLLOW_OFFSET, Vector3.UP)
		check(absf(_under(soup, stand + Vector3.UP * REACH) - stand.y) < LEVEL, name + ": the observer stands on the floor")
		var plan := Vector2(stand.x, -stand.z)
		var met := _blocked_by(built.solids, plan, stand.y, BODY)
		check(met == "", "%s: the observer is clear of stone%s" % [name, "" if met == "" else ", not of a " + met])
		var walls := _walls(data, view)
		var stones := PackedVector3Array()
		for part: _Place.Built in [built, walls]:
			for sheet: _GreatWay.Sheet in [part.stone, part.gabbro]:
				stones.append_array(sheet.points)
		check(_framed(pose, stop) and not _hidden(stones, eye, stop + Vector3.UP * BODY), name + ": the common stop is in the picture and nothing hides it")
		var framed := 0
		var resting := 0
		var hidden := PackedStringArray()
		for person: Variant in crowd:
			var figure := TypedRead.dict_of(person)
			var place := _Place.spot(TypedRead.arr(figure, "at"))
			var down := TypedRead.text(figure, "pose") != "standing"
			check(plan.distance_to(Vector2(place.x, -place.z)) >= BODY + _width(figure), name + ": the observer stands beside " + TypedRead.text(figure, "name"))
			place += Vector3.UP * TypedRead.num(figure, "height") * (0.3 if down else 0.6)
			if not _framed(pose, place):
				continue
			framed += 1
			resting += int(down)
			if _hidden(stones, eye, place):
				hidden.append(TypedRead.text(figure, "name"))
		_none(hidden, name + ": stone hides no figure in the picture")
		check(resting > 0 and framed > resting, name + ": standing and resting figures are in the picture")
		print("crossroads_smoke: %s: %d of %d others in the picture, %d resting" % [name, framed, crowd.size(), resting])
		walls.root.free()


func _check_figures(data: Dictionary) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var bad := PackedStringArray()
	var crowd := TypedRead.arr(data, "crowd")
	var figures := _Place.crowd(stage, data)
	for i: int in figures.size():
		var down := TypedRead.text(TypedRead.dict_of(crowd[i]), "pose") != "standing"
		if not figures[i].has_body() or down != (figures[i].target() in EntityView.FLOOR_POSES):
			bad.append(TypedRead.text(TypedRead.dict_of(crowd[i]), "name"))
	_none(bad, "every figure has a body and takes its pose")
	stage.free()


func _walls(data: Dictionary, view: Dictionary) -> _Place.Built:
	var stand := _Place.spot(TypedRead.arr(view, "stand"))
	return _Place.walls(stand, _Place.eye_of(stand, _Place.spot(TypedRead.arr(view, "look"))), data)


func _width(person: Dictionary) -> float:
	return BODY if TypedRead.text(person, "pose") == "standing" else REST


func _under(soup: _GreatWaySmoke.Soup, from: Vector3) -> float:
	var found := -INF
	for level: float in soup.vertical(from, Vector3.DOWN):
		found = maxf(found, level)
	return found


func _blocked_by(solids: Array[_Place.Solid], plan: Vector2, level: float, wide: float) -> String:
	for solid: _Place.Solid in solids:
		if solid.high < level + 0.05 or solid.low > level + BODY_HIGH:
			continue
		if Geometry2D.is_point_in_polygon(plan, solid.ring):
			return solid.kind
		for i: int in solid.ring.size():
			if Geometry2D.get_closest_point_to_segment(plan, solid.ring[i], solid.ring[(i + 1) % solid.ring.size()]).distance_to(plan) < wide:
				return solid.kind
	return ""


func _framed(pose: Transform3D, point: Vector3) -> bool:
	var seen := pose.affine_inverse() * point
	var half := tan(deg_to_rad(20.0)) * -seen.z
	return seen.z < 0.0 and absf(seen.y) < half and absf(seen.x) < half * ASPECT


func _hidden(points: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i: int in range(0, points.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, points[i], points[i + 1], points[i + 2]) != null:
			return true
	return false


func _none(found: PackedStringArray, message: String) -> void:
	check(found.is_empty(), "%s: %d, first: %s" % [message, found.size(), "; ".join(found.slice(0, 4))])
