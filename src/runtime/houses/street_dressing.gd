class_name StreetDressing
extends RefCounted
const LapSpy_street_dressing = preload("res://tools/lap_spy.gd")

const SIDEWALK_WIDTH: float = 1.65
const SIDEWALK_HEIGHT: float = 0.14
const CURB_WIDTH: float = 0.28
const CURB_HEIGHT: float = 0.18
const HALF := Grid.SIZE * 0.5
const DROP_LENGTH := 0.85
const ACROSS_STEPS := 4
const BLOCK := 1.45
const SWELL_MOST := 0.03
const LOOSE: Array[String] = ["gravel", "earth", "sand"]
const FLOWERS: Array[String] = ["flower_yellow", "flower_purple", "fern", "flower_yellow"]
const FLOWER_STEP := 0.55
const FLOWER_BAND := 0.9
const SLAB_REACH := 0.8
const RUN_MIN := SIDEWALK_WIDTH + CURB_WIDTH * 0.5 + DROP_LENGTH

static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	LapSpy_street_dressing.lap("street_dressing:21")
	var normal := (c - a).cross(b - a).normalized()
	LapSpy_street_dressing.lap("street_dressing:22")
	if normal.is_zero_approx():
		LapSpy_street_dressing.lap("street_dressing:23")
		return
	LapSpy_street_dressing.lap("street_dressing:24")
	var flip := normal.dot(out) < 0
	LapSpy_street_dressing.lap("street_dressing:25")
	tool.set_normal(-normal if flip else normal)
	LapSpy_street_dressing.lap("street_dressing:26")
	tool.add_vertex(a)
	LapSpy_street_dressing.lap("street_dressing:27")
	tool.add_vertex(c if flip else b)
	LapSpy_street_dressing.lap("street_dressing:28")
	tool.add_vertex(b if flip else c)

static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	LapSpy_street_dressing.lap("street_dressing:31")
	_triangle(tool, a, b, c, out)
	LapSpy_street_dressing.lap("street_dressing:32")
	_triangle(tool, a, c, d, out)

static func breadth(catalogue: MapCatalogue, id: String) -> Vector2:
	LapSpy_street_dressing.lap("street_dressing:35")
	return RectIndex.room_units(catalogue.layout, id) if catalogue != null and catalogue.layout != null and catalogue.room_table.has(id) else Vector2.ONE

# Return to the ordinary curb at a square. Matching street ends use the
# same width from either room. Keep the centre line free at the tightest point.
static func lane_edge(profile: Vector4, along: float, across: float = 1.0) -> float:
	LapSpy_street_dressing.lap("street_dressing:40")
	var end := profile.x if along < 0 else profile.z
	LapSpy_street_dressing.lap("street_dressing:41")
	var t := clampf(absf(along) / HALF, 0.0, 1.0)
	LapSpy_street_dressing.lap("street_dressing:42")
	if end > 0.0:
		LapSpy_street_dressing.lap("street_dressing:43")
		return lerpf(profile.y, end, t) * 0.5
	LapSpy_street_dressing.lap("street_dressing:44")
	return lerpf(profile.y * 0.5, maxf(profile.y * 0.5, HALF * across - SIDEWALK_WIDTH - CURB_WIDTH * 0.5), smoothstep(0.0, 1.0, t))

static func ordinary_edge(units: float) -> float:
	LapSpy_street_dressing.lap("street_dressing:47")
	return HALF * units - SIDEWALK_WIDTH - CURB_WIDTH * 0.5

static func is_plated(lane: Vector4, units: float) -> bool:
	LapSpy_street_dressing.lap("street_dressing:50")
	for step: int in range(-8, 9):
		LapSpy_street_dressing.lap("street_dressing:51")
		if ordinary_edge(units) - lane_edge(lane, float(step), units) > SIDEWALK_WIDTH:
			LapSpy_street_dressing.lap("street_dressing:52")
			return true
	LapSpy_street_dressing.lap("street_dressing:53")
	return false

static func fronted(profile: Dictionary, across: int, sign: float) -> bool:
	LapSpy_street_dressing.lap("street_dressing:56")
	var fronts := TypedRead.dict(profile, "fronts")
	LapSpy_street_dressing.lap("street_dressing:57")
	for side: int in range(Grid.SIDES.size()):
		LapSpy_street_dressing.lap("street_dressing:58")
		var normal: Vector3 = RectIndex.side_normal(side)
		LapSpy_street_dressing.lap("street_dressing:59")
		if is_equal_approx(normal[across], sign) and fronts.has(Grid.SIDES[side]):
			LapSpy_street_dressing.lap("street_dressing:60")
			return true
	LapSpy_street_dressing.lap("street_dressing:61")
	return false

static func keeps_width(profile: Dictionary, lane: Vector4, across: int, sign: float, units: float) -> bool:
	LapSpy_street_dressing.lap("street_dressing:64")
	return lane.y > 0.0 and not fronted(profile, across, sign) and is_plated(lane, units)

static func lane_bend(catalogue: MapCatalogue, id: String) -> Vector2:
	LapSpy_street_dressing.lap("street_dressing:67")
	var lane := HouseKitCrown.street_widths(id)
	LapSpy_street_dressing.lap("street_dressing:68")
	var bend := Vector2.ZERO
	LapSpy_street_dressing.lap("street_dressing:69")
	if lane.y <= 0.0 or catalogue == null or catalogue.layout == null:
		LapSpy_street_dressing.lap("street_dressing:70")
		return bend
	LapSpy_street_dressing.lap("street_dressing:71")
	var first := 0 if lane.w > 0.5 else 1
	LapSpy_street_dressing.lap("street_dressing:72")
	var plot := breadth(catalogue, id)
	LapSpy_street_dressing.lap("street_dressing:73")
	for end: int in range(2):
		LapSpy_street_dressing.lap("street_dressing:74")
		var side := first + end * 2
		LapSpy_street_dressing.lap("street_dressing:75")
		if (lane.x if end == 0 else lane.z) > 0.0:
			LapSpy_street_dressing.lap("street_dressing:76")
			bend[end] = RoomAttach.face_opening(HouseDoor.known_face(catalogue, id, Grid.SIDES[side]), side, plot, 1.0).x
	LapSpy_street_dressing.lap("street_dressing:77")
	return bend

static func bent_edge(lane: Vector4, bend: Vector2, side: int, along: float, plot: Vector2 = Vector2.ONE) -> float:
	LapSpy_street_dressing.lap("street_dressing:80")
	var edge := lane_edge(lane, along, plot[side % 2])
	LapSpy_street_dressing.lap("street_dressing:81")
	var offset := bend.x if along < 0.0 else bend.y
	LapSpy_street_dressing.lap("street_dressing:82")
	if offset == 0.0:
		LapSpy_street_dressing.lap("street_dressing:83")
		return edge
	LapSpy_street_dressing.lap("street_dressing:84")
	var reach := HALF * plot[1 - side % 2]
	LapSpy_street_dressing.lap("street_dressing:85")
	var wide := lane.x if along < 0.0 else lane.z
	LapSpy_street_dressing.lap("street_dressing:86")
	var out := absf(along) * plot[1 - side % 2]
	LapSpy_street_dressing.lap("street_dressing:87")
	var slope := RoadLines.road_bend_slope(offset, reach, wide, out)
	LapSpy_street_dressing.lap("street_dressing:88")
	return edge * sqrt(1.0 + slope * slope) + RoadLines.road_bend(offset, reach, wide, out) * (-1.0 if side < 2 else 1.0)

