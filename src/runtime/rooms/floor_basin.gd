class_name FloorBasin
extends RefCounted

const NODE_NAME: String = "FloorBasin"
const STONE_NAME: String = "FloorBasinStone"
const WATER_NAME: String = "FloorBasinWater"

static func build(room: MapRoomView, catalogue: MapCatalogue) -> Node3D:
	if room == null or not room.has_meta("floor_basin"):
		return null
	var existing: Node = room.get_node_or_null(NODE_NAME)
	if existing != null:
		room.remove_child(existing)
		existing.free()
	var spec: Dictionary = room.get_meta("floor_basin")
	var local_center: Vector2 = spec["local_center"]
	var root := Node3D.new()
	root.name = NODE_NAME
	root.position = Vector3(local_center.x, 0.0, local_center.y)
	root.basis = room.shape_back
	var stone := MeshInstance3D.new()
	stone.name = STONE_NAME
	stone.mesh = stone_mesh(spec)
	stone.material_override = MaterialLibrary.standard(Color.WHITE, 0.92, MaterialLibrary.VERTEX_COLOURS)
	DrawReach.none(stone)
	stone.set_meta(StandClear.WALKABLE, true)
	root.add_child(stone)
	var water := MeshInstance3D.new()
	water.name = WATER_NAME
	water.mesh = water_mesh(spec)
	DrawReach.none(water)
	var origin: Vector2 = spec["world_center"] as Vector2
	if catalogue != null and catalogue.layout != null and catalogue.room_table.has(room.id):
		var center: Vector2 = catalogue.layout.rect_of(room.id).get_center()
		origin = Vector2(center.x, -center.y) * Grid.SIZE + (spec["world_center"] as Vector2)
	WaterShaders.bind_surface(water, water_material(origin))
	root.add_child(water)
	room.add_child(root)
	return root

static func stone_mesh(spec: Dictionary) -> ArrayMesh:
	var outer: Vector2 = spec["outer_radius"]
	var wr: Vector2 = spec["water_radius"]
	var shelf: float = float(spec["shelf"])
	var water_y: float = float(spec["water"])
	var depth_y: float = float(spec["depth"])
	var rx: float = wr.x
	var rz: float = wr.y
	var curb_y: float = maxf(water_y + 0.12, -0.16)
	var submerged_y: float = maxf(depth_y + 0.05, water_y - 0.10)
	var shelf_y: float = lerpf(submerged_y, depth_y, 0.30)
	var r2x: float = maxf(rx - minf(0.10, rx * 0.15), rx * 0.05)
	var r2z: float = maxf(rz - minf(0.10, rz * 0.15), rz * 0.05)
	var r3x: float = minf(maxf(rx - shelf, r2x * 0.5), r2x * 0.96)
	var r3z: float = minf(maxf(rz - shelf, r2z * 0.5), r2z * 0.96)
	var r4x: float = minf(maxf(r3x - 0.50, r3x * 0.4), r3x * 0.85)
	var r4z: float = minf(maxf(r3z - 0.50, r3z * 0.4), r3z * 0.85)
	var rings: Array[Dictionary] = [
		{"r": outer, "y": 0.0, "c": Color(0.56, 0.52, 0.46)},
		{"r": wr, "y": curb_y, "c": Color(0.46, 0.44, 0.40)},
		{"r": Vector2(r2x, r2z), "y": submerged_y, "c": Color(0.28, 0.30, 0.31)},
		{"r": Vector2(r3x, r3z), "y": shelf_y, "c": Color(0.24, 0.27, 0.29)},
		{"r": Vector2(r4x, r4z), "y": depth_y, "c": Color(0.16, 0.19, 0.21)},
	]
	var sides: int = GroundProducer.ROUND_SIDES
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	var ring_count: int = rings.size()
	for r_idx: int in range(ring_count):
		var ring: Dictionary = rings[r_idx]
		var rad: Vector2 = ring["r"]
		var ry: float = float(ring["y"])
		var rc: Color = ring["c"]
		for i: int in range(sides):
			var angle: float = TAU * float(i) / float(sides)
			verts.append(Vector3(cos(angle) * rad.x, ry, sin(angle) * rad.y))
			norms.append(Vector3.ZERO)
			cols.append(rc)
	var center_idx: int = verts.size()
	verts.append(Vector3(0.0, depth_y, 0.0))
	norms.append(Vector3.UP)
	cols.append(Color(0.14, 0.17, 0.19))
	for r_idx: int in range(ring_count - 1):
		var base_a: int = r_idx * sides
		var base_b: int = (r_idx + 1) * sides
		for i: int in range(sides):
			var next_i: int = (i + 1) % sides
			var a0: int = base_a + i
			var a1: int = base_a + next_i
			var b0: int = base_b + i
			var b1: int = base_b + next_i
			idxs.append_array(PackedInt32Array([a0, a1, b1, a0, b1, b0]))
			var n0: Vector3 = -(verts[a1] - verts[a0]).cross(verts[b1] - verts[a0])
			var n1: Vector3 = -(verts[b1] - verts[a0]).cross(verts[b0] - verts[a0])
			norms[a0] += n0 + n1
			norms[a1] += n0
			norms[b1] += n0 + n1
			norms[b0] += n1
	var last_base: int = (ring_count - 1) * sides
	for i: int in range(sides):
		var next_i: int = (i + 1) % sides
		var p0: int = last_base + i
		var p1: int = last_base + next_i
		idxs.append_array(PackedInt32Array([p0, p1, center_idx]))
		var nc: Vector3 = -(verts[p1] - verts[p0]).cross(verts[center_idx] - verts[p0])
		norms[p0] += nc
		norms[p1] += nc
	for k: int in range(norms.size()):
		norms[k] = norms[k].normalized() if norms[k].length_squared() > 1e-10 else Vector3.UP
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idxs
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

static func water_mesh(spec: Dictionary) -> ArrayMesh:
	var wr: Vector2 = spec["water_radius"]
	var water_y: float = float(spec["water"])
	var rx: float = maxf(wr.x - minf(0.03, wr.x * 0.05), wr.x * 0.5)
	var rz: float = maxf(wr.y - minf(0.03, wr.y * 0.05), wr.y * 0.5)
	var sides: int = GroundProducer.ROUND_SIDES
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idxs := PackedInt32Array()
	for i: int in range(sides):
		var angle: float = TAU * float(i) / float(sides)
		verts.append(Vector3(cos(angle) * rx, water_y, sin(angle) * rz))
		norms.append(Vector3.UP)
	var center_idx: int = verts.size()
	verts.append(Vector3(0.0, water_y, 0.0))
	norms.append(Vector3.UP)
	for i: int in range(sides):
		idxs.append_array(PackedInt32Array([i, (i + 1) % sides, center_idx]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idxs
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

static func water_material(map_origin: Vector2) -> ShaderMaterial:
	var mat: ShaderMaterial = MaterialLibrary.fresh()
	WaterShaders.apply_inputs(mat, {
		"map_origin": map_origin,
		"room_scale": Vector2.ONE,
		"flow_north": Vector4.ZERO,
		"flow_south": Vector4.ZERO,
		"wave_gain": Vector2(0.03, 0.015),
		"foam_gain": 0.0,
		"rapids": 0.0,
		"peat": 0.0,
		"shallow_share": 0.35,
		"depth_reach": 2.2,
		"caustics": 0.25,
		"tint": Vector3(0.14, 0.24, 0.28),
		"room_look": false,
	})
	return mat
