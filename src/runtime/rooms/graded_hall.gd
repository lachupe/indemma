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
const SHEAR_SPAN := 1.0
const SLOPE_STEP := 0.1


static func edge_of(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.on_slope(id):
		return PackedFloat32Array()
	return catalogue.layout.ground.edge(id)


static func stepped(catalogue: MapCatalogue, id: String) -> bool:
	return not edge_of(catalogue, id).is_empty() and not HallStair.of(catalogue, id).is_empty()


static func side_rise(catalogue: MapCatalogue, id: String, side: int) -> float:
	return floor_at(edge_of(catalogue, id), at(side, 0.0, Grid.SIZE * 0.5)) if stepped(catalogue, id) else 0.0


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
	if edge.is_empty() or stepped(catalogue, id) or not DwarvenHall.selected(catalogue, id, WallKits.row("dwarven")):
		return 0.0
	var high := 0.0
	for side: int in 4:
		for hole: Vector2 in passages(catalogue, id, side):
			high = maxf(high, reach(edge, at(side, hole.x, Grid.SIZE * 0.5), at(side, hole.y, Grid.SIZE * 0.5)).y)
	return clampf(high / MapLayout.room_scale(catalogue.layout, id), 0.0,
		maxf(TypedRead.num(outline, "cap") - TypedRead.num(outline, "edge") - TypedRead.num(outline, "rise"), 0.0))


static func measure(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Dictionary:
	var edge := edge_of(catalogue, view.id)
	if edge.is_empty() or stepped(catalogue, view.id) or TypedRead.flag(plan, "domed") or TypedRead.flag(plan, "unseen") \
			or TypedRead.flag(plan, "painted") \
			or (plan["hole"] as Rect2).has_area():
		return {}
	var openings: Array[Array] = []
	for side: int in 4:
		openings.append(passages(catalogue, view.id, side))
	return lay(plan, edge, openings, TypedRead.num(plan, "scale", 1.0))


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


static func between_jambs(hole: Vector2) -> Vector2:
	var half := Grid.SIZE * 0.5
	return Vector2(hole.x + (JAMB if hole.x > -half + LEAST else 0.0), hole.y - (JAMB if hole.y < half - LEAST else 0.0))


static func lay(plan: Dictionary, edge: PackedFloat32Array, passages_by_side: Array[Array], scale: float) -> Dictionary:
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
		for hole: Vector2 in passages_by_side[side]:
			var levels := reach(edge, at(side, hole.x, half), at(side, hole.y, half))
			if levels.y - levels.x > KERB_LEAST:
				kerbs.append([side, hole.x, hole.y, snappedf(levels.x / scale - SINK, 0.01), snappedf(levels.y / scale, 0.01) - LEAST])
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
	return {"feet": feet, "fields": fields, "heads": heads, "crowns": crowns, "posts": posts, "plinths": plinths, "kerbs": kerbs}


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
		course(tool, section_of(plan, kerb[0], kerb[1], kerb[2]), kerb[3], kerb[4], KERB, 0.88)
	for head: Array in TypedRead.arr(grade, "heads"):
		course(tool, section_of(plan, head[0], head[1], head[2]), head[3], head[4], BODY, 0.88)
	for crown: Array in TypedRead.arr(grade, "crowns") + TypedRead.arr(grade, "heads"):
		var level: float = crown.back() - CROWN_DOWN
		course(tool, section_of(plan, crown[0], crown[1], crown[2]), level - CROWN_TALL * 0.5, level + CROWN_TALL * 0.5, CROWN, 0.94)
	for plinth: Array in TypedRead.arr(grade, "plinths"):
		var section := section_of(plan, plinth[0], plinth[1], plinth[2])
		var run: Vector3 = section[1] - section[0] + Vector3.UP * (plinth[4] - plinth[3])
		tool.set_color(Color(0.9, 0.9, 0.9))
		HouseKitCrown.append_box(tool, Vector3.ONE, Transform3D(Basis(run, Vector3.UP * PLINTH, -section[2] * CROWN),
			section[0] + run * 0.5 - section[2] * CROWN * 0.5 + Vector3.UP * (plinth[3] + PLINTH * 0.5)))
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


static func follow(node: Node3D, edge: PackedFloat32Array, into: Transform3D = Transform3D.IDENTITY) -> void:
	var place := into * node.transform
	if node is MeshInstance3D:
		shear_instance(node as MeshInstance3D, edge, place)
	elif node is MultiMeshInstance3D:
		shift_instances(node as MultiMeshInstance3D, edge, place)
	elif node is Light3D:
		var raised := Placement.spot(Callable())
		raised.level = node.position.y + floor_at(edge, place.origin) / into.basis.get_scale().y
		Placement.place(node as Node3D, raised, Placement.Footing.HANG)
		return
	for child: Node in node.get_children():
		if child is Node3D:
			follow(child as Node3D, edge, place)


static func shear_instance(node: MeshInstance3D, edge: PackedFloat32Array, place: Transform3D) -> void:
	if node.mesh == null:
		return
	var overrides: Array[Material] = []
	for surface: int in node.get_surface_override_material_count():
		overrides.append(node.get_surface_override_material(surface))
	node.mesh = sheared(node.mesh, edge, place)
	for surface: int in mini(overrides.size(), node.get_surface_override_material_count()):
		node.set_surface_override_material(surface, overrides[surface])


static func shift_instances(node: MultiMeshInstance3D, edge: PackedFloat32Array, place: Transform3D) -> void:
	if node.multimesh == null:
		return
	var held := node.multimesh
	var moved := MultiMesh.new()
	moved.transform_format = held.transform_format
	moved.use_colors = held.use_colors
	moved.use_custom_data = held.use_custom_data
	moved.mesh = held.mesh
	moved.custom_aabb = held.custom_aabb
	moved.instance_count = held.instance_count
	moved.visible_instance_count = held.visible_instance_count
	for index: int in held.instance_count:
		var here := held.get_instance_transform(index)
		var seen := place * here.origin
		here.origin = place.affine_inverse() * (seen + Vector3.UP * floor_at(edge, seen))
		moved.set_instance_transform(index, here)
		if held.use_colors:
			moved.set_instance_color(index, held.get_instance_color(index))
		if held.use_custom_data:
			moved.set_instance_custom_data(index, held.get_instance_custom_data(index))
	node.multimesh = moved


static func sheared(mesh: Mesh, edge: PackedFloat32Array, place: Transform3D) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var primitive := GpuReadback.surface_primitive(mesh, surface)
		var arrays := GpuReadback.arrays(mesh, surface).duplicate(true)
		if primitive == Mesh.PRIMITIVE_TRIANGLES:
			arrays = RoomCeiling.finer(arrays, SHEAR_SPAN)
		GpuReadback.add_held(result, primitive as Mesh.PrimitiveType, sheared_arrays(arrays, edge, place))
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	return result


static func sheared_arrays(arrays: Array, edge: PackedFloat32Array, place: Transform3D) -> Array:
	var back := place.affine_inverse()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
	for index: int in points.size():
		var seen := place * points[index]
		if index < normals.size():
			var normal := back.basis.transposed() * normals[index]
			normal.x -= (floor_at(edge, seen + Vector3.RIGHT * SLOPE_STEP) - floor_at(edge, seen + Vector3.LEFT * SLOPE_STEP)) / (2.0 * SLOPE_STEP) * normal.y
			normal.z -= (floor_at(edge, seen + Vector3.BACK * SLOPE_STEP) - floor_at(edge, seen + Vector3.FORWARD * SLOPE_STEP)) / (2.0 * SLOPE_STEP) * normal.y
			normals[index] = (place.basis.transposed() * normal).normalized()
		points[index] = back * (seen + Vector3.UP * floor_at(edge, seen))
	arrays[Mesh.ARRAY_VERTEX] = points
	if not normals.is_empty():
		arrays[Mesh.ARRAY_NORMAL] = normals
	return arrays
