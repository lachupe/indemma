extends RefCounted

const Span = preload("res://src/runtime/rooms/high_bridge.gd")
const ELBOW := -32.0 / 3.0
const WEST := -4.0
const LANDING := 8.0
const RADIUS := 2.45
const LENGTH_SCALE := 0.5
const WALK := 1.52
const LEAF := 0.56
const HEDGES_NODE := "Hedges"
const HEDGE_PIECE := "rivendell_bridge_hedge"
const HEDGE_KEY := "garden_hedge|" + HEDGE_PIECE
const UNITS_PER_METRE := 4.0 / 3.0
const CLEAR := 0.03
const EDGE_UNDER_CURB := 0.92
const CUT_TURN := PI / 18.0
const CUT_LENGTH := 1.0
const SPLIT_OVER := 0.45
const END_SHARE := 0.94
const BLOOM_RED := 0.45
const BLOOM_FOOT := 0.2
const POSITION := 0
const NORMAL := 3
const TANGENT := 6
const COLOUR := 10
const UV := 14
const STRIDE := 16

class Rail:
	extends RefCounted

	var points: PackedVector3Array
	var across: PackedVector3Array
	var along := PackedFloat32Array([0.0])
	var low := PackedFloat32Array()
	var high := PackedFloat32Array()
	var cuts := PackedFloat32Array()

	func _init(line: PackedVector3Array, sides: PackedVector3Array) -> void:
		points = line
		across = sides
		low.resize(points.size())
		low.fill(-INF)
		high.resize(points.size())
		high.fill(INF)
		var turned := 0.0
		var since := 0.0
		for i: int in range(1, points.size()):
			var step := points[i] - points[i - 1]
			along.append(along[i - 1] + step.length())
			var spread := _cross(across[i - 1], across[i])
			if absf(spread) > 0.00001:
				_limit(i - 1, _cross(step, across[i]) / spread)
				_limit(i, _cross(step, across[i - 1]) / spread)
			turned += across[i - 1].angle_to(across[i])
			since += step.length()
			if turned >= CUT_TURN or since >= CUT_LENGTH:
				cuts.append(along[i])
				turned = 0.0
				since = 0.0

	static func _cross(a: Vector3, b: Vector3) -> float:
		return a.x * b.z - a.z * b.x

	func _limit(i: int, reach: float) -> void:
		if reach > 0.0:
			high[i] = minf(high[i], reach)
		else:
			low[i] = maxf(low[i], reach)

	func length() -> float:
		return along[-1]

	func segment(s: float) -> int:
		return clampi(along.bsearch(s, false) - 1, 0, points.size() - 2)

	func side_at(s: float) -> Vector3:
		var i := segment(s)
		return across[i].lerp(across[i + 1], inverse_lerp(along[i], along[i + 1], s)).normalized()

	func at(s: float, off: float, up: float) -> Vector3:
		var i := segment(s)
		var from := points[i] + across[i] * clampf(off, low[i], high[i])
		var to := points[i + 1] + across[i + 1] * clampf(off, low[i + 1], high[i + 1])
		return from.lerp(to, inverse_lerp(along[i], along[i + 1], s)) + Vector3.UP * up

static func build(deck: Node3D) -> void:
	var hedge: Mesh = hedges()
	var road := SurfaceTool.new()
	var border := SurfaceTool.new()
	var foliage := SurfaceTool.new()
	for tool: SurfaceTool in [road, border, foliage]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := course()
	var path := way[0]
	var edges := way[1]
	var edge_width := LEAF if hedge == null else EDGE_UNDER_CURB
	var edge_top := 0.22 if hedge == null else 0.0
	for i: int in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var left := edges[i]
		var right := edges[i + 1]
		var caps := int(i == path.size() - 2) - int(i == 0)
		ribbon(road, a, b, left, right, -0.46, 0.0, caps)
		for side: float in [-1.0, 1.0]:
			var u := left.normalized() * (edge_width * 0.5)
			var v := right.normalized() * (edge_width * 0.5)
			var start := a + (left + u) * side
			var end := b + (right + v) * side
			ribbon(border, start, end, u, v, -0.49, edge_top, caps)
			if hedge == null:
				ribbon(foliage, start, end, u, v, 0.22, 1.16, caps)
	deck.set_meta(ObjectBridges.WIDTH_META, 1.2)
	deck.set_meta(ObjectBridges.RECT_META, Rect2(ELBOW * LENGTH_SCALE, -0.6, (LANDING - ELBOW) * LENGTH_SCALE, 1.2))
	Span.add(deck, Span.ROAD_NODE, road, HouseScans.shared_for("white_stone", "f7f2e3", Palette.HOUSE_WALL))
	Span.add(deck, "Edging", border, HouseScans.shared_for("pale_ashlar", "d2ccbe", Palette.HOUSE_WALL))
	if hedge == null:
		Span.add(deck, HEDGES_NODE, foliage, Palette.shade(null, Color("386537")))
		return
	var drawn := MeshInstance3D.new()
	drawn.name = HEDGES_NODE
	drawn.mesh = hedge
	deck.add_child(drawn)

