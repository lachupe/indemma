extends RefCounted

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
const KERB_STEP := 0.5


static func edge_of(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.on_slope(id):
		return PackedFloat32Array()
	return catalogue.layout.ground.edge(id)


static func floor_at(edge: PackedFloat32Array, local: Vector3) -> float:
	return ReliefMaths.grid_height(edge, Vector2(local.x, local.z))


static func reach(edge: PackedFloat32Array, from: Vector3, to: Vector3) -> Vector2:
	var steps := maxi(ceili(from.distance_to(to) / STEP), 1)
	var found := Vector2(INF, -INF)
	for i: int in steps + 1:
		var level := floor_at(edge, from.lerp(to, float(i) / steps))
		found = Vector2(minf(found.x, level), maxf(found.y, level))
	return found


static func lowest(edge: PackedFloat32Array, from: Vector3, to: Vector3) -> float:
	return reach(edge, from, to).x


static func high_end(catalogue: MapCatalogue, id: String, outline: Dictionary) -> float:
	var edge := edge_of(catalogue, id)
	if edge.is_empty() or not DwarvenHall.selected(catalogue, id, WallKits.row("dwarven")):
		return 0.0
	var high := 0.0
	for side: int in 4:
		for hole: Vector2 in passages(catalogue, id, side):
			high = maxf(high, reach(edge, at(side, hole.x, Grid.SIZE * 0.5), at(side, hole.y, Grid.SIZE * 0.5)).y)
	return clampf(high / MapLayout.room_scale(catalogue.layout, id), 0.0,
		maxf(TypedRead.num(outline, "cap") - TypedRead.num(outline, "edge") - TypedRead.num(outline, "rise"), 0.0))


static func measure(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Dictionary:
	var edge := edge_of(catalogue, view.id)
	if edge.is_empty() or TypedRead.flag(plan, "domed") or TypedRead.flag(plan, "unseen") or TypedRead.flag(plan, "painted") \
			or (plan["hole"] as Rect2).has_area():
		return {}
	var openings: Array[Array] = []
	var levels: Array[Array] = []
	var stood_open: Array[int] = []
	var shell := TileStore.of(catalogue)
	for side: int in 4:
		openings.append(passages(catalogue, view.id, side))
		levels.append(floors_beyond(catalogue, view.id, side))
		if shell.opens_into(view.id, side):
			stood_open.append(side)
	return lay(plan, edge, openings, TypedRead.num(plan, "scale", 1.0), stood_open, levels)


static func fit(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> void:
	var grade := measure(view, catalogue, plan)
	if grade.is_empty():
		return
	plan["grade"] = grade
	plan["brackets_only"] = false
	for field: Array in grade["fields"]:
		bare(plan, field[0])
	for side: int in grade["open"]:
		bare(plan, side)


static func bare(plan: Dictionary, side: int) -> void:
	plan["skirts"][side] = -1.0
	plan["run_skirts"][side] = []


static func passages(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for other: String in neighbours(catalogue, id, side):
		found.append(passage_to(catalogue, id, other, side))
	return found


static func neighbours(catalogue: MapCatalogue, id: String, side: int) -> Array[String]:
	var layout := catalogue.layout
	var found: Array[String] = []
	for other: String in catalogue.room_table.leads(id, Grid.SIDES[side]):
		if other not in layout.beside(id, side):
			continue
		var shared := RectIndex.overlap_along(layout.rect_of(id), layout.rect_of(other), side)
		if shared.y > shared.x:
			found.append(other)
	return found


static func passage_to(catalogue: MapCatalogue, id: String, other: String, side: int) -> Vector2:
	var here := catalogue.layout.rect_of(id)
	return along_side(RectIndex.overlap_along(here, catalogue.layout.rect_of(other), side), RectIndex.side_span(here, side), side)


static func floors_beyond(catalogue: MapCatalogue, id: String, side: int) -> Array[PackedFloat32Array]:
	var ground := catalogue.layout.ground
	var facing := posmod(side + 2, 4)
	var found: Array[PackedFloat32Array] = []
	for other: String in neighbours(catalogue, id, side):
		var edge := edge_of(catalogue, other)
		var up := ground.stand_height(other) - ground.stand_height(id)
		var hole := passage_to(catalogue, other, id, facing)
		var steps := kerb_steps(passage_to(catalogue, id, other, side))
		var levels := PackedFloat32Array()
		for i: int in steps + 1:
			var along := lerpf(hole.y, hole.x, float(i) / steps)
			levels.append(up + (0.0 if edge.is_empty() else floor_at(edge, at(facing, along, Grid.SIZE * 0.5))))
		found.append(levels)
	return found


static func kerb_steps(hole: Vector2) -> int:
	return maxi(ceili((hole.y - hole.x) / KERB_STEP - LEAST), 1)


static func kerbs_along(edge: PackedFloat32Array, side: int, hole: Vector2, beyond: PackedFloat32Array, scale: float) -> Array[Array]:
	var found: Array[Array] = []
	var steps := beyond.size() - 1
	for i: int in steps:
		var ends := Vector2(lerpf(hole.x, hole.y, float(i) / steps), lerpf(hole.x, hole.y, float(i + 1) / steps))
		var from := floor_at(edge, at(side, ends.x, Grid.SIZE * 0.5))
		var to := floor_at(edge, at(side, ends.y, Grid.SIZE * 0.5))
		var step := maxf(absf(beyond[i] - from), absf(beyond[i + 1] - to))
		if step <= KERB_LEAST:
			continue
		var tall := step / scale + SINK
		found.append([side, ends.x, ends.y, maxf(from, beyond[i]) / scale - LEAST - tall, maxf(to, beyond[i + 1]) / scale - LEAST - tall, tall])
	return found


static func along_side(stretch: Vector2, span: Vector2, side: int) -> Vector2:
	var placed := (stretch - Vector2.ONE * span.x) * Grid.SIZE / (span.y - span.x) - Vector2.ONE * Grid.SIZE * 0.5
	return placed if side < 2 else Vector2(-placed.y, -placed.x)


static func between_jambs(hole: Vector2) -> Vector2:
	var half := Grid.SIZE * 0.5
	return Vector2(hole.x + (JAMB if hole.x > -half + LEAST else 0.0), hole.y - (JAMB if hole.y < half - LEAST else 0.0))


static func lay(plan: Dictionary, edge: PackedFloat32Array, passages_by_side: Array[Array], scale: float,
		stood_open: Array[int] = [], floors: Array[Array] = []) -> Dictionary:
	var openings: Array[Array] = []
	for holes: Array in passages_by_side:
		openings.append(holes.map(between_jambs))
	var feet: Dictionary[String, float] = {}
	var fields: Array[Array] = []
	var heads: Array[Array] = []
	var crowns: Array[Array] = []
	var posts: Array[Array] = []
	var plinths: Array[Array] = []
	var kerbs: Array[Array] = []
	var half := Grid.SIZE * 0.5
	for side: int in 4:
		for i: int in passages_by_side[side].size() if side < floors.size() else 0:
			kerbs.append_array(kerbs_along(edge, side, passages_by_side[side][i], floors[side][i], scale))
		if side in stood_open:
			continue
		var closed := RoomCeiling.runs_less(Vector2(-half, half), openings[side])
		var local := posmod(side + TypedRead.int_of(plan, "turn"), 4)
		var bears := local % 2 == 1
		if closed.is_empty() or RoomCeiling.side_of(plan, local) == RoomCeiling.MOUTH:
			continue
		if not bears and closed.all(func(run: Vector2) -> bool: return lowest(edge, at(side, run.x, half), at(side, run.y, half)) >= -LEAST):
			continue
		var top := maxf(TypedRead.num(plan, "edge"), TypedRead.num_of(TypedRead.arr(plan, "tops")[side])) + OVER
		var stations := bearings(plan, local)
		for station: float in stations:
			var pier := Vector2(station, station) + Vector2(-0.5, 0.5) * DwarvenHall.PILASTER_WIDTH
			if closed.any(func(run: Vector2) -> bool: return run.x <= pier.x and pier.y <= run.y):
				feet[foot_key(local, stations[station])] = foot(edge, side, pier, scale)
		for run: Vector2 in closed:
			crowns.append([side, run.x, run.y, top])
			var bays := ceili((run.y - run.x) / BAY - LEAST)
			for bay: int in bays:
				var from := lerpf(run.x, run.y, float(bay) / bays)
				var to := lerpf(run.x, run.y, float(bay + 1) / bays)
				fields.append([side, from, to, foot(edge, side, Vector2(from, to), scale), top])
				plinths.append([side, from, to, snappedf(floor_at(edge, at(side, from, half)) / scale - SINK, 0.01),
					snappedf(floor_at(edge, at(side, to, half)) / scale - SINK, 0.01)])
			if not bears and run.y - run.x > POSTED:
				for along: float in [run.x + POST_IN, run.y - POST_IN]:
					posts.append([side, along, foot(edge, side, Vector2(along, along) + Vector2(-0.5, 0.5) * POST.x, scale), top])
		var beyond := TypedRead.num_of(TypedRead.arr(plan, "skirts")[side])
		if not bears and beyond < 0.0:
			continue
		for hole: Vector2 in openings[side]:
			var under := beyond
			if bears:
				var clear := reach(edge, at(side, hole.x, half), at(side, hole.y, half)).y / scale + HEAD_ROOM
				var beam := minf(maxf(springing(plan, local) - HEAD_UNDER, clear), top - CROWN_DOWN - CROWN_TALL * 0.5)
				under = beam if beyond < 0.0 else minf(beam, beyond)
			heads.append([side, hole.x, hole.y, snappedf(under, 0.01), top])
	return {"feet": feet, "fields": fields, "heads": heads, "crowns": crowns, "posts": posts, "plinths": plinths, "kerbs": kerbs, "open": stood_open}


static func foot(edge: PackedFloat32Array, side: int, stretch: Vector2, scale: float) -> float:
	var least := INF
	for out: float in [Grid.SIZE * 0.5, DwarvenHall.PIER_FACE]:
		least = minf(least, lowest(edge, at(side, stretch.x, out), at(side, stretch.y, out)))
	return snappedf(least / scale - SINK, 0.01)


static func at(side: int, along: float, out: float) -> Vector3:
	var normal := RoomCeiling.NORMALS[side]
	return normal * out + Vector3(-normal.z, 0.0, normal.x) * along


static func bearings(plan: Dictionary, local: int) -> Dictionary[float, float]:
	var found: Dictionary[float, float] = {}
	if local % 2 == 1:
		for rib: float in DwarvenHall.interior_ribs(plan):
			found[rib if local == 1 else -rib] = rib
	return found


static func springing(plan: Dictionary, local: int) -> float:
	return RoomCeiling.vault_height(plan, (-0.5 if local == 1 else 0.5) * Grid.SIZE) - RoomCeiling.rib_depth(plan) - RoomCeiling.RIB_RECESS


static func foot_key(local: int, rib: float) -> String:
	return "%d|%.4f" % [local, rib]


static func springs(plan: Dictionary, local: int) -> bool:
	var turn := TypedRead.int_of(plan, "turn")
	return local % 2 == 1 and TypedRead.arr(TypedRead.dict(plan, "grade"), "crowns").any(
		func(crown: Array) -> bool: return posmod(int(crown[0]) + turn, 4) == local)


static func foot_of(plan: Dictionary, local: int, rib: float) -> float:
	return TypedRead.num(TypedRead.dict(TypedRead.dict(plan, "grade"), "feet"), foot_key(local, rib), NAN)


static func build(tool: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	var grade := TypedRead.dict(plan, "grade")
	tool.set_uv(uv)
	for field: Array in TypedRead.arr(grade, "fields"):
		course(tool, section_of(plan, field[0], field[1], field[2]), field[3], field[4], BODY, 0.82)
	for kerb: Array in TypedRead.arr(grade, "kerbs"):
		leaning(tool, section_of(plan, kerb[0], kerb[1], kerb[2]), Vector2(kerb[3], kerb[4]), kerb[5], KERB, 0.88)
	for head: Array in TypedRead.arr(grade, "heads"):
		course(tool, section_of(plan, head[0], head[1], head[2]), head[3], head[4], BODY, 0.88)
	for crown: Array in TypedRead.arr(grade, "crowns") + TypedRead.arr(grade, "heads"):
		var level: float = crown.back() - CROWN_DOWN
		course(tool, section_of(plan, crown[0], crown[1], crown[2]), level - CROWN_TALL * 0.5, level + CROWN_TALL * 0.5, CROWN, 0.94)
	for plinth: Array in TypedRead.arr(grade, "plinths"):
		leaning(tool, section_of(plan, plinth[0], plinth[1], plinth[2]), Vector2(plinth[3], plinth[4]), PLINTH, CROWN, 0.9)
	for post: Array in TypedRead.arr(grade, "posts"):
		var section := section_of(plan, post[0], post[1], post[1])
		DwarvenHall.support(tool, section[0] - section[2] * POST_OUT + Vector3.UP * post[2], post[3] - post[2], POST.x, POST.y, true, -section[2])


static func section_of(plan: Dictionary, side: int, from: float, to: float) -> Array[Vector3]:
	var ends := RoomCeiling.side_ends(plan, side)
	var along := (ends[1] - ends[0]) / Grid.SIZE
	var middle := (ends[0] + ends[1]) * 0.5
	return [middle + along * from, middle + along * to, ends[2]]


static func course(tool: SurfaceTool, section: Array[Vector3], bottom: float, top: float, depth: float, shade: float) -> void:
	var centre := (section[0] + section[1]) * 0.5 - section[2] * depth * 0.5 + Vector3.UP * (bottom + top) * 0.5
	DwarvenHall.block(tool, centre, (section[1] - section[0]).abs() + Vector3.UP * (top - bottom) + section[2].abs() * depth, shade)


static func leaning(tool: SurfaceTool, section: Array[Vector3], feet: Vector2, tall: float, depth: float, shade: float) -> void:
	var run := section[1] - section[0] + Vector3.UP * (feet.y - feet.x)
	tool.set_color(Color(shade, shade, shade))
	HouseKitCrown.append_box(tool, Vector3.ONE, Transform3D(Basis(run, Vector3.UP * tall, -section[2] * depth),
		section[0] + run * 0.5 - section[2] * depth * 0.5 + Vector3.UP * (feet.x + tall * 0.5)))