static func flank_edge(profile: Dictionary, lane: Vector4, bend: Vector2, side: int, along: float, plot: Vector2) -> float:
	LapSpy_street_dressing.lap("street_dressing:91")
	if bend.is_zero_approx() and not TypedRead.text(profile, "bay_kit").is_empty():
		LapSpy_street_dressing.lap("street_dressing:92")
		var flare := clampf((HALF - absf(along)) / RUN_MIN, 0.0, 1.0)
		LapSpy_street_dressing.lap("street_dressing:93")
		along = signf(along) * HALF * (1.0 - flare)
	LapSpy_street_dressing.lap("street_dressing:94")
	var edge := bent_edge(lane, bend, side, along, plot)
	LapSpy_street_dressing.lap("street_dressing:95")
	var axis: int = 2 if side % 2 == 1 else 0
	LapSpy_street_dressing.lap("street_dressing:96")
	if keeps_width(profile, lane, axis, signf(RectIndex.side_normal(side)[axis]), plot[side % 2]):
		LapSpy_street_dressing.lap("street_dressing:97")
		return maxf(edge, ordinary_edge(plot[side % 2]))
	LapSpy_street_dressing.lap("street_dressing:98")
	return edge

static func in_lane(lane: Vector4, bend: Vector2, at: Vector3, radius: float, plot: Vector2) -> bool:
	LapSpy_street_dressing.lap("street_dressing:101")
	var across := 2 if lane.w > 0.5 else 0
	LapSpy_street_dressing.lap("street_dressing:102")
	var first := int(lane.w)
	LapSpy_street_dressing.lap("street_dressing:103")
	var from_middle := at[across] * plot[first]
	LapSpy_street_dressing.lap("street_dressing:104")
	return from_middle < bent_edge(lane, bend, first + 2, at[2 - across], plot) + radius \
		and -from_middle < bent_edge(lane, bend, first, at[2 - across], plot) + radius

static func section(view: MapRoomView, at: Vector3, inward: Vector3, raised: bool) -> PackedVector3Array:
	LapSpy_street_dressing.lap("street_dressing:108")
	var lane := HouseKitCrown.street_widths(view.id)
	LapSpy_street_dressing.lap("street_dressing:109")
	if lane.y > 0.0 and flank_is_open(view, lane, at):
		LapSpy_street_dressing.lap("street_dressing:110")
		lane = Vector4.ZERO
	LapSpy_street_dressing.lap("street_dressing:111")
	var ground := func(point: Vector3) -> float: return DrawnGround.in_room(view, point)
	LapSpy_street_dressing.lap("street_dressing:112")
	return shape(breadth(view.catalogue_of(), view.id), lane, lane_bend(view.catalogue_of(), view.id), HouseKitCrown.street_profile(view.id), paving_of(view) in ["earth", "sand"], at, inward, raised, ground)

static func shape(plot: Vector2, lane: Vector4, bend: Vector2, profile: Dictionary, loose: bool, at: Vector3, inward: Vector3, raised: bool, ground: Callable) -> PackedVector3Array:
	LapSpy_street_dressing.lap("street_dressing:115")
	var within := inward / Vector3(plot.x, 1.0, plot.y)
	LapSpy_street_dressing.lap("street_dressing:116")
	var lip := at + within * (SIDEWALK_WIDTH - CURB_WIDTH * 0.5)
	LapSpy_street_dressing.lap("street_dressing:117")
	var toe := at + within * (SIDEWALK_WIDTH + CURB_WIDTH * 0.5)
	LapSpy_street_dressing.lap("street_dressing:118")
	if lane.y > 0.0:
		LapSpy_street_dressing.lap("street_dressing:119")
		var across := 2 if lane.w > 0.5 else 0
		LapSpy_street_dressing.lap("street_dressing:120")
		if is_equal_approx(absf(at[across]), HALF) and absf(inward[across]) > 0.99:
			LapSpy_street_dressing.lap("street_dressing:121")
			var wide := plot.y if across == 2 else plot.x
			LapSpy_street_dressing.lap("street_dressing:122")
			var side := int(lane.w) + (0 if at[across] < 0.0 else 2)
			LapSpy_street_dressing.lap("street_dressing:123")
			var edge := flank_edge(profile, lane, bend, side, toe[2 - across], plot)
			LapSpy_street_dressing.lap("street_dressing:124")
			toe[across] = signf(at[across]) * edge / wide
			LapSpy_street_dressing.lap("street_dressing:125")
			lip[across] = signf(at[across]) * (edge + CURB_WIDTH) / wide
	LapSpy_street_dressing.lap("street_dressing:126")
	var at_height: float = ground.call(at)
	LapSpy_street_dressing.lap("street_dressing:127")
	var lip_height: float = ground.call(lip)
	LapSpy_street_dressing.lap("street_dressing:128")
	var toe_height: float = ground.call(toe)
	LapSpy_street_dressing.lap("street_dressing:129")
	at.y = at_height
	LapSpy_street_dressing.lap("street_dressing:130")
	lip.y = lip_height
	LapSpy_street_dressing.lap("street_dressing:131")
	toe.y = toe_height
	LapSpy_street_dressing.lap("street_dressing:132")
	if raised:
		LapSpy_street_dressing.lap("street_dressing:133")
		var between := PackedFloat32Array()
		LapSpy_street_dressing.lap("street_dressing:134")
		for step: int in range(1, ACROSS_STEPS):
			LapSpy_street_dressing.lap("street_dressing:135")
			var here: float = ground.call(at.lerp(lip, float(step) / ACROSS_STEPS))
			LapSpy_street_dressing.lap("street_dressing:136")
			between.append(here)
		LapSpy_street_dressing.lap("street_dressing:137")
		var over := swell(at.y, between, lip.y)
		LapSpy_street_dressing.lap("street_dressing:138")
		at.y += over
		LapSpy_street_dressing.lap("street_dressing:139")
		lip.y += over
	LapSpy_street_dressing.lap("street_dressing:140")
	if raised and loose:
		LapSpy_street_dressing.lap("street_dressing:141")
		return PackedVector3Array([at, at + Vector3.UP * 0.075, lip + Vector3.UP * 0.05, lip + Vector3.UP * 0.05, toe, toe])
	LapSpy_street_dressing.lap("street_dressing:142")
	var slab := Vector3.UP * (SIDEWALK_HEIGHT if raised else 0.0)
	LapSpy_street_dressing.lap("street_dressing:143")
	var curb := Vector3.UP * (CURB_HEIGHT if raised else 0.0)
	LapSpy_street_dressing.lap("street_dressing:144")
	return PackedVector3Array([at, at + slab, lip + slab, lip + curb, toe + curb, toe])

static func swell(from: float, between: PackedFloat32Array, to: float) -> float:
	LapSpy_street_dressing.lap("street_dressing:147")
	var over := 0.0
	LapSpy_street_dressing.lap("street_dressing:148")
	for step: int in range(between.size()):
		LapSpy_street_dressing.lap("street_dressing:149")
		over = maxf(over, between[step] - lerpf(from, to, float(step + 1) / (between.size() + 1)))
	LapSpy_street_dressing.lap("street_dressing:150")
	return over

static func slab_line(ground: MapRoomView, edge_points: PackedVector3Array, steps: int) -> PackedVector3Array:
	LapSpy_street_dressing.lap("street_dressing:153")
	var from := edge_points[1]
	LapSpy_street_dressing.lap("street_dressing:154")
	var to := edge_points[2]
	LapSpy_street_dressing.lap("street_dressing:155")
	var over_from := from.y - DrawnGround.in_room(ground, from)
	LapSpy_street_dressing.lap("street_dressing:156")
	var over_to := to.y - DrawnGround.in_room(ground, to)
	LapSpy_street_dressing.lap("street_dressing:157")
	var line := PackedVector3Array()
	LapSpy_street_dressing.lap("street_dressing:158")
	for step: int in range(steps + 1):
		LapSpy_street_dressing.lap("street_dressing:159")
		var part := float(step) / steps
		LapSpy_street_dressing.lap("street_dressing:160")
		var at := from.lerp(to, part)
		LapSpy_street_dressing.lap("street_dressing:161")
		at.y = DrawnGround.in_room(ground, at) + lerpf(over_from, over_to, part)
		LapSpy_street_dressing.lap("street_dressing:162")
		line.append(at)
	LapSpy_street_dressing.lap("street_dressing:163")
	return line

