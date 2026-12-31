extends RefCounted
const LapSpy_garden_bridge = preload("res://tools/lap_spy.gd")

const Span = preload("res://src/runtime/rooms/high_bridge.gd")
const ELBOW := -32.0 / 3.0
const WEST := -4.0
const LANDING := 8.0
const RADIUS := 2.45
const LENGTH_SCALE := 0.5
const WALK := 1.52
const LEAF := 0.56

static func build(deck: Node3D) -> void:
	LapSpy_garden_bridge.lap("garden_bridge:13")
	var road := SurfaceTool.new()
	LapSpy_garden_bridge.lap("garden_bridge:14")
	var border := SurfaceTool.new()
	LapSpy_garden_bridge.lap("garden_bridge:15")
	var foliage := SurfaceTool.new()
	LapSpy_garden_bridge.lap("garden_bridge:16")
	var shoots := SurfaceTool.new()
	LapSpy_garden_bridge.lap("garden_bridge:17")
	var blossom := SurfaceTool.new()
	LapSpy_garden_bridge.lap("garden_bridge:18")
	for tool: SurfaceTool in [road, border, foliage, shoots, blossom]:
		LapSpy_garden_bridge.lap("garden_bridge:19")
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_garden_bridge.lap("garden_bridge:20")
	var points := PackedVector3Array()
	LapSpy_garden_bridge.lap("garden_bridge:21")
	var faces := PackedInt32Array()
	LapSpy_garden_bridge.lap("garden_bridge:22")
	BarrierRocks.icosphere(points, faces, 0)
	LapSpy_garden_bridge.lap("garden_bridge:23")
	var path: Array[Vector3] = []
	LapSpy_garden_bridge.lap("garden_bridge:24")
	var edges: Array[Vector3] = []
	LapSpy_garden_bridge.lap("garden_bridge:25")
	for i: int in 4:
		LapSpy_garden_bridge.lap("garden_bridge:26")
		path.append(Vector3(ELBOW, 0, lerpf(WEST, -RADIUS, i / 4.0)))
		LapSpy_garden_bridge.lap("garden_bridge:27")
		edges.append(Vector3.LEFT * WALK)
	LapSpy_garden_bridge.lap("garden_bridge:28")
	for i: int in 12:
		LapSpy_garden_bridge.lap("garden_bridge:29")
		var angle := PI * i / 24.0
		LapSpy_garden_bridge.lap("garden_bridge:30")
		var outward := Vector3(-cos(angle), 0, sin(angle))
		LapSpy_garden_bridge.lap("garden_bridge:31")
		path.append(Vector3(ELBOW + RADIUS, 0, -RADIUS) + RADIUS * outward)
		LapSpy_garden_bridge.lap("garden_bridge:32")
		edges.append(outward * WALK)
	LapSpy_garden_bridge.lap("garden_bridge:33")
	for i: int in 49:
		LapSpy_garden_bridge.lap("garden_bridge:34")
		var t := i / 48.0
		LapSpy_garden_bridge.lap("garden_bridge:35")
		var bend := 0.86 * sin(TAU * t) * sin(PI * t)
		LapSpy_garden_bridge.lap("garden_bridge:36")
		path.append(Vector3(lerpf(ELBOW + RADIUS, LANDING, t), 0, bend))
		LapSpy_garden_bridge.lap("garden_bridge:37")
		edges.append(Vector3.BACK * (WALK + 0.87 * smoothstep(0.78, 0.96, t)))
	LapSpy_garden_bridge.lap("garden_bridge:38")
	for i: int in path.size() - 1:
		LapSpy_garden_bridge.lap("garden_bridge:39")
		var a := path[i]
		LapSpy_garden_bridge.lap("garden_bridge:40")
		var b := path[i + 1]
		LapSpy_garden_bridge.lap("garden_bridge:41")
		var left := edges[i]
		LapSpy_garden_bridge.lap("garden_bridge:42")
		var right := edges[i + 1]
		LapSpy_garden_bridge.lap("garden_bridge:43")
		var caps := int(i == path.size() - 2) - int(i == 0)
		LapSpy_garden_bridge.lap("garden_bridge:44")
		ribbon(road, a, b, left, right, -0.46, 0.0, caps)
		LapSpy_garden_bridge.lap("garden_bridge:45")
		for side: float in [-1.0, 1.0]:
			LapSpy_garden_bridge.lap("garden_bridge:46")
			var u := left.normalized() * (LEAF * 0.5)
			LapSpy_garden_bridge.lap("garden_bridge:47")
			var v := right.normalized() * (LEAF * 0.5)
			LapSpy_garden_bridge.lap("garden_bridge:48")
			var start := a + (left + u) * side
			LapSpy_garden_bridge.lap("garden_bridge:49")
			var end := b + (right + v) * side
			LapSpy_garden_bridge.lap("garden_bridge:50")
			ribbon(border, start, end, u, v, -0.49, 0.22, caps)
			LapSpy_garden_bridge.lap("garden_bridge:51")
			ribbon(foliage, start, end, u, v, 0.22, 1.16, caps)
			LapSpy_garden_bridge.lap("garden_bridge:52")
			var tip := start.lerp(end, 0.5)
			LapSpy_garden_bridge.lap("garden_bridge:53")
			for j: int in 3:
				LapSpy_garden_bridge.lap("garden_bridge:54")
				var seed := i * 7.3 + j * 2.1 + side
				LapSpy_garden_bridge.lap("garden_bridge:55")
				var crown := tip + (u + v) * (j - 1) * 0.42
				LapSpy_garden_bridge.lap("garden_bridge:56")
				crown.y = 1.14 + 0.09 * sin(seed)
				LapSpy_garden_bridge.lap("garden_bridge:57")
				tuft(shoots if sin(seed * 3.0) > 0 else foliage, crown, 0.32, points, faces)
				LapSpy_garden_bridge.lap("garden_bridge:58")
				if i >= path.size() - 10:
					LapSpy_garden_bridge.lap("garden_bridge:59")
					tuft(blossom, crown + Vector3.UP * 0.28, 0.09, points, faces)
	LapSpy_garden_bridge.lap("garden_bridge:60")
	deck.set_meta(ObjectBridges.WIDTH_META, 1.2)
	LapSpy_garden_bridge.lap("garden_bridge:61")
	deck.set_meta(ObjectBridges.RECT_META, Rect2(ELBOW * LENGTH_SCALE, -0.6, (LANDING - ELBOW) * LENGTH_SCALE, 1.2))
	LapSpy_garden_bridge.lap("garden_bridge:62")
	Span.add(deck, Span.ROAD_NODE, road, HouseScans.shared_for("white_stone", "f7f2e3", Palette.HOUSE_WALL))
	LapSpy_garden_bridge.lap("garden_bridge:63")
	Span.add(deck, "Edging", border, HouseScans.shared_for("pale_ashlar", "d2ccbe", Palette.HOUSE_WALL))
	LapSpy_garden_bridge.lap("garden_bridge:64")
	Span.add(deck, "Hedges", foliage, Palette.shade(null, Color("386537")))
	LapSpy_garden_bridge.lap("garden_bridge:65")
	Span.add(deck, "Shoots", shoots, Palette.shade(null, Color("70964b")))
	LapSpy_garden_bridge.lap("garden_bridge:66")
	Span.add(deck, "Blossom", blossom, Palette.shade(null, Color("ffdbb0")))

