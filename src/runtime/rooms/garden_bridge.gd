extends RefCounted

const Span = preload("res://src/runtime/rooms/high_bridge.gd")
const ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")
const ELBOW := -32.0 / 3.0
const WEST := -4.0
const LANDING := 8.0
const RADIUS := 2.45
const LENGTH_SCALE := 0.5
const WALK := 1.52
const LEAF := 0.56
const HEDGE := "next_hedgerow_run_laid"
const CLUMP_TRIANGLES := 20
const CLUMPS := 370
const CLUMP_SCALE := 1.85
const CORE := 0.75
const CORE_TOP := 1.06
const CORE_COLOUR := "56703c"
const SKY_LIGHT := 1.6
const BLOOMS := 20
const BLOOM_SIZE := 0.125
const GOLDEN := 0.618034
const PLASTIC := 0.754878

static func build(deck: Node3D) -> void:
	var road := SurfaceTool.new()
	var border := SurfaceTool.new()
	var foliage := SurfaceTool.new()
	for tool: SurfaceTool in [road, border, foliage]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path: Array[Vector3] = []
	var edges: Array[Vector3] = []
	for i: int in 4:
		path.append(Vector3(ELBOW, 0, lerpf(WEST, -RADIUS, i / 4.0)))
		edges.append(Vector3.LEFT * WALK)
	for i: int in 12:
		var angle := PI * i / 24.0
		var outward := Vector3(-cos(angle), 0, sin(angle))
		path.append(Vector3(ELBOW + RADIUS, 0, -RADIUS) + RADIUS * outward)
		edges.append(outward * WALK)
	for i: int in 49:
		var t := i / 48.0
		var bend := 0.86 * sin(TAU * t) * sin(PI * t)
		path.append(Vector3(lerpf(ELBOW + RADIUS, LANDING, t), 0, bend))
		edges.append(Vector3.BACK * (WALK + 0.87 * smoothstep(0.78, 0.96, t)))
	for i: int in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var left := edges[i]
		var right := edges[i + 1]
		var caps := int(i == path.size() - 2) - int(i == 0)
		ribbon(road, a, b, left, right, -0.46, 0.0, caps)
		for side: float in [-1.0, 1.0]:
			var u := left.normalized() * (LEAF * 0.5)
			var v := right.normalized() * (LEAF * 0.5)
			var start := a + (left + u) * side
			var end := b + (right + v) * side
			ribbon(border, start, end, u, v, -0.49, 0.22, caps)
			ribbon(foliage, start, end, u * CORE, v * CORE, 0.22, CORE_TOP, caps)
	deck.set_meta(ObjectBridges.WIDTH_META, 1.2)
	deck.set_meta(ObjectBridges.RECT_META, Rect2(ELBOW * LENGTH_SCALE, -0.6, (LANDING - ELBOW) * LENGTH_SCALE, 1.2))
	Span.add(deck, Span.ROAD_NODE, road, HouseScans.shared_for("white_stone", "f7f2e3", Palette.HOUSE_WALL))
	Span.add(deck, "Edging", border, HouseScans.shared_for("pale_ashlar", "d2ccbe", Palette.HOUSE_WALL))
	Span.add(deck, "Hedges", foliage, Palette.shade(null, Color(CORE_COLOUR)))
	var lines: Array[PackedVector3Array] = []
	var halves: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		var half := PackedVector3Array()
		for i: int in path.size():
			var u := edges[i].normalized() * (LEAF * 0.5)
			line.append(scaled(path[i] + (edges[i] + u) * side))
			half.append(scaled(u) * side)
		lines.append(line)
		halves.append(half)
	leaves(deck, lines, halves)
	blooms(deck, lines, halves)