static func strip(walk: SurfaceTool, curb: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, tone: float = 1.0, ground: MapRoomView = null) -> void:
	LapSpy_street_dressing.lap("street_dressing:166")
	walk.set_color(Color(tone, tone, tone, 1))
	LapSpy_street_dressing.lap("street_dressing:167")
	curb.set_color(Color(tone, tone, tone, 1))
	LapSpy_street_dressing.lap("street_dressing:168")
	var across := a[5] - a[0] + b[5] - b[0]
	LapSpy_street_dressing.lap("street_dressing:169")
	across.y = 0.0
	LapSpy_street_dressing.lap("street_dressing:170")
	_quad(walk, a[0], b[0], b[1], a[1], -across)
	LapSpy_street_dressing.lap("street_dressing:171")
	if ground == null:
		LapSpy_street_dressing.lap("street_dressing:172")
		_quad(walk, a[1], b[1], b[2], a[2], Vector3.UP)
	else:
		LapSpy_street_dressing.lap("street_dressing:174")
		var steps := maxi(1, ceili(maxf(a[1].distance_to(a[2]), b[1].distance_to(b[2])) / SLAB_REACH))
		LapSpy_street_dressing.lap("street_dressing:175")
		var near := slab_line(ground, a, steps)
		LapSpy_street_dressing.lap("street_dressing:176")
		var far := slab_line(ground, b, steps)
		LapSpy_street_dressing.lap("street_dressing:177")
		for step: int in range(steps):
			LapSpy_street_dressing.lap("street_dressing:178")
			_quad(walk, near[step], far[step], far[step + 1], near[step + 1], Vector3.UP)
	LapSpy_street_dressing.lap("street_dressing:179")
	_quad(curb, a[2], b[2], b[3], a[3], -across)
	LapSpy_street_dressing.lap("street_dressing:180")
	_quad(curb, a[3], b[3], b[4], a[4], Vector3.UP)
	LapSpy_street_dressing.lap("street_dressing:181")
	_quad(curb, a[4], b[4], b[5], a[5], across)

static func smooth_run(view: MapRoomView, start: Vector3, finish: Vector3, length: float) -> bool:
	LapSpy_street_dressing.lap("street_dressing:184")
	var steps := maxi(2, roundi(length / BLOCK) * 2)
	LapSpy_street_dressing.lap("street_dressing:185")
	var last := DrawnGround.in_room(view, start)
	LapSpy_street_dressing.lap("street_dressing:186")
	var middle := last
	LapSpy_street_dressing.lap("street_dressing:187")
	for step: int in range(1, steps + 1):
		LapSpy_street_dressing.lap("street_dressing:188")
		var here := DrawnGround.in_room(view, start.lerp(finish, float(step) / steps))
		LapSpy_street_dressing.lap("street_dressing:189")
		if step % 2 == 0:
			LapSpy_street_dressing.lap("street_dressing:190")
			if absf(middle - (last + here) * 0.5) > SWELL_MOST:
				LapSpy_street_dressing.lap("street_dressing:191")
				return false
			LapSpy_street_dressing.lap("street_dressing:192")
			last = here
		else:
			LapSpy_street_dressing.lap("street_dressing:194")
			middle = here
	LapSpy_street_dressing.lap("street_dressing:195")
	return true

static func laid_run(view: MapRoomView, walk: SurfaceTool, curb: SurfaceTool, start: Vector3, finish: Vector3,
		start_dir: Vector3, end_dir: Vector3) -> void:
	LapSpy_street_dressing.lap("street_dressing:199")
	var plot := breadth(view.catalogue_of(), view.id)
	LapSpy_street_dressing.lap("street_dressing:200")
	var length := ((finish - start) * Vector3(plot.x, 1.0, plot.y)).length()
	LapSpy_street_dressing.lap("street_dressing:201")
	var blocks := maxi(1, roundi(length / (BLOCK if smooth_run(view, start, finish, length) else BLOCK / 3.0)))
	# A complete run needs a vertex at its narrowest point, even when
	# the nominal slab length would leave one slab across the middle.
	LapSpy_street_dressing.lap("street_dressing:204")
	if is_equal_approx(start.distance_to(finish), Grid.SIZE) and HouseKitCrown.street_widths(view.id).y > 0.0:
		LapSpy_street_dressing.lap("street_dressing:205")
		blocks += blocks % 2
	LapSpy_street_dressing.lap("street_dressing:206")
	var previous := section(view, start, start_dir, true)
	LapSpy_street_dressing.lap("street_dressing:207")
	var loose := paving_of(view) in ["earth", "sand"]
	LapSpy_street_dressing.lap("street_dressing:208")
	var ground: MapRoomView = view if lane_bend(view.catalogue_of(), view.id) != Vector2.ZERO else null
	LapSpy_street_dressing.lap("street_dressing:209")
	var seed := (view.id + str(start)).hash()
	LapSpy_street_dressing.lap("street_dressing:210")
	for i: int in range(blocks):
		LapSpy_street_dressing.lap("street_dressing:211")
		var tone := 0.81 + 0.19 * float(hash(seed + i) & 255) / 255.0
		LapSpy_street_dressing.lap("street_dressing:212")
		var last := i == blocks - 1
		LapSpy_street_dressing.lap("street_dressing:213")
		var cut := float(i + 1) / blocks
		LapSpy_street_dressing.lap("street_dressing:214")
		var stop := cut if last or loose else cut - 0.023 / length
		LapSpy_street_dressing.lap("street_dressing:215")
		var edge := section(view, start.lerp(finish, stop), start_dir.lerp(end_dir, stop), true)
		LapSpy_street_dressing.lap("street_dressing:216")
		strip(walk, curb, previous, edge, 1.0 if loose else tone, ground)
		LapSpy_street_dressing.lap("street_dressing:217")
		if loose:
			LapSpy_street_dressing.lap("street_dressing:218")
			previous = edge
		elif not last:
			LapSpy_street_dressing.lap("street_dressing:220")
			var joint := section(view, start.lerp(finish, cut), start_dir.lerp(end_dir, cut), true)
			LapSpy_street_dressing.lap("street_dressing:221")
			for index: int in range(1, 5):
				LapSpy_street_dressing.lap("street_dressing:222")
				joint[index].y -= 0.014
			LapSpy_street_dressing.lap("street_dressing:223")
			strip(walk, curb, edge, joint, 0.48, ground)
			LapSpy_street_dressing.lap("street_dressing:224")
			var next := cut + 0.023 / length
			LapSpy_street_dressing.lap("street_dressing:225")
			previous = section(view, start.lerp(finish, next), start_dir.lerp(end_dir, next), true)
			LapSpy_street_dressing.lap("street_dressing:226")
			strip(walk, curb, joint, previous, 0.65, ground)


static func front_runs(face: Dictionary, tangent: Vector3, long: float = 1.0) -> Array[Vector2]:
	LapSpy_street_dressing.lap("street_dressing:230")
	var half := Grid.SIZE * 0.5
	LapSpy_street_dressing.lap("street_dressing:231")
	if face.is_empty():
		LapSpy_street_dressing.lap("street_dressing:232")
		return [Vector2(-half, half)]
	LapSpy_street_dressing.lap("street_dressing:233")
	var middle := WayObject.window_transform(face).origin.dot(tangent)
	LapSpy_street_dressing.lap("street_dressing:234")
	var clearance := TypedRead.num(TypedRead.dict(face, "window"), "width") * 0.5 + CURB_WIDTH
	LapSpy_street_dressing.lap("street_dressing:235")
	clearance /= long
	LapSpy_street_dressing.lap("street_dressing:236")
	var runs: Array[Vector2] = []
	LapSpy_street_dressing.lap("street_dressing:237")
	if middle - clearance > -half + RUN_MIN / long:
		LapSpy_street_dressing.lap("street_dressing:238")
		runs.append(Vector2(-half, middle - clearance))
	LapSpy_street_dressing.lap("street_dressing:239")
	if middle + clearance < half - RUN_MIN / long:
		LapSpy_street_dressing.lap("street_dressing:240")
		runs.append(Vector2(middle + clearance, half))
	LapSpy_street_dressing.lap("street_dressing:241")
	return runs


