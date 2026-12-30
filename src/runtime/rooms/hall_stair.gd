class_name HallStair
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const NODE := "HallStair"
const RECORD := "sr"
const TINT := "f6f1df"
const PIECE := 2.0
const UNDER := 0.06
const KERB_HIGH := 0.25
const PAVING := 0.06
const JOINT := 0.03
const NOSING := 0.05
const INTO_WALL := 0.25
const SIDE_SHADE := 0.72
const CREST_RAMP := 2.0
const CREST_AHEAD := 1.0
const CREST_SPAN := 1.0
const CREST_UNDER := 0.01


static func of(catalogue: MapCatalogue, id: String) -> Dictionary:
	if catalogue == null or catalogue.layout == null:
		return {}
	var record := TypedRead.dict(catalogue.layout.ground_record(id), RECORD)
	if record.is_empty():
		return {}
	var stair := record.duplicate()
	stair["off"] = 0.0
	var edge := catalogue.layout.ground.edge(id) if catalogue.layout.ground != null else PackedFloat32Array()
	if edge.size() == ReliefMaths.GRID_SIZE:
		var rest: Array = record["landings"][0]
		stair["off"] = ReliefMaths.grid_height(edge, Vector2(float(rest[0]) + 0.5, 0.0)) - float(rest[2])
	return stair


static func ramp(stair: Dictionary, x: float) -> float:
	var height := 0.0
	for flight: Array in stair["flights"]:
		if x < float(flight[0]):
			break
		height = lerpf(float(flight[2]), float(flight[3]), clampf(inverse_lerp(float(flight[0]), float(flight[1]), x), 0.0, 1.0))
	return height + float(stair["off"])


static func within(stair: Dictionary, strip: String, z: float) -> bool:
	return z >= float(stair[strip][0]) and z <= float(stair[strip][1])


static func middle(stair: Dictionary) -> float:
	return (float(stair["stair"][0]) + float(stair["stair"][1])) * 0.5


static func walked(local: Vector3, stair: Dictionary) -> float:
	if on_kerb(stair, local):
		return ramp(stair, local.x) + KERB_HIGH
	if within(stair, "stair", local.z):
		for flight: Array in stair["flights"]:
			if local.x >= float(flight[0]) and local.x < float(flight[1]):
				var going := (float(flight[1]) - float(flight[0])) / int(flight[4])
				var tread := floori((local.x - float(flight[0])) / going)
				return tread_top(stair, flight, tread)
	return ramp(stair, local.x) + SurfaceRank.offset(SurfaceRank.Layer.APRON)


static func on_kerb(stair: Dictionary, local: Vector3) -> bool:
	var flights: Array = stair["flights"]
	return local.z > float(stair["kerb"][0]) and local.z < float(stair["kerb"][1]) \
		and local.x >= float(flights.front()[0]) and local.x < float(flights.back()[1])


static func tread_top(stair: Dictionary, flight: Array, tread: int) -> float:
	return lerpf(float(flight[2]), float(flight[3]), float(tread + 1) / int(flight[4])) + float(stair["off"]) + SurfaceRank.offset(SurfaceRank.Layer.APRON)


static func standing(stair: Dictionary) -> Vector3:
	var landing: Array = stair["landings"][0]
	var local := Vector3((float(landing[0]) + float(landing[1])) * 0.5, 0.0, middle(stair))
	local.y = walked(local, stair)
	return local


static func route(stair: Dictionary, way: String, spot: Vector3, entering: bool) -> PackedVector3Array:
	var gate := Grid.SIZE * (0.5 if way == "east" else -0.5)
	var from := gate if entering else spot.x
	var to := spot.x if entering else gate
	var stations: Array[float] = []
	for flight: Array in stair["flights"]:
		var going := (float(flight[1]) - float(flight[0])) / int(flight[4])
		for tread: int in int(flight[4]):
			var riser := float(flight[0]) + going * tread
			for x: float in [riser - NOSING, riser + NOSING]:
				if x > minf(from, to) and x < maxf(from, to):
					stations.append(x)
	stations.sort()
	if from > to:
		stations.reverse()
	if entering:
		stations.push_front(gate)
	else:
		stations.push_back(gate)
	var points := PackedVector3Array()
	for x: float in stations:
		var point := Vector3(x, 0.0, middle(stair))
		point.y = walked(point, stair)
		points.append(point)
	return points


static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	var stair := of(catalogue, view.id)
	if stair.is_empty():
		return
	view.set_meta(DrawnGround.WALKED_FLOOR, HallStair.walked.bind(stair))
	var root := Node3D.new()
	root.name = NODE
	view.add_child(root)
	root.add_child(treads(view.stair_kit(), KitStair.material(view), stair))
	var stone := MeshInstance3D.new()
	stone.name = "Paving"
	stone.mesh = paving(stair)
	stone.material_override = HouseKitCrown.shared_crown_material(TypedRead.text(stair, "material"), TINT)
	DrawReach.none(stone)
	root.add_child(stone)


static func crest(node: Node3D, stair: Dictionary, spring: float, over: float, into: Transform3D = Transform3D.IDENTITY) -> void:
	var place := into * node.transform
	var held := node as MeshInstance3D
	if held != null and held.mesh != null:
		held.mesh = crested(held.mesh, stair, spring, over, place)
	for child: Node in node.get_children():
		if child is Node3D:
			crest(child as Node3D, stair, spring, over, place)