static func along(line: PackedVector3Array, half: PackedVector3Array, distance: float) -> Array[Vector3]:
	var left := distance
	for i: int in line.size() - 1:
		var step := line[i + 1] - line[i]
		var length := step.length()
		if left <= length or i == line.size() - 2:
			var t := clampf(left / length, 0.0, 1.0)
			return [line[i] + step * t, half[i].lerp(half[i + 1], t), step / length]
		left -= length
	return [line[0], half[0], Vector3.RIGHT]

static func length_of(line: PackedVector3Array) -> float:
	var length := 0.0
	for i: int in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	return length

static func leaves(deck: Node3D, lines: Array[PackedVector3Array], halves: Array[PackedVector3Array]) -> void:
	var hedge := NatureMeshes.installed(HEDGE)
	if hedge == null:
		return
	var source := GpuReadback.arrays(hedge, 0)
	var from: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
	var tangents := PackedFloat32Array()
	if source[Mesh.ARRAY_TANGENT] != null:
		tangents = source[Mesh.ARRAY_TANGENT]
	var clumps := leaf_clumps(from, source[Mesh.ARRAY_INDEX])
	var grow := CLUMP_SCALE * 1.5 / hedge.get_aabb().size.y
	var points := PackedVector3Array()
	var turned := PackedVector3Array()
	var mapped := PackedVector2Array()
	var leaned := PackedFloat32Array()
	var indices := PackedInt32Array()
	for side: int in lines.size():
		var length := length_of(lines[side])
		for i: int in CLUMPS:
			var clump := clumps[(i * 53 + side * 17) % clumps.size()]
			var spot := along(lines[side], halves[side], length * (i + 0.5) / CLUMPS)
			var at: Vector3 = spot[0]
			var out: Vector3 = spot[1]
			var tangent: Vector3 = spot[2]
			var rise := fposmod(i * GOLDEN, 1.0)
			var face := fposmod(i * PLASTIC, 1.0)
			var reach := 1.0 if face < 0.3 else -1.0
			at.y = lerpf(0.26, 1.04, rise)
			if face >= 0.62:
				reach = rise * 2.0 - 1.0
				at.y = lerpf(1.05, 1.15, fposmod(i * GOLDEN * GOLDEN, 1.0))
			at += out * reach
			var turn := Basis(Vector3.UP, atan2(-tangent.z, tangent.x) + PI * (i % 2))
			var centre := Vector3.ZERO
			for index: int in clump:
				centre += from[index]
			centre /= clump.size()
			for index: int in clump:
				indices.append(points.size())
				points.append(at + turn * ((from[index] - centre) * grow))
				turned.append((turn * normals[index] + Vector3.UP * SKY_LIGHT).normalized())
				mapped.append(uvs[index])
				if not tangents.is_empty():
					var tangent_at := turn * Vector3(tangents[index * 4], tangents[index * 4 + 1], tangents[index * 4 + 2])
					leaned.append_array(PackedFloat32Array([tangent_at.x, tangent_at.y, tangent_at.z, tangents[index * 4 + 3]]))
	var data := Array()
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = turned
	data[Mesh.ARRAY_TEX_UV] = mapped
	if not leaned.is_empty():
		data[Mesh.ARRAY_TANGENT] = leaned
	data[Mesh.ARRAY_INDEX] = indices
	part(deck, "Leaves", data, hedge.surface_get_material(0))

static func leaf_clumps(points: PackedVector3Array, indices: PackedInt32Array) -> Array[PackedInt32Array]:
	var welded: Dictionary[Vector3, int] = {}
	var ids := PackedInt32Array()
	var parent := PackedInt32Array()
	for index: int in indices:
		var key := points[index].snappedf(0.0001)
		if not welded.has(key):
			welded[key] = parent.size()
			parent.append(parent.size())
		ids.append(welded[key])
	for i: int in range(0, ids.size(), 3):
		var first := root(parent, ids[i])
		parent[root(parent, ids[i + 1])] = first
		parent[root(parent, ids[i + 2])] = first
	var found: Dictionary[int, PackedInt32Array] = {}
	for i: int in range(0, ids.size(), 3):
		var key := root(parent, ids[i])
		var corners: PackedInt32Array = found.get(key, PackedInt32Array())
		corners.append_array(indices.slice(i, i + 3))
		found[key] = corners
	var clumps: Array[PackedInt32Array] = []
	for corners: PackedInt32Array in found.values():
		if corners.size() <= CLUMP_TRIANGLES * 3:
			clumps.append(corners)
	return clumps