static func _runs(catalogue: MapCatalogue, id: String, side: int, placing := false) -> Array[Vector2]:
	LapSpy_street_dressing.lap("street_dressing:245")
	var direction := Grid.SIDES[side]
	LapSpy_street_dressing.lap("street_dressing:246")
	var face := {}
	LapSpy_street_dressing.lap("street_dressing:247")
	var kept := HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, id, direction), id)
	LapSpy_street_dressing.lap("street_dressing:248")
	if (placing or not kept) and not catalogue.room_table.leads(id, direction).is_empty():
		LapSpy_street_dressing.lap("street_dressing:249")
		face = HouseDoor.entry_face(catalogue, id, direction)
		LapSpy_street_dressing.lap("street_dressing:250")
		var far := TypedRead.text(face, "far")
		LapSpy_street_dressing.lap("street_dressing:251")
		if far.is_empty() or BakedRooms.sky(catalogue, far) != BakedRooms.ROOFED:
			LapSpy_street_dressing.lap("street_dressing:252")
			return []
		LapSpy_street_dressing.lap("street_dressing:253")
		if catalogue.layout.frame_of(far) != catalogue.layout.frame_of(id):
			LapSpy_street_dressing.lap("street_dressing:254")
			return []
	LapSpy_street_dressing.lap("street_dressing:255")
	var tangent := Vector3.RIGHT if side % 2 else Vector3.BACK
	LapSpy_street_dressing.lap("street_dressing:256")
	var long := breadth(catalogue, id)[1 - side % 2]
	LapSpy_street_dressing.lap("street_dressing:257")
	var runs := front_runs(face, tangent, long)
	LapSpy_street_dressing.lap("street_dressing:258")
	return shared_runs(runs, front_runs(painted_before(catalogue, id, side), tangent, long)) if placing else runs

