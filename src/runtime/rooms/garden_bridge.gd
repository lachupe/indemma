extends RefCounted

const Span = preload("res://src/runtime/rooms/high_bridge.gd")
const ELBOW := -32.0 / 3.0
const WEST := -4.0
const LANDING := 8.0
const RADIUS := 2.45
const LENGTH_SCALE := 0.5
const UNIT := 0.75
const METRES := Vector3(UNIT / LENGTH_SCALE, UNIT, UNIT)
const TRESTLES: Array[float] = [-3.2, 3.2]
const WALK := 1.52
const LEAF := 0.56
const GREEN := "res://assets/house_parts/rivendell_green/green-wall-ivy.glb"
const LIGHTER := Color(1.18, 1.18, 1.1)
const SHEET := 1024.0
const SPRAY := Vector2(206, 280)
const SPRAY_AT: Array[Vector2] = [Vector2(5, 295), Vector2(221, 295), Vector2(437, 295), Vector2(653, 295)]
const BLOSSOM := Vector2(150, 136)
const BLOSSOM_AT: Array[Vector2] = [Vector2(869, 5), Vector2(869, 295)]
const OUTLINE: Array[Vector2] = [Vector2(-0.88, 0.2), Vector2(-1.0, 0.45), Vector2(-0.99, 0.74), Vector2(-0.84, 0.96),
	Vector2(-0.48, 1.09), Vector2(0.0, 1.13), Vector2(0.48, 1.09), Vector2(0.84, 0.96), Vector2(0.99, 0.74),
	Vector2(1.0, 0.45), Vector2(0.88, 0.2)]
const RUN := 22
const FOOT := Vector2(0.78, 0.28)
const FOOT_SPRAYS := 129
const STATION := 0.17
const SPRAYS := 771
const END_SPRAYS := 22
const FLOWERS := 46
const SPRAY_SIZE := Vector2(0.32, 0.42)
const SPRAY_SPREAD := 1.08
const FLOWER_SIZE := Vector2(0.3, 0.27)
const SPRAY_LIFT := 0.1
const SHADE := "4a6636"
const SUNLIT := "86a55c"
const POT_IN := 0.34
const POT_ASIDE := 1.4
const GOLDEN := 0.618034
const PLASTIC := 0.754878

class Growth extends RefCounted:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var places := PackedVector2Array()
	var indices := PackedInt32Array()

	func face(a: int, b: int, c: int) -> void:
		var across := (points[b] - points[a]).cross(points[c] - points[a])
		var outward := normals[a] + normals[b] + normals[c]
		indices.append_array(PackedInt32Array([a, c, b] if across.dot(outward) > 0.0 else [a, b, c]))

	func take(other: Growth, metres: Vector3) -> void:
		var first := points.size()
		for k: int in other.points.size():
			points.append(other.points[k] / metres)
			normals.append((other.normals[k] * metres).normalized())
		colours.append_array(other.colours)
		places.append_array(other.places)
		for index: int in other.indices:
			indices.append(first + index)

	func arrays() -> Array:
		var data := Array()
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		if not colours.is_empty():
			data[Mesh.ARRAY_COLOR] = colours
		if not places.is_empty():
			data[Mesh.ARRAY_TEX_UV] = places
		data[Mesh.ARRAY_INDEX] = indices
		return data