static func course() -> Array[PackedVector3Array]:
	var path := PackedVector3Array()
	var edges := PackedVector3Array()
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
	return [path, edges]

static func rails(model: Mesh) -> Array[Rail]:
	var box := model.get_aabb()
	var off := maxf(-box.position.z, box.end.z) * UNITS_PER_METRE + CLEAR
	var way := course()
	var made: Array[Rail] = []
	for side: float in [-1.0, 1.0]:
		var rim := PackedVector3Array()
		for i: int in way[0].size():
			rim.append(way[0][i] + way[1][i] * side)
		var normals := across_of(rim)
		var line := PackedVector3Array()
		for i: int in rim.size():
			line.append(rim[i] + normals[i] * signf(normals[i].dot(way[1][i] * side)) * off)
		made.append(Rail.new(line, across_of(line)))
	return made

static func across_of(line: PackedVector3Array) -> PackedVector3Array:
	var made := PackedVector3Array()
	for i: int in line.size():
		made.append((line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).cross(Vector3.UP).normalized())
	return made

static func hedges() -> Mesh:
	return ModelMeshes.of(HEDGE_KEY, func() -> Mesh:
		var model: Mesh = NatureMeshes.mesh(HEDGE_PIECE)
		return null if model == null else bent(model, rails(model)))

static func bent(model: Mesh, lines: Array[Rail]) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in model.get_surface_count():
		var source := GpuReadback.arrays(model, surface)
		var triangles := triangles_of(source, model.get_aabb())
		var out: Array[PackedFloat32Array] = []
		for rail: Rail in lines:
			lay(out, triangles, model.get_aabb(), rail)
		var at := made.get_surface_count()
		GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays_of(out, source))
		made.surface_set_material(at, model.surface_get_material(surface))
	return made

static func triangles_of(source: Array, box: AABB) -> Array[Array]:
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var order := PackedInt32Array()
	if source[Mesh.ARRAY_INDEX] != null:
		order = source[Mesh.ARRAY_INDEX]
	if order.is_empty():
		order.resize(points.size())
		for i: int in points.size():
			order[i] = i
	var middle := box.get_center().x
	var half := box.size.x * 0.5
	var made: Array[Array] = []
	for first: int in range(0, order.size(), 3):
		var triangle: Array[PackedFloat32Array] = []
		for k: int in 3:
			var vertex := vertex_of(source, order[first + k])
			var x := vertex[POSITION] - middle
			vertex[POSITION] = signf(x) * half if absf(x) >= half * END_SHARE else x
			triangle.append(vertex)
		made.append(triangle)
	return made