static func painted_before(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	LapSpy_street_dressing.lap("street_dressing:261")
	var finishes := BuildingIndex.resolved(catalogue, "finishes")
	LapSpy_street_dressing.lap("street_dressing:262")
	for other: String in catalogue.layout.beside(id, side):
		LapSpy_street_dressing.lap("street_dressing:263")
		var wide := HouseWays.painted_leaf(TypedRead.dict(TypedRead.dict(finishes, other), "plan"), other, (side + 2) % 4)
		LapSpy_street_dressing.lap("street_dressing:264")
		if wide <= 0.0:
			LapSpy_street_dressing.lap("street_dressing:265")
			wide = HouseKitRoofs.painted_leaf(catalogue.layout, other, (side + 2) % 4)
		LapSpy_street_dressing.lap("street_dressing:266")
		if wide > 0.0:
			LapSpy_street_dressing.lap("street_dressing:267")
			var apart := (catalogue.layout.centre_of(other) - catalogue.layout.centre_of(id)) * Grid.SIZE / breadth(catalogue, id)
			LapSpy_street_dressing.lap("street_dressing:268")
			return {"window": {"at": [apart.x, apart.y], "width": wide}}
	LapSpy_street_dressing.lap("street_dressing:269")
	return {}

static func shared_runs(runs: Array[Vector2], others: Array[Vector2]) -> Array[Vector2]:
	LapSpy_street_dressing.lap("street_dressing:272")
	var shared: Array[Vector2] = []
	LapSpy_street_dressing.lap("street_dressing:273")
	for run: Vector2 in runs:
		LapSpy_street_dressing.lap("street_dressing:274")
		for other: Vector2 in others:
			LapSpy_street_dressing.lap("street_dressing:275")
			var both := Vector2(maxf(run.x, other.x), minf(run.y, other.y))
			LapSpy_street_dressing.lap("street_dressing:276")
			if both.x < both.y:
				LapSpy_street_dressing.lap("street_dressing:277")
				shared.append(both)
	LapSpy_street_dressing.lap("street_dressing:278")
	return shared

static func is_street(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_street_dressing.lap("street_dressing:281")
	return catalogue.layout.terrain_of(id) == "CITY" and BakedRooms.sky(catalogue, id) == BakedRooms.OPEN \
		and not catalogue.layout.is_bridge(id) and not BakedRooms.flag(catalogue, id, "natural_city") \
		and PropLooks.bridge_room(OverlayKeys.stable_key(catalogue, id)).get("kind") != "embankment"

static func reaches(runs: Array, end: int) -> bool:
	LapSpy_street_dressing.lap("street_dressing:286")
	for run: Vector2 in runs:
		LapSpy_street_dressing.lap("street_dressing:287")
		if (run.x == -HALF if end < 2 else run.y == HALF):
			LapSpy_street_dressing.lap("street_dressing:288")
			return true
	LapSpy_street_dressing.lap("street_dressing:289")
	return false

static func _incoming(catalogue: MapCatalogue, id: String, across: int, along: int) -> bool:
	LapSpy_street_dressing.lap("street_dressing:292")
	var targets := catalogue.room_table.leads(id, Grid.SIDES[across])
	LapSpy_street_dressing.lap("street_dressing:293")
	for other: String in catalogue.layout.beside(id, across):
		LapSpy_street_dressing.lap("street_dressing:294")
		if other in targets and is_street(catalogue, other) and reaches(_runs(catalogue, other, along), (across + 2) % 4):
			LapSpy_street_dressing.lap("street_dressing:295")
			return true
	LapSpy_street_dressing.lap("street_dressing:296")
	return false

# The shell and its street edge read the same resolved floor. A room's
# floor takes precedence over the street inherited from its area.
static func paving_of(view: MapRoomView) -> String:
	LapSpy_street_dressing.lap("street_dressing:301")
	if view.shell_facts == null:
		LapSpy_street_dressing.lap("street_dressing:302")
		return ""
	LapSpy_street_dressing.lap("street_dressing:303")
	var look := view.shell_facts.floor
	LapSpy_street_dressing.lap("street_dressing:304")
	var floor := TypedRead.text(look, RoomMaterials.FLOOR)
	LapSpy_street_dressing.lap("street_dressing:305")
	return TypedRead.text(look, RoomMaterials.STREET) if floor.is_empty() else floor

static func side_ground(view: MapRoomView, side: int) -> Material:
	LapSpy_street_dressing.lap("street_dressing:308")
	var catalogue := view.catalogue_of()
	LapSpy_street_dressing.lap("street_dressing:309")
	if is_street(catalogue, view.id) and not (pavement_runs(view.id, catalogue)[side] as Array).is_empty():
		LapSpy_street_dressing.lap("street_dressing:310")
		var finish := edge_finish(paving_of(view), false)
		LapSpy_street_dressing.lap("street_dressing:311")
		return HouseScans.shared_for(finish[0], finish[1])
	LapSpy_street_dressing.lap("street_dressing:312")
	return RoomAttach.floor_look(view)

static func edge_material(surface: String, curb: bool, shader: Shader = HouseScans.RELIEF_SHADER) -> Material:
	LapSpy_street_dressing.lap("street_dressing:315")
	var finish := edge_finish(surface, curb)
	LapSpy_street_dressing.lap("street_dressing:316")
	return HouseScans.material_for(finish[0], finish[1], shader)

static func edge_finish(surface: String, curb: bool) -> PackedStringArray:
	LapSpy_street_dressing.lap("street_dressing:319")
	match surface:
		"gravel":
			LapSpy_street_dressing.lap("street_dressing:321")
			return ["stone", "d7d0bc"] if curb else ["earth", "c4bcaa"]
		"earth":
			LapSpy_street_dressing.lap("street_dressing:323")
			return ["earth", "80674b" if curb else "917859"]
		"sand":
			LapSpy_street_dressing.lap("street_dressing:325")
			return ["earth", "b3a17d" if curb else "c7b690"]
		"planks":
			LapSpy_street_dressing.lap("street_dressing:327")
			return ["timber", "705339"] if curb else ["boards", "886a49"]
	LapSpy_street_dressing.lap("street_dressing:328")
	return ["cut_stone", "625f59" if curb else "6e6b64"]

const FENCES := "res://data/house_kit/street_fences.json"

static func fence_side(catalogue: MapCatalogue, edge: String, room: String) -> int:
	LapSpy_street_dressing.lap("street_dressing:333")
	var layout := catalogue.layout
	LapSpy_street_dressing.lap("street_dressing:334")
	var found := -1
	LapSpy_street_dressing.lap("street_dressing:335")
	var faces := SidePieces.sides_of(edge)
	LapSpy_street_dressing.lap("street_dressing:336")
	if faces.size() != 2:
		LapSpy_street_dressing.lap("street_dressing:337")
		return -1
	LapSpy_street_dressing.lap("street_dressing:338")
	for face: Array in faces:
		LapSpy_street_dressing.lap("street_dressing:339")
		var id := str(face[0])
		LapSpy_street_dressing.lap("street_dressing:340")
		var side := TypedRead.int_val(face[1])
		LapSpy_street_dressing.lap("street_dressing:341")
		if side < 0 or not layout.room_table.has(id) or not is_equal_approx(layout.scale_of(id), 1.0) or BakedRooms.sky(catalogue, id) != BakedRooms.OPEN:
			LapSpy_street_dressing.lap("street_dressing:342")
			return -1
		LapSpy_street_dressing.lap("street_dressing:343")
		if not catalogue.room_table.leads(id, Grid.SIDES[side]).is_empty():
			LapSpy_street_dressing.lap("street_dressing:344")
			return -1
		LapSpy_street_dressing.lap("street_dressing:345")
		if id == room:
			LapSpy_street_dressing.lap("street_dressing:346")
			found = side
	LapSpy_street_dressing.lap("street_dressing:347")
	var near := TypedRead.int_val(faces[0][1])
	LapSpy_street_dressing.lap("street_dressing:348")
	if near != (TypedRead.int_val(faces[1][1]) + 2) % 4 \
			or RectIndex.stretch_between(layout.rect_of(str(faces[0][0])), layout.rect_of(str(faces[1][0])), near) == Vector2.ZERO:
		LapSpy_street_dressing.lap("street_dressing:350")
		return -1
	LapSpy_street_dressing.lap("street_dressing:351")
	return found

static func fenced(catalogue: MapCatalogue, room: String, side: int, fences: Dictionary = JsonFile.fixed(FENCES)) -> bool:
	LapSpy_street_dressing.lap("street_dressing:354")
	for edge: String in fences:
		LapSpy_street_dressing.lap("street_dressing:355")
		if TypedRead.num(TypedRead.dict(fences, edge), "height") > 0.0 and fence_side(catalogue, edge, room) == side:
			LapSpy_street_dressing.lap("street_dressing:356")
			return true
	LapSpy_street_dressing.lap("street_dressing:357")
	return false

static func replaces_fence(catalogue: MapCatalogue, room: String, at: Vector3) -> bool:
	LapSpy_street_dressing.lap("street_dressing:360")
	var fences: Dictionary = JsonFile.fixed(FENCES)
	LapSpy_street_dressing.lap("street_dressing:361")
	for edge: String in fences:
		LapSpy_street_dressing.lap("street_dressing:362")
		if TypedRead.num(TypedRead.dict(fences, edge), "height") <= 0.0:
			LapSpy_street_dressing.lap("street_dressing:363")
			continue
		LapSpy_street_dressing.lap("street_dressing:364")
		var side := fence_side(catalogue, edge, room)
		LapSpy_street_dressing.lap("street_dressing:365")
		if side < 0:
			LapSpy_street_dressing.lap("street_dressing:366")
			continue
		LapSpy_street_dressing.lap("street_dressing:367")
		var across := breadth(catalogue, room)[side % 2]
		LapSpy_street_dressing.lap("street_dressing:368")
		if at.dot(RectIndex.side_normal(side)) >= HALF - SIDEWALK_WIDTH / across - CURB_WIDTH / across:
			LapSpy_street_dressing.lap("street_dressing:369")
			return true
	LapSpy_street_dressing.lap("street_dressing:370")
	return false

static func flank_is_open(view: MapRoomView, lane: Vector4, at: Vector3) -> bool:
	LapSpy_street_dressing.lap("street_dressing:373")
	var across := 2 if lane.w > 0.5 else 0
	LapSpy_street_dressing.lap("street_dressing:374")
	var catalogue := view.catalogue_of()
	LapSpy_street_dressing.lap("street_dressing:375")
	if catalogue == null or not is_equal_approx(absf(at[2 - across]), HALF):
		LapSpy_street_dressing.lap("street_dressing:376")
		return false
	LapSpy_street_dressing.lap("street_dressing:377")
	var first := 1 if lane.w > 0.5 else 0
	LapSpy_street_dressing.lap("street_dressing:378")
	return pavement_runs(view.id, catalogue)[first if at[across] < 0.0 else first + 2].is_empty()

static func open_edge(profile: Vector4, side: int, across: float = 1.0) -> float:
	LapSpy_street_dressing.lap("street_dressing:381")
	if profile.y <= 0.0:
		LapSpy_street_dressing.lap("street_dressing:382")
		return HALF * across - SIDEWALK_WIDTH - CURB_WIDTH * 0.5
	LapSpy_street_dressing.lap("street_dressing:383")
	return lane_edge(profile, HALF if side >= 2 else -HALF, across)

static func way_on(catalogue: MapCatalogue, id: String, side: int, placing := false) -> Dictionary:
	LapSpy_street_dressing.lap("street_dressing:386")
	var face := HouseDoor.entry_face(catalogue, id, Grid.SIDES[side]) if placing else HouseDoor.known_face(catalogue, id, Grid.SIDES[side])
	LapSpy_street_dressing.lap("street_dressing:387")
	var far := TypedRead.text(face, "far")
	LapSpy_street_dressing.lap("street_dressing:388")
	if far.is_empty() or catalogue.layout.frame_of(far) != catalogue.layout.frame_of(id) or not is_street(catalogue, far):
		LapSpy_street_dressing.lap("street_dressing:389")
		return face
	LapSpy_street_dressing.lap("street_dressing:390")
	var kind := TypedRead.text(WayRecords.side_row(catalogue, id, Grid.SIDES[side]), "kind")
	LapSpy_street_dressing.lap("street_dressing:391")
	if not kind.is_empty() and kind != "open":
		LapSpy_street_dressing.lap("street_dressing:392")
		return face
	LapSpy_street_dressing.lap("street_dressing:393")
	var beyond := HouseKitCrown.street_widths(far)
	LapSpy_street_dressing.lap("street_dressing:394")
	if beyond.y > 0.0 and side % 2 == int(beyond.w):
		LapSpy_street_dressing.lap("street_dressing:395")
		return face
	LapSpy_street_dressing.lap("street_dressing:396")
	var window := TypedRead.dict(face, "window").duplicate()
	LapSpy_street_dressing.lap("street_dressing:397")
	window["width"] = maxf(TypedRead.num(window, "width"), open_edge(beyond, (side + 2) % 4, breadth(catalogue, far)[1 - side % 2]) * 2.0)
	LapSpy_street_dressing.lap("street_dressing:398")
	var whole := face.duplicate()
	LapSpy_street_dressing.lap("street_dressing:399")
	whole["window"] = window
	LapSpy_street_dressing.lap("street_dressing:400")
	return whole

static func pavement_runs(id: String, catalogue: MapCatalogue, placing := false) -> Array[Array]:
	LapSpy_street_dressing.lap("street_dressing:403")
	var runs: Array[Array] = []
	LapSpy_street_dressing.lap("street_dressing:404")
	var lane := HouseKitCrown.street_widths(id)
	LapSpy_street_dressing.lap("street_dressing:405")
	for side: int in range(4):
		LapSpy_street_dressing.lap("street_dressing:406")
		if lane.y > 0.0 and side % 2 == int(lane.w):
			LapSpy_street_dressing.lap("street_dressing:407")
			var face := way_on(catalogue, id, side, placing)
			LapSpy_street_dressing.lap("street_dressing:408")
			if not face.is_empty() and not TypedRead.flag(face, "secret"):
				LapSpy_street_dressing.lap("street_dressing:409")
				runs.append(front_runs(face, Vector3.RIGHT if side % 2 else Vector3.BACK, breadth(catalogue, id)[1 - side % 2]))
				LapSpy_street_dressing.lap("street_dressing:410")
				continue
		LapSpy_street_dressing.lap("street_dressing:411")
		runs.append(_runs(catalogue, id, side, placing))
	LapSpy_street_dressing.lap("street_dressing:412")
	return runs

# Reserve the post's whole foot on the flat part of the walk. Avoid
# ramps, corner mitres and the central path to each doorway.
static func lamp_sites(run: Vector2, radius: float, long: float = 1.0) -> Array[float]:
	LapSpy_street_dressing.lap("street_dressing:417")
	var low := maxf(-HALF + RUN_MIN / long, run.x + DROP_LENGTH / long + radius / long)
	LapSpy_street_dressing.lap("street_dressing:418")
	var high := minf(HALF - RUN_MIN / long, run.y - DROP_LENGTH / long - radius / long)
	LapSpy_street_dressing.lap("street_dressing:419")
	var sites: Array[float] = []
	LapSpy_street_dressing.lap("street_dressing:420")
	if low > high or 2.0 * radius > SIDEWALK_WIDTH - CURB_WIDTH * 0.5:
		LapSpy_street_dressing.lap("street_dressing:421")
		return sites
	LapSpy_street_dressing.lap("street_dressing:422")
	for along: float in [low, high, (low + high) * 0.5]:
		LapSpy_street_dressing.lap("street_dressing:423")
		if not sites.has(along):
			LapSpy_street_dressing.lap("street_dressing:424")
			sites.append(along)
	LapSpy_street_dressing.lap("street_dressing:425")
	return sites

static func lamp_edge(profile: Dictionary, lane: Vector4, bend: Vector2, side: int, along: float, reach: float, plot: Vector2) -> float:
	LapSpy_street_dressing.lap("street_dressing:428")
	if lane.y <= 0.0 or side % 2 != int(lane.w):
		LapSpy_street_dressing.lap("street_dressing:429")
		return ordinary_edge(plot[side % 2])
	LapSpy_street_dressing.lap("street_dressing:430")
	return maxf(flank_edge(profile, lane, bend, side, along - reach, plot), flank_edge(profile, lane, bend, side, along + reach, plot))

static func post_slot(id: String, view: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, taken: Array[Vector3], preferred: Dictionary) -> Dictionary:
	LapSpy_street_dressing.lap("street_dressing:433")
	var runs := pavement_runs(id, catalogue, true)
	LapSpy_street_dressing.lap("street_dressing:434")
	if runs.all(func(side: Array) -> bool: return side.is_empty()):
		LapSpy_street_dressing.lap("street_dressing:435")
		return preferred
	LapSpy_street_dressing.lap("street_dressing:436")
	var lane := HouseKitCrown.street_widths(id)
	LapSpy_street_dressing.lap("street_dressing:437")
	var profile := HouseKitCrown.street_profile(id)
	LapSpy_street_dressing.lap("street_dressing:438")
	var bend := lane_bend(catalogue, id)
	LapSpy_street_dressing.lap("street_dressing:439")
	var plot := breadth(catalogue, id)
	LapSpy_street_dressing.lap("street_dressing:440")
	var radius := TypedRead.num(spec, "footprint")
	LapSpy_street_dressing.lap("street_dressing:441")
	var target: Vector3 = preferred.get("position", Vector3.ZERO)
	LapSpy_street_dressing.lap("street_dressing:442")
	var nearest := INF
	LapSpy_street_dressing.lap("street_dressing:443")
	var result := {}
	LapSpy_street_dressing.lap("street_dressing:444")
	var level := 0.06 if view != null and paving_of(view) in ["earth", "sand"] else SIDEWALK_HEIGHT
	LapSpy_street_dressing.lap("street_dressing:445")
	if view != null and village_lane(BakedRooms.word(catalogue, id, "culture"), paving_of(view)):
		LapSpy_street_dressing.lap("street_dressing:446")
		level = 0.0
	LapSpy_street_dressing.lap("street_dressing:447")
	for side: int in range(4):
		LapSpy_street_dressing.lap("street_dressing:448")
		var normal: Vector3 = RectIndex.side_normal(side)
		LapSpy_street_dressing.lap("street_dressing:449")
		var tangent: Vector3 = RectIndex.side_normal(3 - side % 2)
		LapSpy_street_dressing.lap("street_dressing:450")
		var long := plot[1 - side % 2]
		LapSpy_street_dressing.lap("street_dressing:451")
		var across := HALF * plot[side % 2]
		LapSpy_street_dressing.lap("street_dressing:452")
		for run: Vector2 in runs[side]:
			LapSpy_street_dressing.lap("street_dressing:453")
			for along: float in lamp_sites(run, radius, long):
				LapSpy_street_dressing.lap("street_dressing:454")
				var edge := lamp_edge(profile, lane, bend, side, along, radius / long, plot)
				LapSpy_street_dressing.lap("street_dressing:455")
				var reach := maxf(across - 1.1, edge + CURB_WIDTH + radius + 0.08)
				LapSpy_street_dressing.lap("street_dressing:456")
				if reach + radius > across - 0.5:
					LapSpy_street_dressing.lap("street_dressing:457")
					continue
				LapSpy_street_dressing.lap("street_dressing:458")
				var at := normal * reach / plot[side % 2] + tangent * along + Vector3.UP * level
				LapSpy_street_dressing.lap("street_dressing:459")
				var distance := target.distance_squared_to(at)
				LapSpy_street_dressing.lap("street_dressing:460")
				var slot := {"position": at, "yaw": PropSlots.facing(-normal), "side": side}
				LapSpy_street_dressing.lap("street_dressing:461")
				if distance >= nearest or not PropSlots.unoccupied(at, radius, taken):
					LapSpy_street_dressing.lap("street_dressing:462")
					continue
				LapSpy_street_dressing.lap("street_dressing:463")
				if view == null or PropSlots.usable(view, slot, spec, taken):
					LapSpy_street_dressing.lap("street_dressing:464")
					result = slot
					LapSpy_street_dressing.lap("street_dressing:465")
					nearest = distance
	LapSpy_street_dressing.lap("street_dressing:466")
	return result

static func village_lane(culture: String, paving: String) -> bool:
	LapSpy_street_dressing.lap("street_dressing:469")
	return culture == "hobbit" and paving in LOOSE

static func flower_border(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_street_dressing.lap("street_dressing:472")
	if not NatureKit.available():
		LapSpy_street_dressing.lap("street_dressing:473")
		return
	LapSpy_street_dressing.lap("street_dressing:474")
	var plot := breadth(catalogue, view.id)
	LapSpy_street_dressing.lap("street_dressing:475")
	var runs := pavement_runs(view.id, catalogue)
	LapSpy_street_dressing.lap("street_dressing:476")
	var rng := RandomNumberGenerator.new()
	LapSpy_street_dressing.lap("street_dressing:477")
	rng.seed = (view.id + ":flowers").hash()
	LapSpy_street_dressing.lap("street_dressing:478")
	var beds: Dictionary[String, Array] = {}
	LapSpy_street_dressing.lap("street_dressing:479")
	for side: int in range(4):
		LapSpy_street_dressing.lap("street_dressing:480")
		var normal: Vector3 = view.normals[side]
		LapSpy_street_dressing.lap("street_dressing:481")
		var tangent: Vector3 = view.normals[3 - side % 2]
		LapSpy_street_dressing.lap("street_dressing:482")
		var long := plot[1 - side % 2]
		LapSpy_street_dressing.lap("street_dressing:483")
		for run: Vector2 in runs[side]:
			LapSpy_street_dressing.lap("street_dressing:484")
			if run.x <= -HALF and run.y >= HALF and not catalogue.room_table.leads(view.id, Grid.SIDES[side]).is_empty():
				LapSpy_street_dressing.lap("street_dressing:485")
				continue
			LapSpy_street_dressing.lap("street_dressing:486")
			var along := run.x * long + FLOWER_STEP
			LapSpy_street_dressing.lap("street_dressing:487")
			while along < run.y * long - FLOWER_STEP:
				LapSpy_street_dressing.lap("street_dressing:488")
				var deep := 0.25 + rng.randf() * FLOWER_BAND
				LapSpy_street_dressing.lap("street_dressing:489")
				var at := normal * (HALF - deep / plot[side % 2]) + tangent * (along / long)
				LapSpy_street_dressing.lap("street_dressing:490")
				at.y = DrawnGround.in_room(view, at)
				LapSpy_street_dressing.lap("street_dressing:491")
				var kind := FLOWERS[rng.randi() % FLOWERS.size()]
				LapSpy_street_dressing.lap("street_dressing:492")
				if not beds.has(kind):
					LapSpy_street_dressing.lap("street_dressing:493")
					beds[kind] = []
				LapSpy_street_dressing.lap("street_dressing:494")
				beds[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), at))
				LapSpy_street_dressing.lap("street_dressing:495")
				along += FLOWER_STEP * rng.randf_range(0.6, 1.5)
	LapSpy_street_dressing.lap("street_dressing:496")
	if beds.is_empty():
		LapSpy_street_dressing.lap("street_dressing:497")
		return
	LapSpy_street_dressing.lap("street_dressing:498")
	var holder := Node3D.new()
	LapSpy_street_dressing.lap("street_dressing:499")
	holder.name = "FlowerBorder"
	LapSpy_street_dressing.lap("street_dressing:500")
	view.add_child(holder)
	LapSpy_street_dressing.lap("street_dressing:501")
	for kind: String in beds:
		LapSpy_street_dressing.lap("street_dressing:502")
		var mesh := NatureMeshes.mesh(kind)
		LapSpy_street_dressing.lap("street_dressing:503")
		if mesh == null:
			LapSpy_street_dressing.lap("street_dressing:504")
			continue
		LapSpy_street_dressing.lap("street_dressing:505")
		var many := MultiMesh.new()
		LapSpy_street_dressing.lap("street_dressing:506")
		many.transform_format = MultiMesh.TRANSFORM_3D
		LapSpy_street_dressing.lap("street_dressing:507")
		many.mesh = mesh
		LapSpy_street_dressing.lap("street_dressing:508")
		many.instance_count = beds[kind].size()
		LapSpy_street_dressing.lap("street_dressing:509")
		var poses: Array[Transform3D] = []
		LapSpy_street_dressing.lap("street_dressing:510")
		poses.assign(beds[kind])
		LapSpy_street_dressing.lap("street_dressing:511")
		for index: int in range(poses.size()):
			LapSpy_street_dressing.lap("street_dressing:512")
			many.set_instance_transform(index, Placement.base_on_origin(poses[index], mesh.get_aabb()))
		LapSpy_street_dressing.lap("street_dressing:513")
		var node: MultiMeshInstance3D = DrawReach.batch(many, FarLevels.bias_of(poses))
		LapSpy_street_dressing.lap("street_dressing:514")
		node.name = kind
		LapSpy_street_dressing.lap("street_dressing:515")
		node.material_override = view.shaded_material(mesh, 0)
		LapSpy_street_dressing.lap("street_dressing:516")
		holder.add_child(node)

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_street_dressing.lap("street_dressing:519")
	if view == null or catalogue == null or view.bridge or not is_street(catalogue, view.id):
		LapSpy_street_dressing.lap("street_dressing:520")
		return
	LapSpy_street_dressing.lap("street_dressing:521")
	if village_lane(BakedRooms.word(catalogue, view.id, "culture"), paving_of(view)):
		LapSpy_street_dressing.lap("street_dressing:522")
		flower_border(view, catalogue)
		LapSpy_street_dressing.lap("street_dressing:523")
		return
	LapSpy_street_dressing.lap("street_dressing:524")
	var walk_st := SurfaceTool.new()
	LapSpy_street_dressing.lap("street_dressing:525")
	walk_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_street_dressing.lap("street_dressing:526")
	var curb_st := SurfaceTool.new()
	LapSpy_street_dressing.lap("street_dressing:527")
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_street_dressing.lap("street_dressing:528")
	var any := false
	LapSpy_street_dressing.lap("street_dressing:529")
	var plot := breadth(catalogue, view.id)
	LapSpy_street_dressing.lap("street_dressing:530")
	var runs := pavement_runs(view.id, catalogue)
	LapSpy_street_dressing.lap("street_dressing:531")
	for side: int in range(4):
		LapSpy_street_dressing.lap("street_dressing:532")
		var n: Vector3 = view.normals[side]
		LapSpy_street_dressing.lap("street_dressing:533")
		var first := 1 - side % 2
		LapSpy_street_dressing.lap("street_dressing:534")
		var last := first + 2
		LapSpy_street_dressing.lap("street_dressing:535")
		var t: Vector3 = view.normals[last]
		LapSpy_street_dressing.lap("street_dressing:536")
		var drop := t * DROP_LENGTH / plot[1 - side % 2]
		LapSpy_street_dressing.lap("street_dressing:537")
		for run: Vector2 in runs[side]:
			LapSpy_street_dressing.lap("street_dressing:538")
			var start := n * HALF + t * run.x
			LapSpy_street_dressing.lap("street_dressing:539")
			var finish := n * HALF + t * run.y
			LapSpy_street_dressing.lap("street_dressing:540")
			var start_dir := t - n if run.x == -HALF and reaches(runs[first], side) else -n
			LapSpy_street_dressing.lap("street_dressing:541")
			var end_dir := -t - n if run.y == HALF and reaches(runs[last], side) else -n
			LapSpy_street_dressing.lap("street_dressing:542")
			if run.x > -HALF:
				LapSpy_street_dressing.lap("street_dressing:543")
				strip(walk_st, curb_st, section(view, start, -n, false), section(view, start + drop, -n, true))
				LapSpy_street_dressing.lap("street_dressing:544")
				start += drop
			LapSpy_street_dressing.lap("street_dressing:545")
			if run.y < HALF:
				LapSpy_street_dressing.lap("street_dressing:546")
				strip(walk_st, curb_st, section(view, finish - drop, -n, true), section(view, finish, -n, false))
				LapSpy_street_dressing.lap("street_dressing:547")
				finish -= drop
			LapSpy_street_dressing.lap("street_dressing:548")
			laid_run(view, walk_st, curb_st, start, finish, start_dir, end_dir)
			LapSpy_street_dressing.lap("street_dressing:549")
			any = true
		LapSpy_street_dressing.lap("street_dressing:550")
		var adjacent := (side + 1) % 4
		LapSpy_street_dressing.lap("street_dressing:551")
		if not runs[side].is_empty() or not runs[adjacent].is_empty():
			LapSpy_street_dressing.lap("street_dressing:552")
			continue
		LapSpy_street_dressing.lap("street_dressing:553")
		if _incoming(catalogue, view.id, side, adjacent) and _incoming(catalogue, view.id, adjacent, side):
			LapSpy_street_dressing.lap("street_dressing:554")
			var other: Vector3 = view.normals[adjacent]
			LapSpy_street_dressing.lap("street_dressing:555")
			var corner := (n + other) * HALF
			LapSpy_street_dressing.lap("street_dressing:556")
			strip(walk_st, curb_st, section(view, corner, -n, true), section(view, corner, -other, true))
			LapSpy_street_dressing.lap("street_dressing:557")
			any = true
	LapSpy_street_dressing.lap("street_dressing:558")
	if not any:
		LapSpy_street_dressing.lap("street_dressing:559")
		return
	LapSpy_street_dressing.lap("street_dressing:560")
	var holder := Node3D.new()
	LapSpy_street_dressing.lap("street_dressing:561")
	holder.name = "StreetDressing"
	LapSpy_street_dressing.lap("street_dressing:562")
	view.add_child(holder)
	LapSpy_street_dressing.lap("street_dressing:563")
	var surface := paving_of(view)
	LapSpy_street_dressing.lap("street_dressing:564")
	var walk_mesh: ArrayMesh = GpuReadback.made(walk_st)
	LapSpy_street_dressing.lap("street_dressing:565")
	if walk_mesh.get_surface_count() > 0:
		LapSpy_street_dressing.lap("street_dressing:566")
		var walk := MeshInstance3D.new()
		LapSpy_street_dressing.lap("street_dressing:567")
		walk.name = "Sidewalks"
		LapSpy_street_dressing.lap("street_dressing:568")
		walk.mesh = walk_mesh
		LapSpy_street_dressing.lap("street_dressing:569")
		walk.material_override = edge_material(surface, false)
		LapSpy_street_dressing.lap("street_dressing:570")
		DrawReach.none(walk)
		LapSpy_street_dressing.lap("street_dressing:571")
		walk.set_meta(StandClear.WALKABLE, true)
		LapSpy_street_dressing.lap("street_dressing:572")
		holder.add_child(walk)
	LapSpy_street_dressing.lap("street_dressing:573")
	var curb_mesh: ArrayMesh = GpuReadback.made(curb_st)
	LapSpy_street_dressing.lap("street_dressing:574")
	if curb_mesh.get_surface_count() > 0:
		LapSpy_street_dressing.lap("street_dressing:575")
		var curb := MeshInstance3D.new()
		LapSpy_street_dressing.lap("street_dressing:576")
		curb.name = "Curbs"
		LapSpy_street_dressing.lap("street_dressing:577")
		curb.mesh = curb_mesh
		LapSpy_street_dressing.lap("street_dressing:578")
		curb.material_override = edge_material(surface, true)
		LapSpy_street_dressing.lap("street_dressing:579")
		DrawReach.none(curb)
		LapSpy_street_dressing.lap("street_dressing:580")
		curb.set_meta(StandClear.WALKABLE, true)
		LapSpy_street_dressing.lap("street_dressing:581")
		holder.add_child(curb)

static func bank_section(view: MapRoomView, at: Vector2, outward: Vector2, radius: float, scale: Vector2) -> PackedVector3Array:
	LapSpy_street_dressing.lap("street_dressing:584")
	var centre := Vector3(at.x / scale.x, 0, at.y / scale.y)
	LapSpy_street_dressing.lap("street_dressing:585")
	var axis := Vector3(outward.x / scale.x, 0, outward.y / scale.y)
	LapSpy_street_dressing.lap("street_dressing:586")
	var edge := centre + axis * radius
	LapSpy_street_dressing.lap("street_dressing:587")
	edge.y = DrawnGround.in_room(view, centre)
	LapSpy_street_dressing.lap("street_dressing:588")
	var cap := edge + Vector3.UP * 0.08
	LapSpy_street_dressing.lap("street_dressing:589")
	var lip := cap + axis * 0.65
	LapSpy_street_dressing.lap("street_dressing:590")
	return PackedVector3Array([edge + Vector3.DOWN * 2.6, cap, lip, lip + axis * 0.45 + Vector3.DOWN * 2.7])

static func embankment(view: MapRoomView, spec: Dictionary) -> void:
	LapSpy_street_dressing.lap("street_dressing:593")
	if spec.get("kind") != "embankment" or spec.get("material") != "stone" or spec.get("condition") == "ruined":
		LapSpy_street_dressing.lap("street_dressing:594")
		return
	LapSpy_street_dressing.lap("street_dressing:595")
	var road := view.ground_facts.road_lines
	LapSpy_street_dressing.lap("street_dressing:596")
	var widths: Vector4 = road["widths"]
	LapSpy_street_dressing.lap("street_dressing:597")
	var edges: Vector4 = road["edges"]
	LapSpy_street_dressing.lap("street_dressing:598")
	var styles: Vector4 = road["styles"]
	LapSpy_street_dressing.lap("street_dressing:599")
	var offsets: Vector4 = road["offsets"]
	LapSpy_street_dressing.lap("street_dressing:600")
	var reach: Vector2 = road["reach"]
	LapSpy_street_dressing.lap("street_dressing:601")
	var scale: Vector2 = road["scale"]
	LapSpy_street_dressing.lap("street_dressing:602")
	var tool := SurfaceTool.new()
	LapSpy_street_dressing.lap("street_dressing:603")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_street_dressing.lap("street_dressing:604")
	var built := false
	LapSpy_street_dressing.lap("street_dressing:605")
	for part: Dictionary in road["parts"]:
		LapSpy_street_dressing.lap("street_dressing:606")
		var sides: Array = part["sides"]
		LapSpy_street_dressing.lap("street_dressing:607")
		if sides.size() != 2:
			LapSpy_street_dressing.lap("street_dressing:608")
			continue
		LapSpy_street_dressing.lap("street_dressing:609")
		var line := RoadLines.road_line(part, widths, styles, offsets, reach, 0.6)
		LapSpy_street_dressing.lap("street_dressing:610")
		for hand: float in [-1.0, 1.0]:
			LapSpy_street_dressing.lap("street_dressing:611")
			var prev := PackedVector3Array()
			LapSpy_street_dressing.lap("street_dressing:612")
			for i: int in line.size():
				LapSpy_street_dressing.lap("street_dressing:613")
				var along := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
				LapSpy_street_dressing.lap("street_dressing:614")
				var outward := along.normalized().orthogonal() * hand
				LapSpy_street_dressing.lap("street_dressing:615")
				var span := lerpf(edges[sides[0]], edges[sides[1]], float(i) / (line.size() - 1))
				LapSpy_street_dressing.lap("street_dressing:616")
				var next := bank_section(view, line[i], outward, span * 0.5, scale)
				LapSpy_street_dressing.lap("street_dressing:617")
				if not prev.is_empty():
					LapSpy_street_dressing.lap("street_dressing:618")
					var face := Vector3(outward.x, 0, outward.y)
					LapSpy_street_dressing.lap("street_dressing:619")
					_quad(tool, prev[0], prev[1], next[1], next[0], -face)
					LapSpy_street_dressing.lap("street_dressing:620")
					_quad(tool, prev[1], prev[2], next[2], next[1], Vector3.UP)
					LapSpy_street_dressing.lap("street_dressing:621")
					_quad(tool, prev[2], prev[3], next[3], next[2], face)
					LapSpy_street_dressing.lap("street_dressing:622")
					built = true
				LapSpy_street_dressing.lap("street_dressing:623")
				prev = next
	LapSpy_street_dressing.lap("street_dressing:624")
	if built:
		LapSpy_street_dressing.lap("street_dressing:625")
		var bank := MeshInstance3D.new()
		LapSpy_street_dressing.lap("street_dressing:626")
		bank.name = "Causeway"
		LapSpy_street_dressing.lap("street_dressing:627")
		bank.mesh = GpuReadback.made(tool)
		LapSpy_street_dressing.lap("street_dressing:628")
		bank.material_override = edge_material("stone", true)
		LapSpy_street_dressing.lap("street_dressing:629")
		bank.set_meta(StandClear.WALKABLE, true)
		LapSpy_street_dressing.lap("street_dressing:630")
		DrawReach.none(bank)
		LapSpy_street_dressing.lap("street_dressing:631")
		view.add_child(bank)