static func build(deck: Node3D, drop: float = Grid.LEVEL_HEIGHT) -> void:
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path: Array[Vector3] = []
	var edges: Array[Vector3] = []
	path.append(Vector3(ELBOW, 0, WEST))
	edges.append(Vector3.LEFT * WALK)
	for i: int in 12:
		var angle := PI * i / 24.0
		var outward := Vector3(-cos(angle), 0, sin(angle))
		path.append(Vector3(ELBOW + RADIUS, 0, -RADIUS) + RADIUS * outward)
		edges.append(outward * WALK)
	for i: int in RUN + 1:
		var x := lerpf(ELBOW + RADIUS, LANDING, float(i) / RUN)
		path.append(Vector3(x, 0, bend_at(x)))
		edges.append(Vector3.BACK * (WALK + widening_at(x)))
	for i: int in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var under := LEAF - GardenCrossing.EDGE * 0.5 / UNIT
		var left := edges[i] + edges[i].normalized() * under
		var right := edges[i + 1] + edges[i + 1].normalized() * under
		var caps := int(i == path.size() - 2) - int(i == 0)
		ribbon(road, a, b, left, right, -GardenCrossing.SLAB / UNIT, 0.0, caps)
	deck.set_meta(ObjectBridges.WIDTH_META, 1.2)
	deck.set_meta(ObjectBridges.RECT_META, Rect2(ELBOW * LENGTH_SCALE, -0.6, (LANDING - ELBOW) * LENGTH_SCALE, 1.2))
	Span.add(deck, Span.ROAD_NODE, road, HouseScans.shared_for(GardenCrossing.STONE, GardenCrossing.WHITE, Palette.HOUSE_WALL))
	edge_with_coping(deck, path, edges)
	carry(deck, drop)
	var body := Growth.new()
	var leaves := Growth.new()
	for side: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		var half := PackedVector3Array()
		for i: int in path.size():
			var u := edges[i].normalized() * (LEAF * 0.5)
			line.append(scaled(path[i] + (edges[i] + u) * side))
			half.append(scaled(u) * side)
		grow_body(body, line, half)
		grow_foot(body, line, half)
		grow_leaves(leaves, line, half)
	landing_pots(deck, body, leaves)
	plant(deck, body, leaves)

static func landing_pots(deck: Node3D, body: Growth, leaves: Growth) -> void:
	var clay := GardenCrossing.started()
	var herbs := Growth.new()
	var blooms := Growth.new()
	for side: int in [-1, 1]:
		GardenCrossing.pot(clay, herbs, blooms, Vector3(LANDING * UNIT - POT_IN, 0.0, POT_ASIDE * side), side + 1)
	body.take(herbs, METRES)
	leaves.take(blooms, METRES)
	GardenCrossing.stand(deck, "Pots", clay, GardenCrossing.shape_of(METRES), GardenCrossing.CLAY, GardenCrossing.CLAY_TONE)

static func edge_with_coping(deck: Node3D, path: Array[Vector3], edges: Array[Vector3]) -> void:
	var tool := GardenCrossing.started()
	var inset := GardenCrossing.EDGE * 0.5
	for side: float in [-1.0, 1.0]:
		var line: Array[PackedVector3Array] = []
		for i: int in path.size():
			var out := edges[i].normalized()
			line.append(GardenCrossing.coping((path[i] + edges[i] * side) * UNIT + out * side * (LEAF * UNIT - inset), out, -GardenCrossing.DEEP, GardenCrossing.COPING))
		GardenCrossing.loft(tool, line)
		for end: int in 2:
			var out := edges[-end].normalized()
			var along := (path[1] - path[0] if end == 0 else path[-2] - path[-1]).normalized()
			var brim := (path[-end] + edges[-end] * side) * UNIT + along * inset
			var across: Array[PackedVector3Array] = []
			for reach: float in [0.0, LEAF * UNIT - GardenCrossing.EDGE]:
				across.append(GardenCrossing.coping(brim + out * side * reach, along, -GardenCrossing.DEEP, GardenCrossing.COPING))
			GardenCrossing.loft(tool, across)
	GardenCrossing.stand(deck, "Edging", tool, GardenCrossing.shape_of(METRES))

static func bend_at(x: float) -> float:
	var t := inverse_lerp(ELBOW + RADIUS, LANDING, x)
	return 0.86 * sin(TAU * t) * sin(PI * t)

static func widening_at(x: float) -> float:
	return 0.87 * smoothstep(0.78, 0.96, inverse_lerp(ELBOW + RADIUS, LANDING, x))

static func edge_line(x: float) -> float:
	return (WALK + widening_at(x) + LEAF * 0.5) * UNIT