static func crested(mesh: Mesh, stair: Dictionary, spring: float, over: float, place: Transform3D) -> ArrayMesh:
	var full := float(stair["landings"].back()[0]) - CREST_AHEAD
	var back := place.affine_inverse()
	var result := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var primitive := GpuReadback.surface_primitive(mesh, surface)
		var arrays := GpuReadback.arrays(mesh, surface).duplicate(true)
		if primitive == Mesh.PRIMITIVE_TRIANGLES:
			arrays = RoomCeiling.finer(arrays, CREST_SPAN)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in points.size():
			var seen := place * points[index]
			if seen.y > spring - CREST_UNDER:
				seen.y += over * clampf((seen.x - full + CREST_RAMP) / CREST_RAMP, 0.0, 1.0)
				points[index] = back * seen
		arrays[Mesh.ARRAY_VERTEX] = points
		GpuReadback.add_held(result, primitive as Mesh.PrimitiveType, arrays)
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	return result


static func treads(kit: String, material: Material, stair: Dictionary) -> MeshInstance3D:
	var part := KitStair.step_of(kit)
	var nose := KitStair.number("in_rooms", "nose")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var south := float(stair["stair"][1])
	var wide := south + INTO_WALL - float(stair["stair"][0])
	var pieces := maxi(1, roundi(wide / PIECE))
	for flight: Array in stair["flights"]:
		var going := (float(flight[1]) - float(flight[0])) / int(flight[4])
		var rise := (float(flight[3]) - float(flight[2])) / int(flight[4])
		for tread: int in int(flight[4]):
			var top := tread_top(stair, flight, tread)
			var riser := float(flight[0]) + going * tread
			for piece: int in pieces:
				var size := Vector3(wide / pieces, rise + UNDER, going + nose)
				KitStair.lay_block(tool, part, AABB(Vector3(-south - INTO_WALL + size.x * piece, top - size.y, riser - nose), size))
	var node := MeshInstance3D.new()
	node.name = "Treads"
	node.mesh = GpuReadback.made(tool)
	node.material_override = material
	node.rotation.y = PI / 2.0
	DrawReach.none(node)
	return node


static func paving(stair: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Grid.SIZE * 0.5
	pave(tool, stair, Vector2(-half, half), Vector2(-half, half))
	return GpuReadback.made(tool)


static func pave(tool: SurfaceTool, stair: Dictionary, run: Vector2, sides: Vector2) -> void:
	var flights: Array = stair["flights"]
	var lift := SurfaceRank.offset(SurfaceRank.Layer.APRON)
	for metre: int in int(run.y - run.x):
		var from := run.x + metre
		var shade := 0.9 if metre % 2 == 0 else 0.82
		if not stair["landings"].any(func(landing: Array) -> bool:
				return at_the_end(landing) and from >= float(landing[0]) and from < float(landing[1])):
			paved(tool, stair, Vector2(from, from + 1.0), stair["road"], sides, Vector2(lift - PAVING, lift), shade, 2)
		if from >= float(flights.front()[0]) and from < float(flights.back()[1]):
			paved(tool, stair, Vector2(from, from + 1.0), stair["kerb"], sides, Vector2(-UNDER, KERB_HIGH), 0.88, 1)
		for beside: Array in beside_the_way(stair, sides):
			var parts := maxi(1, roundi((float(beside[1]) - float(beside[0])) / PIECE))
			paved(tool, stair, Vector2(from, from + 1.0), beside, sides, Vector2(lift - PAVING, lift), SIDE_SHADE, parts)
	for landing: Array in stair["landings"]:
		var stretch := Vector2(maxf(float(landing[0]), run.x), minf(float(landing[1]), run.y))
		if stretch.y <= stretch.x:
			continue
		var strip: Array = across_all(stair) if at_the_end(landing) else stair["stair"]
		var pieces := maxi(1, roundi((float(strip[1]) - float(strip[0])) / PIECE))
		paved(tool, stair, stretch, strip, sides, Vector2(lift - PAVING, lift), 0.95, pieces)


static func paved(tool: SurfaceTool, stair: Dictionary, run: Vector2, strip: Array, sides: Vector2, heights: Vector2,
		shade: float, across: int) -> void:
	var within_sides := [maxf(float(strip[0]), sides.x), minf(float(strip[1]), sides.y)]
	if float(within_sides[1]) - float(within_sides[0]) > JOINT:
		slab(tool, stair, run.x, run.y, within_sides, heights.x, heights.y, shade, across)


static func beside_the_way(stair: Dictionary, sides: Vector2) -> Array:
	var way := across_all(stair)
	return [[sides.x, way[0]], [way[1], sides.y]].filter(func(strip: Array) -> bool: return float(strip[1]) > float(strip[0]))


static func at_the_end(landing: Array) -> bool:
	return float(landing[0]) <= -Grid.SIZE * 0.5 or float(landing[1]) >= Grid.SIZE * 0.5


static func across_all(stair: Dictionary) -> Array:
	return [minf(float(stair["stair"][0]), float(stair["road"][0])), maxf(float(stair["stair"][1]), float(stair["road"][1]))]


static func slab(tool: SurfaceTool, stair: Dictionary, from: float, to: float, strip: Array, bottom: float, top: float,
		shade: float, across: int) -> void:
	var wide := (float(strip[1]) - float(strip[0])) / across
	var run := Vector3(to - from - JOINT, ramp(stair, to) - ramp(stair, from), 0.0)
	for piece: int in across:
		var centre := Vector3((from + to) * 0.5, (ramp(stair, from) + ramp(stair, to) + bottom + top) * 0.5,
			float(strip[0]) + wide * (piece + 0.5))
		tool.set_color(Color(shade, shade, shade))
		HouseKitCrown.append_box(tool, Vector3.ONE,
			Transform3D(Basis(run, Vector3.UP * (top - bottom), Vector3.BACK * (wide - JOINT)), centre))