static func vertex_of(source: Array, i: int) -> PackedFloat32Array:
	var made := PackedFloat32Array()
	made.resize(STRIDE)
	var point: Vector3 = (source[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]
	var normal: Vector3 = (source[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i]
	for k: int in 3:
		made[POSITION + k] = point[k]
		made[NORMAL + k] = normal[k]
	if source[Mesh.ARRAY_TANGENT] != null:
		for k: int in 4:
			made[TANGENT + k] = (source[Mesh.ARRAY_TANGENT] as PackedFloat32Array)[i * 4 + k]
	if source[Mesh.ARRAY_COLOR] != null:
		var colour: Color = (source[Mesh.ARRAY_COLOR] as PackedColorArray)[i]
		for k: int in 4:
			made[COLOUR + k] = colour[k]
	if source[Mesh.ARRAY_TEX_UV] != null:
		var uv: Vector2 = (source[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i]
		made[UV] = uv.x
		made[UV + 1] = uv.y
	return made

static func lay(out: Array[PackedFloat32Array], triangles: Array[Array], box: AABB, rail: Rail) -> void:
	var half := box.size.x * 0.5
	var runs := maxi(1, roundi(rail.length() / (box.size.x * UNITS_PER_METRE)))
	var span := rail.length() / runs
	for run: int in runs:
		var from := span * run
		var cuts := PackedFloat32Array()
		for s: float in rail.cuts:
			if s > from and s < from + span:
				cuts.append((s - from) / span * box.size.x - half)
		for triangle: Array[PackedFloat32Array] in triangles:
			for piece: Array[PackedFloat32Array] in split(triangle, cuts):
				for k: int in range(1, piece.size() - 1):
					for vertex: PackedFloat32Array in [piece[0], piece[k], piece[k + 1]]:
						out.append(mapped(vertex, rail, from, span / box.size.x, half))
			if run == runs - 1 and blossom(triangle):
				for k: int in [2, 1, 0]:
					var mirrored := triangle[k].duplicate()
					for axis: int in [POSITION + 2, NORMAL + 2, TANGENT + 2, TANGENT + 3]:
						mirrored[axis] = -mirrored[axis]
					out.append(mapped(mirrored, rail, from, span / box.size.x, half))

static func blossom(triangle: Array[PackedFloat32Array]) -> bool:
	return triangle.all(func(vertex: PackedFloat32Array) -> bool:
		return vertex[COLOUR] > BLOOM_RED and vertex[POSITION + 1] > BLOOM_FOOT)

static func split(triangle: Array[PackedFloat32Array], cuts: PackedFloat32Array) -> Array[Array]:
	var low := minf(triangle[0][POSITION], minf(triangle[1][POSITION], triangle[2][POSITION]))
	var high := maxf(triangle[0][POSITION], maxf(triangle[1][POSITION], triangle[2][POSITION]))
	var made: Array[Array] = []
	var rest := triangle
	if high - low > SPLIT_OVER:
		for cut: float in cuts:
			if cut > low and cut < high:
				made.append(clipped(rest, cut, -1.0))
				rest = clipped(rest, cut, 1.0)
	made.append(rest)
	return made

static func clipped(polygon: Array[PackedFloat32Array], cut: float, side: float) -> Array[PackedFloat32Array]:
	var made: Array[PackedFloat32Array] = []
	for i: int in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var inside_a := (a[POSITION] - cut) * side >= 0.0
		if inside_a:
			made.append(a)
		if inside_a != ((b[POSITION] - cut) * side >= 0.0):
			var t := inverse_lerp(a[POSITION], b[POSITION], cut)
			var between := a.duplicate()
			for k: int in STRIDE:
				between[k] = lerpf(a[k], b[k], t)
			made.append(between)
	return made

static func mapped(vertex: PackedFloat32Array, rail: Rail, from: float, stretch: float, half: float) -> PackedFloat32Array:
	var s := from + (vertex[POSITION] + half) * stretch
	var side := rail.side_at(s)
	var frame := Basis(Vector3.UP.cross(side), Vector3.UP, side)
	var point := scaled(rail.at(s, vertex[POSITION + 2] * UNITS_PER_METRE, vertex[POSITION + 1] * UNITS_PER_METRE))
	var normal := frame * Vector3(vertex[NORMAL], vertex[NORMAL + 1], vertex[NORMAL + 2])
	normal = Vector3(normal.x / LENGTH_SCALE, normal.y, normal.z).normalized()
	var tangent := scaled(frame * Vector3(vertex[TANGENT], vertex[TANGENT + 1], vertex[TANGENT + 2])).normalized()
	var made := vertex.duplicate()
	for k: int in 3:
		made[POSITION + k] = point[k]
		made[NORMAL + k] = normal[k]
		made[TANGENT + k] = tangent[k]
	return made

static func arrays_of(vertices: Array[PackedFloat32Array], source: Array) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for vertex: PackedFloat32Array in vertices:
		order.append(points.size())
		points.append(Vector3(vertex[POSITION], vertex[POSITION + 1], vertex[POSITION + 2]))
		normals.append(Vector3(vertex[NORMAL], vertex[NORMAL + 1], vertex[NORMAL + 2]))
		tangents.append_array(vertex.slice(TANGENT, TANGENT + 4))
		colours.append(Color(vertex[COLOUR], vertex[COLOUR + 1], vertex[COLOUR + 2], vertex[COLOUR + 3]))
		uvs.append(Vector2(vertex[UV], vertex[UV + 1]))
	var made: Array = []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_INDEX] = order
	if source[Mesh.ARRAY_TANGENT] != null:
		made[Mesh.ARRAY_TANGENT] = tangents
	if source[Mesh.ARRAY_COLOR] != null:
		made[Mesh.ARRAY_COLOR] = colours
	if source[Mesh.ARRAY_TEX_UV] != null:
		made[Mesh.ARRAY_TEX_UV] = uvs
	return made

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