static func carry(deck: Node3D, drop: float) -> void:
	var tool := GardenCrossing.started()
	var height := drop - GardenCrossing.DEEP
	var spring := GardenCrossing.SPRING - drop
	for at: float in TRESTLES:
		var middle := bend_at(at / UNIT) * UNIT
		GardenCrossing.trestle(tool, Vector3(at, -drop, middle), Vector3.BACK, edge_line(at / UNIT), height)
		for toward: float in [-1.0, 1.0]:
			if at + toward * TRESTLES[1] > TRESTLES[1]:
				continue
			for side: float in [-1.0, 1.0]:
				var line := PackedVector3Array()
				for i: int in 13:
					var angle := PI * 0.5 * i / 12.0
					var x := at + toward * TRESTLES[1] * 0.95 * (1.0 - cos(angle))
					line.append(Vector3(x, lerpf(spring, -GardenCrossing.DEEP, sin(angle)), bend_at(x / UNIT) * UNIT + edge_line(x / UNIT) * side))
				GardenCrossing.rib(tool, line)
	var head := LANDING * UNIT
	var stair := (GardenCrossing.ORDINARY + GardenCrossing.EDGE) * 0.5
	GardenCrossing.trestle(tool, Vector3(head + 0.1, -drop, 0.0), Vector3.BACK, stair, height)
	GardenCrossing.returns(tool, head, stair, (WALK + widening_at(LANDING)) * UNIT)
	GardenCrossing.stand(deck, "Supports", tool, GardenCrossing.shape_of(METRES))

static func plant(deck: Node3D, body: Growth, leaves: Growth, shape := Basis.IDENTITY) -> void:
	part(deck, "Hedges", body, Palette.both(Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)), shape)
	var id := deck.get_instance_id()
	KitLoad.late(GREEN, func(real: Resource) -> void: leaf_out(instance_from_id(id) as Node3D, leaves, real as PackedScene, shape))

static func warm_drawn() -> Array[Dictionary]:
	var deck := Node3D.new()
	build(deck)
	return [{"piece": deck}]

static func leaf_out(deck: Node3D, leaves: Growth, model: PackedScene, shape := Basis.IDENTITY) -> void:
	var green := CaveKit.from_scene(model) if deck != null else null
	var painted := green.surface_get_material(0) as StandardMaterial3D if green != null else null
	if painted != null:
		DrawReach.none(part(deck, "Leaves", leaves, Palette.shade(painted, LIGHTER, 1.0), shape))

static func part(deck: Node3D, label: String, growth: Growth, material: Material, shape := Basis.IDENTITY) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, growth.arrays())
	var shown := MeshInstance3D.new()
	shown.name = label
	shown.mesh = mesh
	shown.material_override = material
	shown.basis = shape
	deck.add_child(shown)
	return shown

static func length_of(line: PackedVector3Array) -> float:
	var length := 0.0
	for i: int in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	return length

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

static func skin(spot: Array[Vector3], distance: float, share: float) -> Array[Vector3]:
	var at := share * (OUTLINE.size() - 1)
	var knot := mini(floori(at), OUTLINE.size() - 2)
	var shape := OUTLINE[knot].lerp(OUTLINE[knot + 1], at - knot)
	var swell := 1.0 + 0.045 * sin(distance * 2.9) + 0.025 * sin(distance * 6.7 + 1.0)
	var out := spot[1]
	var point := spot[0] + out * (shape.x * swell)
	point.y = OUTLINE[0].y + (shape.y - OUTLINE[0].y) * swell
	var normal := (out.normalized() * shape.x + Vector3.UP * (1.2 * smoothstep(0.55, 1.13, shape.y))).normalized()
	return [point, normal]

static func grow_body(body: Growth, line: PackedVector3Array, half: PackedVector3Array) -> void:
	var length := length_of(line)
	var stations := ceili(length / STATION)
	var ring := OUTLINE.size()
	var first := body.points.size()
	for i: int in stations + 1:
		var distance := length * i / stations
		var spot := along(line, half, distance)
		for k: int in ring:
			var here := skin(spot, distance, float(k) / (ring - 1))
			body.points.append(here[0])
			body.normals.append(here[1])
			body.colours.append(Color(SHADE).lerp(Color(SUNLIT), smoothstep(0.2, 1.1, here[0].y)))
			if i > 0 and k > 0:
				var now := first + i * ring + k
				body.face(now, now - 1, now - ring)
				body.face(now - 1, now - ring - 1, now - ring)
	for end: int in 2:
		var spot := along(line, half, length * end)
		var from := body.points.size()
		for k: int in ring:
			body.points.append(body.points[first + end * stations * ring + k])
			body.normals.append(spot[2] * (end * 2.0 - 1.0))
			body.colours.append(body.colours[first + end * stations * ring + k])
			if k > 1:
				body.face(from, from + k - 1, from + k)