static func root(parent: PackedInt32Array, at: int) -> int:
	while parent[at] != at:
		at = parent[at]
	return at

static func blooms(deck: Node3D, lines: Array[PackedVector3Array], halves: Array[PackedVector3Array]) -> void:
	var level := ThornMeshes.PlantLevel.new(ThornMeshes.NEAR)
	for side: int in lines.size():
		var length := length_of(lines[side])
		for i: int in BLOOMS:
			var spot := along(lines[side], halves[side], length - 2.4 * fposmod(i * GOLDEN, 1.0))
			var crown: Vector3 = spot[0]
			var out: Vector3 = spot[1]
			crown += out * (fposmod(i * PLASTIC, 1.0) * 2.0 - 1.0)
			crown.y = 1.27 + 0.05 * sin(i * 2.1)
			flower(level, crown, Vector3.UP)
			var cluster := floori(i / 4.0)
			var climb := along(lines[side], halves[side], length * (cluster + 0.3 + side * 0.4) / 5.5 + 0.11 * (i % 4))
			var low: Vector3 = climb[0]
			var face: Vector3 = climb[1]
			var reach := 1.0 if cluster % 2 == 0 else -1.0
			low += face * (reach * 1.7)
			low.y = 0.55 + 0.13 * (i % 4) + 0.07 * (cluster % 3)
			flower(level, low, (face.normalized() * reach + Vector3.UP * 0.5).normalized())
	var data := Array()
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = level.solid.points
	data[Mesh.ARRAY_NORMAL] = level.solid.normals
	data[Mesh.ARRAY_COLOR] = level.solid.colours
	data[Mesh.ARRAY_INDEX] = level.solid.indices
	part(deck, "Blossom", data, MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE | MaterialLibrary.CULL_OFF))

static func flower(level: ThornMeshes.PlantLevel, at: Vector3, normal: Vector3) -> void:
	var axis := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.BACK).normalized()
	level.bloom(at, normal, axis.rotated(normal, at.x + at.z) * BLOOM_SIZE, Color("fff4d8"), false)

static func part(deck: Node3D, label: String, data: Array, material: Material) -> void:
	var mesh := ArrayMesh.new()
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, data)
	var shown := MeshInstance3D.new()
	shown.name = label
	shown.mesh = mesh
	shown.material_override = material
	deck.add_child(shown)

static func scaled(point: Vector3) -> Vector3:
	return Vector3(point.x * LENGTH_SCALE, point.y, point.z)

static func ribbon(tool: SurfaceTool, a: Vector3, b: Vector3, u: Vector3, v: Vector3, low: float, high: float, caps: int) -> void:
	var up := Vector3.UP * (high - low)
	var p := scaled(a - u) + Vector3.UP * low
	var q := scaled(b - v) + Vector3.UP * low
	var r := scaled(b + v) + Vector3.UP * low
	var s := scaled(a + u) + Vector3.UP * low
	BridgeAbutment.quad(tool, p, q, r, s, Vector3.DOWN)
	BridgeAbutment.quad(tool, p + up, q + up, r + up, s + up, Vector3.UP)
	BridgeAbutment.quad(tool, p, q, q + up, p + up, up.cross(q - p).normalized())
	BridgeAbutment.quad(tool, s, r, r + up, s + up, (r - s).cross(up).normalized())
	if caps < 0:
		BridgeAbutment.quad(tool, p, s, s + up, p + up, (s - p).cross(up).normalized())
	if caps > 0:
		BridgeAbutment.quad(tool, q, r, r + up, q + up, up.cross(r - q).normalized())
