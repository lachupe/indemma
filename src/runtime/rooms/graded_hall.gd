extends RefCounted
const LapSpy_graded_hall = preload("res://tools/lap_spy.gd")

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

const SINK := 0.05
const LEAST := 0.02
const STEP := 0.2
const BODY := 0.38
const CROWN := 0.48
const CROWN_TALL := 0.44
const CROWN_DOWN := 0.28
const HEAD_UNDER := 0.62
const HEAD_ROOM := 3.6
const OVER := 0.05
const POST := Vector2(0.74, 0.48)
const POST_IN := 0.75
const POST_OUT := 0.44
const POSTED := 2.4
const BAY := 1.6
const PLINTH := 0.55
const JAMB := 0.3
const KERB := 0.12
const KERB_LEAST := 0.1


static func edge_of(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	LapSpy_graded_hall.lap("graded_hall:28")
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.on_slope(id):
		LapSpy_graded_hall.lap("graded_hall:29")
		return PackedFloat32Array()
	LapSpy_graded_hall.lap("graded_hall:30")
	return catalogue.layout.ground.edge(id)


static func floor_at(edge: PackedFloat32Array, local: Vector3) -> float:
	LapSpy_graded_hall.lap("graded_hall:34")
	return ReliefMaths.grid_height(edge, Vector2(local.x, local.z))


static func reach(edge: PackedFloat32Array, from: Vector3, to: Vector3) -> Vector2:
	LapSpy_graded_hall.lap("graded_hall:38")
	var steps := maxi(ceili(from.distance_to(to) / STEP), 1)
	LapSpy_graded_hall.lap("graded_hall:39")
	var found := Vector2(INF, -INF)
	LapSpy_graded_hall.lap("graded_hall:40")
	for i: int in steps + 1:
		LapSpy_graded_hall.lap("graded_hall:41")
		var level := floor_at(edge, from.lerp(to, float(i) / steps))
		LapSpy_graded_hall.lap("graded_hall:42")
		found = Vector2(minf(found.x, level), maxf(found.y, level))
	LapSpy_graded_hall.lap("graded_hall:43")
	return found


static func lowest(edge: PackedFloat32Array, from: Vector3, to: Vector3) -> float:
	LapSpy_graded_hall.lap("graded_hall:47")
	return reach(edge, from, to).x


static func high_end(catalogue: MapCatalogue, id: String, outline: Dictionary) -> float:
	LapSpy_graded_hall.lap("graded_hall:51")
	var edge := edge_of(catalogue, id)
	LapSpy_graded_hall.lap("graded_hall:52")
	if edge.is_empty() or not DwarvenHall.selected(catalogue, id, WallKits.row("dwarven")):
		LapSpy_graded_hall.lap("graded_hall:53")
		return 0.0
	LapSpy_graded_hall.lap("graded_hall:54")
	var high := 0.0
	LapSpy_graded_hall.lap("graded_hall:55")
	for side: int in 4:
		LapSpy_graded_hall.lap("graded_hall:56")
		for hole: Vector2 in passages(catalogue, id, side):
			LapSpy_graded_hall.lap("graded_hall:57")
			high = maxf(high, reach(edge, at(side, hole.x, Grid.SIZE * 0.5), at(side, hole.y, Grid.SIZE * 0.5)).y)
	LapSpy_graded_hall.lap("graded_hall:58")
	return clampf(high / MapLayout.room_scale(catalogue.layout, id), 0.0,
		maxf(TypedRead.num(outline, "cap") - TypedRead.num(outline, "edge") - TypedRead.num(outline, "rise"), 0.0))


static func measure(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Dictionary:
	LapSpy_graded_hall.lap("graded_hall:63")
	var edge := edge_of(catalogue, view.id)
	LapSpy_graded_hall.lap("graded_hall:64")
	if edge.is_empty() or TypedRead.flag(plan, "domed") or TypedRead.flag(plan, "unseen") or TypedRead.flag(plan, "painted") \
			or (plan["hole"] as Rect2).has_area():
		LapSpy_graded_hall.lap("graded_hall:66")
		return {}
	LapSpy_graded_hall.lap("graded_hall:67")
	var openings: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:68")
	for side: int in 4:
		LapSpy_graded_hall.lap("graded_hall:69")
		openings.append(passages(catalogue, view.id, side))
	LapSpy_graded_hall.lap("graded_hall:70")
	return lay(plan, edge, openings, TypedRead.num(plan, "scale", 1.0))


static func fit(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> void:
	LapSpy_graded_hall.lap("graded_hall:74")
	var grade := measure(view, catalogue, plan)
	LapSpy_graded_hall.lap("graded_hall:75")
	if grade.is_empty():
		LapSpy_graded_hall.lap("graded_hall:76")
		return
	LapSpy_graded_hall.lap("graded_hall:77")
	plan["grade"] = grade
	LapSpy_graded_hall.lap("graded_hall:78")
	plan["brackets_only"] = false
	LapSpy_graded_hall.lap("graded_hall:79")
	for field: Array in grade["fields"]:
		LapSpy_graded_hall.lap("graded_hall:80")
		plan["skirts"][field[0]] = -1.0
		LapSpy_graded_hall.lap("graded_hall:81")
		plan["run_skirts"][field[0]] = []


static func passages(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector2]:
	LapSpy_graded_hall.lap("graded_hall:85")
	var layout := catalogue.layout
	LapSpy_graded_hall.lap("graded_hall:86")
	var here := layout.rect_of(id)
	LapSpy_graded_hall.lap("graded_hall:87")
	var found: Array[Vector2] = []
	LapSpy_graded_hall.lap("graded_hall:88")
	for other: String in catalogue.room_table.leads(id, Grid.SIDES[side]):
		LapSpy_graded_hall.lap("graded_hall:89")
		if other not in layout.beside(id, side):
			LapSpy_graded_hall.lap("graded_hall:90")
			continue
		LapSpy_graded_hall.lap("graded_hall:91")
		var shared := RectIndex.overlap_along(here, layout.rect_of(other), side)
		LapSpy_graded_hall.lap("graded_hall:92")
		if shared.y > shared.x:
			LapSpy_graded_hall.lap("graded_hall:93")
			found.append(along_side(shared, RectIndex.side_span(here, side), side))
	LapSpy_graded_hall.lap("graded_hall:94")
	return found


static func along_side(stretch: Vector2, span: Vector2, side: int) -> Vector2:
	LapSpy_graded_hall.lap("graded_hall:98")
	var placed := (stretch - Vector2.ONE * span.x) * Grid.SIZE / (span.y - span.x) - Vector2.ONE * Grid.SIZE * 0.5
	LapSpy_graded_hall.lap("graded_hall:99")
	return placed if side < 2 else Vector2(-placed.y, -placed.x)


static func between_jambs(hole: Vector2) -> Vector2:
	LapSpy_graded_hall.lap("graded_hall:103")
	var half := Grid.SIZE * 0.5
	LapSpy_graded_hall.lap("graded_hall:104")
	return Vector2(hole.x + (JAMB if hole.x > -half + LEAST else 0.0), hole.y - (JAMB if hole.y < half - LEAST else 0.0))


static func lay(plan: Dictionary, edge: PackedFloat32Array, passages_by_side: Array[Array], scale: float) -> Dictionary:
	LapSpy_graded_hall.lap("graded_hall:108")
	var openings: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:109")
	for holes: Array in passages_by_side:
		LapSpy_graded_hall.lap("graded_hall:110")
		openings.append(holes.map(between_jambs))
	LapSpy_graded_hall.lap("graded_hall:111")
	var feet: Dictionary[String, float] = {}
	LapSpy_graded_hall.lap("graded_hall:112")
	var fields: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:113")
	var heads: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:114")
	var crowns: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:115")
	var posts: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:116")
	var plinths: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:117")
	var kerbs: Array[Array] = []
	LapSpy_graded_hall.lap("graded_hall:118")
	var half := Grid.SIZE * 0.5
	LapSpy_graded_hall.lap("graded_hall:119")
	for side: int in 4:
		LapSpy_graded_hall.lap("graded_hall:120")
		for hole: Vector2 in passages_by_side[side]:
			LapSpy_graded_hall.lap("graded_hall:121")
			var levels := reach(edge, at(side, hole.x, half), at(side, hole.y, half))
			LapSpy_graded_hall.lap("graded_hall:122")
			if levels.y - levels.x > KERB_LEAST:
				LapSpy_graded_hall.lap("graded_hall:123")
				kerbs.append([side, hole.x, hole.y, snappedf(levels.x / scale - SINK, 0.01), snappedf(levels.y / scale, 0.01) - LEAST])
		LapSpy_graded_hall.lap("graded_hall:124")
		var closed := RoomCeiling.runs_less(Vector2(-half, half), openings[side])
		LapSpy_graded_hall.lap("graded_hall:125")
		var local := posmod(side + TypedRead.int_of(plan, "turn"), 4)
		LapSpy_graded_hall.lap("graded_hall:126")
		var bears := local % 2 == 1
		LapSpy_graded_hall.lap("graded_hall:127")
		if closed.is_empty() or RoomCeiling.side_of(plan, local) == RoomCeiling.MOUTH:
			LapSpy_graded_hall.lap("graded_hall:128")
			continue
		LapSpy_graded_hall.lap("graded_hall:129")
		if not bears and closed.all(func(run: Vector2) -> bool: return lowest(edge, at(side, run.x, half), at(side, run.y, half)) >= -LEAST):
			LapSpy_graded_hall.lap("graded_hall:130")
			continue
		LapSpy_graded_hall.lap("graded_hall:131")
		var top := maxf(TypedRead.num(plan, "edge"), TypedRead.num_of(TypedRead.arr(plan, "tops")[side])) + OVER
		LapSpy_graded_hall.lap("graded_hall:132")
		var stations := bearings(plan, local)
		LapSpy_graded_hall.lap("graded_hall:133")
		for station: float in stations:
			LapSpy_graded_hall.lap("graded_hall:134")
			var pier := Vector2(station, station) + Vector2(-0.5, 0.5) * DwarvenHall.PILASTER_WIDTH
			LapSpy_graded_hall.lap("graded_hall:135")
			if closed.any(func(run: Vector2) -> bool: return run.x <= pier.x and pier.y <= run.y):
				LapSpy_graded_hall.lap("graded_hall:136")
				feet[foot_key(local, stations[station])] = foot(edge, side, pier, scale)
		LapSpy_graded_hall.lap("graded_hall:137")
		for run: Vector2 in closed:
			LapSpy_graded_hall.lap("graded_hall:138")
			crowns.append([side, run.x, run.y, top])
			LapSpy_graded_hall.lap("graded_hall:139")
			var bays := ceili((run.y - run.x) / BAY - LEAST)
			LapSpy_graded_hall.lap("graded_hall:140")
			for bay: int in bays:
				LapSpy_graded_hall.lap("graded_hall:141")
				var from := lerpf(run.x, run.y, float(bay) / bays)
				LapSpy_graded_hall.lap("graded_hall:142")
				var to := lerpf(run.x, run.y, float(bay + 1) / bays)
				LapSpy_graded_hall.lap("graded_hall:143")
				fields.append([side, from, to, foot(edge, side, Vector2(from, to), scale), top])
				LapSpy_graded_hall.lap("graded_hall:144")
				plinths.append([side, from, to, snappedf(floor_at(edge, at(side, from, half)) / scale - SINK, 0.01),
					snappedf(floor_at(edge, at(side, to, half)) / scale - SINK, 0.01)])
			LapSpy_graded_hall.lap("graded_hall:146")
			if not bears and run.y - run.x > POSTED:
				LapSpy_graded_hall.lap("graded_hall:147")
				for along: float in [run.x + POST_IN, run.y - POST_IN]:
					LapSpy_graded_hall.lap("graded_hall:148")
					posts.append([side, along, foot(edge, side, Vector2(along, along) + Vector2(-0.5, 0.5) * POST.x, scale), top])
		LapSpy_graded_hall.lap("graded_hall:149")
		var beyond := TypedRead.num_of(TypedRead.arr(plan, "skirts")[side])
		LapSpy_graded_hall.lap("graded_hall:150")
		if not bears and beyond < 0.0:
			LapSpy_graded_hall.lap("graded_hall:151")
			continue
		LapSpy_graded_hall.lap("graded_hall:152")
		for hole: Vector2 in openings[side]:
			LapSpy_graded_hall.lap("graded_hall:153")
			var under := beyond
			LapSpy_graded_hall.lap("graded_hall:154")
			if bears:
				LapSpy_graded_hall.lap("graded_hall:155")
				var clear := reach(edge, at(side, hole.x, half), at(side, hole.y, half)).y / scale + HEAD_ROOM
				LapSpy_graded_hall.lap("graded_hall:156")
				var beam := minf(maxf(springing(plan, local) - HEAD_UNDER, clear), top - CROWN_DOWN - CROWN_TALL * 0.5)
				LapSpy_graded_hall.lap("graded_hall:157")
				under = beam if beyond < 0.0 else minf(beam, beyond)
			LapSpy_graded_hall.lap("graded_hall:158")
			heads.append([side, hole.x, hole.y, snappedf(under, 0.01), top])
	LapSpy_graded_hall.lap("graded_hall:159")
	return {"feet": feet, "fields": fields, "heads": heads, "crowns": crowns, "posts": posts, "plinths": plinths, "kerbs": kerbs}


static func foot(edge: PackedFloat32Array, side: int, stretch: Vector2, scale: float) -> float:
	LapSpy_graded_hall.lap("graded_hall:163")
	var least := INF
	LapSpy_graded_hall.lap("graded_hall:164")
	for out: float in [Grid.SIZE * 0.5, DwarvenHall.PIER_FACE]:
		LapSpy_graded_hall.lap("graded_hall:165")
		least = minf(least, lowest(edge, at(side, stretch.x, out), at(side, stretch.y, out)))
	LapSpy_graded_hall.lap("graded_hall:166")
	return snappedf(least / scale - SINK, 0.01)


static func at(side: int, along: float, out: float) -> Vector3:
	LapSpy_graded_hall.lap("graded_hall:170")
	var normal := RoomCeiling.NORMALS[side]
	LapSpy_graded_hall.lap("graded_hall:171")
	return normal * out + Vector3(-normal.z, 0.0, normal.x) * along


static func bearings(plan: Dictionary, local: int) -> Dictionary[float, float]:
	LapSpy_graded_hall.lap("graded_hall:175")
	var found: Dictionary[float, float] = {}
	LapSpy_graded_hall.lap("graded_hall:176")
	if local % 2 == 1:
		LapSpy_graded_hall.lap("graded_hall:177")
		for rib: float in DwarvenHall.interior_ribs(plan):
			LapSpy_graded_hall.lap("graded_hall:178")
			found[rib if local == 1 else -rib] = rib
	LapSpy_graded_hall.lap("graded_hall:179")
	return found


static func springing(plan: Dictionary, local: int) -> float:
	LapSpy_graded_hall.lap("graded_hall:183")
	return RoomCeiling.vault_height(plan, (-0.5 if local == 1 else 0.5) * Grid.SIZE) - RoomCeiling.rib_depth(plan) - RoomCeiling.RIB_RECESS


static func foot_key(local: int, rib: float) -> String:
	LapSpy_graded_hall.lap("graded_hall:187")
	return "%d|%.4f" % [local, rib]


static func springs(plan: Dictionary, local: int) -> bool:
	LapSpy_graded_hall.lap("graded_hall:191")
	var turn := TypedRead.int_of(plan, "turn")
	LapSpy_graded_hall.lap("graded_hall:192")
	return local % 2 == 1 and TypedRead.arr(TypedRead.dict(plan, "grade"), "crowns").any(
		func(crown: Array) -> bool: return posmod(int(crown[0]) + turn, 4) == local)


static func foot_of(plan: Dictionary, local: int, rib: float) -> float:
	LapSpy_graded_hall.lap("graded_hall:197")
	return TypedRead.num(TypedRead.dict(TypedRead.dict(plan, "grade"), "feet"), foot_key(local, rib), NAN)


static func build(tool: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	LapSpy_graded_hall.lap("graded_hall:201")
	var grade := TypedRead.dict(plan, "grade")
	LapSpy_graded_hall.lap("graded_hall:202")
	tool.set_uv(uv)
	LapSpy_graded_hall.lap("graded_hall:203")
	for field: Array in TypedRead.arr(grade, "fields"):
		LapSpy_graded_hall.lap("graded_hall:204")
		course(tool, section_of(plan, field[0], field[1], field[2]), field[3], field[4], BODY, 0.82)
	LapSpy_graded_hall.lap("graded_hall:205")
	for kerb: Array in TypedRead.arr(grade, "kerbs"):
		LapSpy_graded_hall.lap("graded_hall:206")
		course(tool, section_of(plan, kerb[0], kerb[1], kerb[2]), kerb[3], kerb[4], KERB, 0.88)
	LapSpy_graded_hall.lap("graded_hall:207")
	for head: Array in TypedRead.arr(grade, "heads"):
		LapSpy_graded_hall.lap("graded_hall:208")
		course(tool, section_of(plan, head[0], head[1], head[2]), head[3], head[4], BODY, 0.88)
	LapSpy_graded_hall.lap("graded_hall:209")
	for crown: Array in TypedRead.arr(grade, "crowns") + TypedRead.arr(grade, "heads"):
		LapSpy_graded_hall.lap("graded_hall:210")
		var level: float = crown.back() - CROWN_DOWN
		LapSpy_graded_hall.lap("graded_hall:211")
		course(tool, section_of(plan, crown[0], crown[1], crown[2]), level - CROWN_TALL * 0.5, level + CROWN_TALL * 0.5, CROWN, 0.94)
	LapSpy_graded_hall.lap("graded_hall:212")
	for plinth: Array in TypedRead.arr(grade, "plinths"):
		LapSpy_graded_hall.lap("graded_hall:213")
		var section := section_of(plan, plinth[0], plinth[1], plinth[2])
		LapSpy_graded_hall.lap("graded_hall:214")
		var run: Vector3 = section[1] - section[0] + Vector3.UP * (plinth[4] - plinth[3])
		LapSpy_graded_hall.lap("graded_hall:215")
		tool.set_color(Color(0.9, 0.9, 0.9))
		LapSpy_graded_hall.lap("graded_hall:216")
		HouseKitCrown.append_box(tool, Vector3.ONE, Transform3D(Basis(run, Vector3.UP * PLINTH, -section[2] * CROWN),
			section[0] + run * 0.5 - section[2] * CROWN * 0.5 + Vector3.UP * (plinth[3] + PLINTH * 0.5)))
	LapSpy_graded_hall.lap("graded_hall:218")
	for post: Array in TypedRead.arr(grade, "posts"):
		LapSpy_graded_hall.lap("graded_hall:219")
		var section := section_of(plan, post[0], post[1], post[1])
		LapSpy_graded_hall.lap("graded_hall:220")
		DwarvenHall.support(tool, section[0] - section[2] * POST_OUT + Vector3.UP * post[2], post[3] - post[2], POST.x, POST.y, true, -section[2])


static func section_of(plan: Dictionary, side: int, from: float, to: float) -> Array[Vector3]:
	LapSpy_graded_hall.lap("graded_hall:224")
	var ends := RoomCeiling.side_ends(plan, side)
	LapSpy_graded_hall.lap("graded_hall:225")
	var along := (ends[1] - ends[0]) / Grid.SIZE
	LapSpy_graded_hall.lap("graded_hall:226")
	var middle := (ends[0] + ends[1]) * 0.5
	LapSpy_graded_hall.lap("graded_hall:227")
	return [middle + along * from, middle + along * to, ends[2]]


static func course(tool: SurfaceTool, section: Array[Vector3], bottom: float, top: float, depth: float, shade: float) -> void:
	LapSpy_graded_hall.lap("graded_hall:231")
	var centre := (section[0] + section[1]) * 0.5 - section[2] * depth * 0.5 + Vector3.UP * (bottom + top) * 0.5
	LapSpy_graded_hall.lap("graded_hall:232")
	DwarvenHall.block(tool, centre, (section[1] - section[0]).abs() + Vector3.UP * (top - bottom) + section[2].abs() * depth, shade)
