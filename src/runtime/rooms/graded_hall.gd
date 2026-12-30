extends RefCounted

## A dwarven hall whose floor is a ramp (Dum Khazdul 97313, MAPEDIT.1625, 1626): its vault is level, so what bears it and what
## closes its sides is measured from the floor under each stretch, never from the room's one level.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

const SINK := 0.05
const BEHIND := 0.45
const LEAST := 0.02
const STEP := 0.2
const BODY := 0.52
const CROWN := 0.81
const CROWN_TALL := 0.44
const CROWN_DOWN := 0.28
const HEAD_UNDER := 0.62
const HEAD_ROOM := 3.6
const OVER := 0.05
const SLIVER := 0.1
const POST := Vector2(0.74, 0.48)
const POST_IN := 0.61
const POST_OUT := 0.33
const POSTED := 2.4
const BAY := 1.6
const PLINTH := 0.55


## The hall's own ramp, or empty for every room that is no fitted dwarven hall on a grade.
static func edge_of(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.on_slope(id):
		return PackedFloat32Array()
	return catalogue.layout.ground.edge(id)


static func floor_at(edge: PackedFloat32Array, local: Vector3) -> float:
	return ReliefMaths.grid_height(edge, Vector2(local.x, local.z))


## The lowest and the highest floor on the line between two points of the room.
static func reach(edge: PackedFloat32Array, from: Vector3, to: Vector3) -> Vector2:
	var steps := maxi(ceili(from.distance_to(to) / STEP), 1)
	var found := Vector2(INF, -INF)
	for i: int in steps + 1:
		var level := floor_at(edge, from.lerp(to, float(i) / steps))
		found = Vector2(minf(found.x, level), maxf(found.y, level))
	return found


static func lowest(edge: PackedFloat32Array, from: Vector3, to: Vector3) -> float:
	return reach(edge, from, to).x


## What stands on the ramp of the hall `plan` is for: the `feet` of the piers that have a wall behind them, the `fields` of dressed stone
## that close each side from the kit's own wall (or from the floor where the side has none) up to the vault, the `heads` over a passage
## under the vault's springing, the `crowns` along the top, the `plinths` that run down with the floor and the `posts` at the ends of a
## side the ramp runs down to. In the plan's units, along each side as RoomCeiling.side_ends() runs. {} for every hall on a level floor.
static func measure(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Dictionary:
	var edge := edge_of(catalogue, view.id)
	if edge.is_empty() or TypedRead.flag(plan, "domed") or TypedRead.flag(plan, "unseen") or TypedRead.flag(plan, "painted") \
			or (plan["hole"] as Rect2).has_area():
		return {}
	var openings: Array[Array] = []
	var runs: Array[Array] = []
	for side: int in 4:
		openings.append(passages(catalogue, view.id, side))
		runs.append(wall_runs(catalogue, view.id, side))
	return lay(plan, edge, openings, runs, TypedRead.num(plan, "scale", 1.0))


## Puts what stands on the ramp in `plan` as `grade`, in place of the skirts and returns a level hall takes.
static func fit(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> void:
	var grade := measure(view, catalogue, plan)
	if grade.is_empty():
		return
	plan["grade"] = grade
	plan["brackets_only"] = false
	for field: Array in grade["fields"]:
		plan["skirts"][field[0]] = -1.0
		plan["run_skirts"][field[0]] = []


static func passages(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector2]:
	var layout := catalogue.layout
	var here := layout.rect_of(id)
	var found: Array[Vector2] = []
	for other: String in catalogue.room_table.leads(id, Grid.SIDES[side]):
		if other not in layout.beside(id, side):
			continue
		var shared := RectIndex.overlap_along(here, layout.rect_of(other), side)
		if shared.y > shared.x:
			found.append(along_side(shared, RectIndex.side_span(here, side), side))
	return found


static func along_side(stretch: Vector2, span: Vector2, side: int) -> Vector2:
	var placed := (stretch - Vector2.ONE * span.x) * Grid.SIZE / (span.y - span.x) - Vector2.ONE * Grid.SIZE * 0.5
	return placed if side < 2 else Vector2(-placed.y, -placed.x)


static func wall_runs(catalogue: MapCatalogue, id: String, side: int) -> Array:
	var ways := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(ways) if ways != null and ways.loaded() else null
	var found: Array = []
	if pieces == null:
		return found
	var layout := catalogue.layout
	var floor := SpaceRead.floor_in_frame(layout, id, layout.frame_of(id))
	for key: String in pieces.keys_along(ways, layout, id, side):
		found.append_array(pieces.own_wall_runs(layout, id, key, floor))
	return found


static func lay(plan: Dictionary, edge: PackedFloat32Array, openings: Array[Array], runs: Array[Array], scale: float) -> Dictionary:
	var feet: Dictionary[String, float] = {}
	var fields: Array[Array] = []
	var heads: Array[Array] = []
	var crowns: Array[Array] = []
	var posts: Array[Array] = []
	var plinths: Array[Array] = []
	var half := Grid.SIZE * 0.5
	for side: int in 4:
		var closed := RoomCeiling.runs_less(Vector2(-half, half), openings[side])
		var local := posmod(side + TypedRead.int_of(plan, "turn"), 4)
		if closed.is_empty() or RoomCeiling.side_of(plan, local) == RoomCeiling.MOUTH:
			continue
		var top := maxf(TypedRead.num(plan, "edge"), TypedRead.num_of(TypedRead.arr(plan, "tops")[side])) + OVER
		var skirt := TypedRead.num_of(TypedRead.arr(plan, "skirts")[side], -1.0)
		var stations := bearings(plan, local)
		for station: float in stations:
			var pier := Vector2(station, station) + Vector2(-0.5, 0.5) * DwarvenHall.PILASTER_WIDTH
			if closed.any(func(run: Vector2) -> bool: return run.x <= pier.x and pier.y <= run.y):
				feet[foot_key(local, stations[station])] = foot(edge, side, pier, scale)
		var own: Array[Vector2] = []
		var before := fields.size()
		for run: Array in runs[side]:
			var stretch := Vector2(TypedRead.num_of(run[0]), TypedRead.num_of(run[1]))
			var wall := TypedRead.num_of(run[2]) / scale
			own.append(stretch)
			if wall < top - LEAST:
				fields.append([side, stretch.x, stretch.y, snappedf(wall - BEHIND, 0.01), top])
		for run: Vector2 in closed:
			for bare: Vector2 in RoomCeiling.runs_less(run, own):
				if bare.y - bare.x < SLIVER:
					continue
				if lowest(edge, at(side, bare.x, half), at(side, bare.y, half)) < -LEAST:
					fields.append([side, bare.x, bare.y, foot(edge, side, bare, scale), top])
					var bays := ceili((bare.y - bare.x) / BAY)
					for bay: int in bays:
						var from := lerpf(bare.x, bare.y, float(bay) / bays)
						var to := lerpf(bare.x, bare.y, float(bay + 1) / bays)
						plinths.append([side, from, to, snappedf(floor_at(edge, at(side, from, half)) / scale - SINK, 0.01),
							snappedf(floor_at(edge, at(side, to, half)) / scale - SINK, 0.01)])
				elif skirt >= 0.0:
					fields.append([side, bare.x, bare.y, skirt, top])
			if local % 2 == 0 and run.y - run.x > POSTED and lowest(edge, at(side, run.x, half), at(side, run.y, half)) < -LEAST:
				for along: float in [run.x + POST_IN, run.y - POST_IN]:
					posts.append([side, along, foot(edge, side, Vector2(along, along) + Vector2(-0.5, 0.5) * POST.x, scale), top])
		if fields.size() > before:
			for run: Vector2 in closed:
				crowns.append([side, run.x, run.y, top])
			if local % 2 == 1:
				for hole: Vector2 in openings[side]:
					var clear := reach(edge, at(side, hole.x, half), at(side, hole.y, half)).y / scale + HEAD_ROOM
					var under := minf(maxf(springing(plan, local) - HEAD_UNDER, clear), top - CROWN_DOWN - CROWN_TALL * 0.5)
					heads.append([side, hole.x, hole.y, snappedf(under, 0.01), top])
	return {"feet": feet, "fields": fields, "heads": heads, "crowns": crowns, "posts": posts, "plinths": plinths}


static func foot(edge: PackedFloat32Array, side: int, stretch: Vector2, scale: float) -> float:
	var least := INF
	for out: float in [Grid.SIZE * 0.5, DwarvenHall.PIER_FACE]:
		least = minf(least, lowest(edge, at(side, stretch.x, out), at(side, stretch.y, out)))
	return snappedf(least / scale - SINK, 0.01)


static func at(side: int, along: float, out: float) -> Vector3:
	var normal := RoomCeiling.NORMALS[side]
	return normal * out + Vector3(-normal.z, 0.0, normal.x) * along


## {along the room's side: rib} of the interior ribs that spring from plan side `local`.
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
	for head: Array in TypedRead.arr(grade, "heads"):
		course(tool, section_of(plan, head[0], head[1], head[2]), head[3], head[4], BODY, 0.88)
	for crown: Array in TypedRead.arr(grade, "crowns") + TypedRead.arr(grade, "heads"):
		var level: float = crown.back() - CROWN_DOWN
		course(tool, section_of(plan, crown[0], crown[1], crown[2]), level - CROWN_TALL * 0.5, level + CROWN_TALL * 0.5, CROWN, 0.94)
	for plinth: Array in TypedRead.arr(grade, "plinths"):
		var section := section_of(plan, plinth[0], plinth[1], plinth[2])
		var run := section[1] - section[0] + Vector3.UP * (plinth[4] - plinth[3])
		tool.set_color(Color(0.9, 0.9, 0.9))
		HouseKitCrown.append_box(tool, Vector3.ONE, Transform3D(Basis(run, Vector3.UP * PLINTH, section[2] * CROWN),
			section[0] + run * 0.5 + Vector3.UP * (plinth[3] + PLINTH * 0.5)))
	for post: Array in TypedRead.arr(grade, "posts"):
		var section := section_of(plan, post[0], post[1], post[1])
		DwarvenHall.support(tool, section[0] - section[2] * POST_OUT + Vector3.UP * post[2], post[3] - post[2], POST.x, POST.y, true, -section[2])


static func section_of(plan: Dictionary, side: int, from: float, to: float) -> Array[Vector3]:
	var ends := RoomCeiling.side_ends(plan, side)
	var along := (ends[1] - ends[0]) / Grid.SIZE
	var middle := (ends[0] + ends[1]) * 0.5
	return [middle + along * from, middle + along * to, ends[2]]


static func course(tool: SurfaceTool, section: Array[Vector3], bottom: float, top: float, depth: float, shade: float) -> void:
	var centre := (section[0] + section[1]) * 0.5 + Vector3.UP * (bottom + top) * 0.5
	DwarvenHall.block(tool, centre, (section[1] - section[0]).abs() + Vector3.UP * (top - bottom) + section[2].abs() * depth, shade)
