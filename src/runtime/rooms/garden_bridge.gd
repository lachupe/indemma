extends RefCounted

const Span = preload("res://src/runtime/rooms/high_bridge.gd")
const ELBOW := -32.0 / 3.0
const WEST := -4.0
const LANDING := 8.0
const RADIUS := 2.45
const LENGTH_SCALE := 0.5
const WALK := 1.52
const LEAF := 0.56

static func build(deck: Node3D) -> void:
	var road := SurfaceTool.new()
	var border := SurfaceTool.new()
	var foliage := SurfaceTool.new()
	var shoots := SurfaceTool.new()
	var blossom := SurfaceTool.new()
	for tool: SurfaceTool in [road, border, foliage, shoots, blossom]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array()
	var faces := PackedInt32Array()
	BarrierRocks._icosphere(points, faces, 0)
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
			ribbon(foliage, start, end, u, v, 0.22, 1.16, caps)
			var tip := start.lerp(end, 0.5)
			for j: int in 3:
				var seed := i * 7.3 + j * 2.1 + side
				var crown := tip + (u + v) * (j - 1) * 0.42
				crown.y = 1.14 + 0.09 * sin(seed)
				tuft(shoots if sin(seed * 3.0) > 0 else foliage, crown, 0.32, points, faces)
				if i >= path.size() - 10:
					tuft(blossom, crown + Vector3.UP * 0.28, 0.09, points, faces)
	deck.set_meta(ObjectBridges.WIDTH_META, 1.2)
	deck.set_meta(ObjectBridges.RECT_META, Rect2(ELBOW * LENGTH_SCALE, -0.6, (LANDING - ELBOW) * LENGTH_SCALE, 1.2))
	Span.add(deck, Span.ROAD_NODE, road, HouseScans.shared_for("white_stone", "f7f2e3", Palette.HOUSE_WALL))
	Span.add(deck, "Edging", border, HouseScans.shared_for("pale_ashlar", "d2ccbe", Palette.HOUSE_WALL))
	Span.add(deck, "Hedges", foliage, Palette.shade(null, Color("386537")))
	Span.add(deck, "Shoots", shoots, Palette.shade(null, Color("70964b")))
	Span.add(deck, "Blossom", blossom, Palette.shade(null, Color("ffdbb0")))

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

static func tuft(tool: SurfaceTool, center: Vector3, radius: float, points: PackedVector3Array, faces: PackedInt32Array) -> void:
	var turn := Basis(Vector3.UP, center.x + center.z)
	for i: int in range(faces.size() - 1, -1, -1):
		var normal := turn * points[faces[i]]
		tool.set_normal(Vector3(normal.x / LENGTH_SCALE, normal.y, normal.z).normalized())
		tool.add_vertex(scaled(center + normal * radius))