static func scaled(point: Vector3) -> Vector3:
	LapSpy_garden_bridge.lap("garden_bridge:69")
	return Vector3(point.x * LENGTH_SCALE, point.y, point.z)

static func ribbon(tool: SurfaceTool, a: Vector3, b: Vector3, u: Vector3, v: Vector3, low: float, high: float, caps: int) -> void:
	LapSpy_garden_bridge.lap("garden_bridge:72")
	var up := Vector3.UP * (high - low)
	LapSpy_garden_bridge.lap("garden_bridge:73")
	var p := scaled(a - u) + Vector3.UP * low
	LapSpy_garden_bridge.lap("garden_bridge:74")
	var q := scaled(b - v) + Vector3.UP * low
	LapSpy_garden_bridge.lap("garden_bridge:75")
	var r := scaled(b + v) + Vector3.UP * low
	LapSpy_garden_bridge.lap("garden_bridge:76")
	var s := scaled(a + u) + Vector3.UP * low
	LapSpy_garden_bridge.lap("garden_bridge:77")
	BridgeAbutment.quad(tool, p, q, r, s, Vector3.DOWN)
	LapSpy_garden_bridge.lap("garden_bridge:78")
	BridgeAbutment.quad(tool, p + up, q + up, r + up, s + up, Vector3.UP)
	LapSpy_garden_bridge.lap("garden_bridge:79")
	BridgeAbutment.quad(tool, p, q, q + up, p + up, up.cross(q - p).normalized())
	LapSpy_garden_bridge.lap("garden_bridge:80")
	BridgeAbutment.quad(tool, s, r, r + up, s + up, (r - s).cross(up).normalized())
	LapSpy_garden_bridge.lap("garden_bridge:81")
	if caps < 0:
		LapSpy_garden_bridge.lap("garden_bridge:82")
		BridgeAbutment.quad(tool, p, s, s + up, p + up, (s - p).cross(up).normalized())
	LapSpy_garden_bridge.lap("garden_bridge:83")
	if caps > 0:
		LapSpy_garden_bridge.lap("garden_bridge:84")
		BridgeAbutment.quad(tool, q, r, r + up, q + up, up.cross(r - q).normalized())

static func tuft(tool: SurfaceTool, center: Vector3, radius: float, points: PackedVector3Array, faces: PackedInt32Array) -> void:
	LapSpy_garden_bridge.lap("garden_bridge:87")
	var turn := Basis(Vector3.UP, center.x + center.z)
	LapSpy_garden_bridge.lap("garden_bridge:88")
	for i: int in range(faces.size() - 1, -1, -1):
		LapSpy_garden_bridge.lap("garden_bridge:89")
		var normal := turn * points[faces[i]]
		LapSpy_garden_bridge.lap("garden_bridge:90")
		tool.set_normal(Vector3(normal.x / LENGTH_SCALE, normal.y, normal.z).normalized())
		LapSpy_garden_bridge.lap("garden_bridge:91")
		tool.add_vertex(scaled(center + normal * radius))