static func grow_foot(body: Growth, line: PackedVector3Array, half: PackedVector3Array) -> void:
	for face_: float in [-1.0, 1.0]:
		var first := body.points.size()
		for i: int in line.size():
			for height: float in [0.0, FOOT.y]:
				body.points.append(line[i] + half[i] * (FOOT.x * face_) + Vector3.UP * height)
				body.normals.append(half[i].normalized() * face_)
				body.colours.append(Color(SHADE).darkened(0.4 if height == 0.0 else 0.0))
			if i > 0:
				var now := first + i * 2
				body.face(now - 2, now, now + 1)
				body.face(now - 2, now + 1, now - 1)

static func grow_leaves(leaves: Growth, line: PackedVector3Array, half: PackedVector3Array) -> void:
	var length := length_of(line)
	for i: int in SPRAYS:
		var distance := length * (i + 0.5) / SPRAYS
		var here := skin(along(line, half, distance), distance, lerpf(0.02, 0.98, fposmod(i * GOLDEN, 1.0)))
		var turn := (fposmod(i * PLASTIC, 1.0) - 0.5) * lerpf(0.9, TAU, smoothstep(0.6, 0.95, here[1].y))
		spray(leaves, here, turn, SPRAY_SPREAD, i)
	for i: int in FOOT_SPRAYS:
		var spot := along(line, half, length * (i + 0.5) / FOOT_SPRAYS)
		var side := 1.0 if i % 2 == 0 else -1.0
		spray(leaves, at_foot(spot, side, fposmod(i * GOLDEN, 1.0)), (fposmod(i * PLASTIC, 1.0) - 0.5) * 0.9, 1.0, i)
	for end: int in 2:
		var spot := along(line, half, length * end)
		for i: int in END_SPRAYS:
			var at := spot[0] + spot[1] * (0.75 * (fposmod(i * GOLDEN, 1.0) * 2.0 - 1.0))
			at.y = lerpf(0.2, 0.95, (i + 0.5) / END_SPRAYS)
			card(leaves, at, spot[2] * (end * 2.0 - 1.0), fposmod(i * PLASTIC, 1.0) - 0.5, SPRAY_SIZE, SPRAY_AT[i % 4], SPRAY, SPRAY_LIFT)
	for i: int in FLOWERS:
		var spread := fposmod(i * GOLDEN, 1.0)
		var distance := length * (spread if i % 3 > 0 else 1.0 - 0.18 * spread)
		var here := skin(along(line, half, distance), distance, lerpf(0.18, 0.82, fposmod(i * PLASTIC, 1.0)))
		card(leaves, here[0] + here[1] * 0.07, here[1], i * 2.4, FLOWER_SIZE, BLOSSOM_AT[i % 2], BLOSSOM, 0.0)

static func spray(leaves: Growth, here: Array[Vector3], turn: float, size: float, lot: int) -> void:
	card(leaves, here[0], here[1], turn, SPRAY_SIZE * size * lerpf(0.85, 1.15, fposmod(lot * PLASTIC * 7.0, 1.0)), SPRAY_AT[lot % 4], SPRAY, SPRAY_LIFT)

static func at_foot(spot: Array[Vector3], side: float, share: float) -> Array[Vector3]:
	return [spot[0] + spot[1] * (FOOT.x * side) + Vector3.UP * lerpf(0.2, 0.3, share), spot[1].normalized() * side]

static func card(leaves: Growth, at: Vector3, normal: Vector3, turn: float, size: Vector2, corner: Vector2, extent: Vector2, lift: float) -> void:
	var climb := Vector3.UP - normal * normal.y
	if climb.length() < 0.2:
		climb = Vector3.RIGHT - normal * normal.x
	climb = climb.normalized().rotated(normal, turn)
	var wide := climb.cross(normal) * (size.x * 0.5)
	var tall := (climb + normal * lift).normalized() * size.y
	var low := at - tall * 0.45 + normal * 0.03
	var lit := (normal + Vector3.UP * 0.6).normalized()
	var first := leaves.points.size()
	for spot: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
		leaves.points.append(low + wide * (spot.x * 2.0 - 1.0) + tall * (1.0 - spot.y))
		leaves.normals.append(lit)
		leaves.places.append((corner + extent * spot) / SHEET)
	leaves.face(first, first + 1, first + 2)
	leaves.face(first, first + 2, first + 3)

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
