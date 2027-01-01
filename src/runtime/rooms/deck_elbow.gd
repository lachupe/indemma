class_name DeckElbow
extends RefCounted

const FIT: String = "elbow"
const TURN: StringName = &"deck_elbow"
const WITHIN: float = 0.05
const PATCH := Rect2(0.117, 0.122, 0.192, 0.133)
const PATCH_HIGH: float = 3.3
const COURSE: float = PATCH_HIGH / 3.0
const TOP := Vector2(-0.7, 2.04)
const FOOT_HALF: float = 2.7
const CLEAR: float = 0.001

static func of(view: MapRoomView, yaw: float, openings: Array) -> Vector2i:
	if view.sky != BakedRooms.UNDERGROUND or not view.deck_front.is_empty() or openings.size() != 1:
		return Vector2i.ZERO
	var arm: Vector3 = openings[0]
	if not DeckSpans.is_arm(arm) or absf(arm.x + arm.y) * 0.5 > WITHIN \
			or absf(DeckSpans.opening_reach(arm) - ObjectBridges.DECK_LENGTH * 0.5) > WITHIN:
		return Vector2i.ZERO
	var open: Array[int] = []
	for end: int in [-1, 1] as Array[int]:
		var out: Vector3 = Basis(Vector3.UP, yaw) * Vector3(end, 0.0, 0.0)
		for side: int in range(4):
			if out.dot(view.normals[side]) > 0.9 and (view.open_sides[side] or view.doors.has(Grid.SIDES[side])):
				open.append(end)
	return Vector2i(open[0], int(signf(arm.z))) if open.size() == 1 else Vector2i.ZERO

static func told(fit: Dictionary) -> Vector2i:
	return fit.get(FIT, Vector2i.ZERO)

static func of_model(model: Node3D) -> Vector2i:
	return model.get_meta(TURN, Vector2i.ZERO)

static func rects(elbow: Vector2i, width: float) -> Array[Rect2]:
	var half: float = width * 0.5
	var corner := Vector2(-half * elbow.x, -half * elbow.y)
	var reach: float = ObjectBridges.DECK_LENGTH * 0.5
	return [Rect2(corner, Vector2.ZERO).expand(Vector2(reach * elbow.x, half * elbow.y)),
		Rect2(corner, Vector2.ZERO).expand(Vector2(half * elbow.x, reach * elbow.y))]

static func holds(elbow: Vector2i, width: float, at: Vector2) -> bool:
	return rects(elbow, width).any(func(leg: Rect2) -> bool: return leg.has_point(at))

static func beyond(elbow: Vector2i) -> Array[Plane]:
	return [Plane(Vector3(-elbow.x, 0.0, elbow.y).normalized(), 0.0)]

static func turned(elbow: Vector2i, placed: Transform3D) -> Transform3D:
	var hand: float = elbow.x * elbow.y
	var over := Basis(Vector3(0.0, 0.0, hand), Vector3.UP, Vector3(hand, 0.0, 0.0))
	return Transform3D(over, Vector3.ZERO) * placed * Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO)

static func shapes(surfaces: Array[Array], placed: Transform3D, elbow: Vector2i, profile: PackedFloat32Array) -> Array[Mesh]:
	var crown: float = DrawnGround.road_lift(profile, 0.5)
	var gap: float = ObjectBridges.DECK_LENGTH / (profile.size() - 1)
	var knots: Array[Plane] = [Plane(Vector3.RIGHT, 0.0), Plane(Vector3.RIGHT, -gap * elbow.x)]
	var leg: ArrayMesh = MeshCarve.carve_surfaces(surfaces, placed, [beyond(elbow)], knots)
	var lift: Callable = func(x: float, _z: float) -> float:
		return crown - DrawnGround.road_lift(profile, x / ObjectBridges.DECK_LENGTH + 0.5) if x * elbow.x < 0.0 else 0.0
	leg = faced_out(BridgeArch.bent_mesh(leg, placed, lift, BridgeArch.steep_of(lift)))
	return [leg, ModelMeshes.mirrored(leg), pier(crown - BridgeModel.SINK, surfaces[0][2], elbow)]

static func faced_out(mesh: ArrayMesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	var stone: TriangleMesh = GpuReadback.triangles(mesh)
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index := PackedInt32Array(range(points.size()))
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			index = arrays[Mesh.ARRAY_INDEX]
		for i: int in range(0, index.size(), 3):
			var corners: PackedVector3Array = [points[index[i]], points[index[i + 1]], points[index[i + 2]]]
			var facing: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0])
			var out := Vector3.ZERO
			var against: bool = true
			for corner: int in range(i, i + 3):
				out += normals[index[corner]]
				against = against and facing.dot(normals[index[corner]]) < 0.0
			if against and is_open(stone, corners, out.normalized()):
				var second: int = index[i + 1]
				index[i + 1] = index[i + 2]
				index[i + 2] = second
		arrays[Mesh.ARRAY_INDEX] = index
		GpuReadback.add_held(result, Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, mesh.surface_get_material(surface))
	return result

static func is_open(stone: TriangleMesh, corners: PackedVector3Array, out: Vector3) -> bool:
	var middle: Vector3 = (corners[0] + corners[1] + corners[2]) / 3.0
	var looks: Array[Vector3] = [middle, middle.lerp(corners[0], 0.4), middle.lerp(corners[1], 0.4), middle.lerp(corners[2], 0.4)]
	return looks.any(func(at: Vector3) -> bool: return stone.intersect_segment(at + out * CLEAR, at + out).is_empty())

static func stand(deck: Node3D, made: Array[Mesh], placed: Transform3D, elbow: Vector2i) -> void:
	deck.add_child(BridgeHalf.node(made[1], turned(elbow, placed)))
	var foot := MeshInstance3D.new()
	foot.name = BridgeAbutment.NODE_NAME
	foot.mesh = made[2]
	deck.add_child(foot)
	deck.set_meta(TURN, elbow)

static func pier(crown: float, stone: Material, elbow: Vector2i) -> ArrayMesh:
	var top := Vector2(crown + TOP.x, TOP.y)
	var rings: Array[Vector2] = [top]
	var courses: int = ceili((top.x + RoomFloor.CHASM_DROP) / COURSE)
	for course: int in range(1, courses + 1):
		rings.append(Vector2(top.x - course * COURSE, lerpf(top.y, FOOT_HALF, float(course) / courses)))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	for quarter: int in range(4):
		var turn := Basis(Vector3.UP, quarter * PI / 2.0)
		for row: int in range(rings.size() - 1):
			var high: Vector2 = rings[row]
			var low: Vector2 = rings[row + 1]
			var corners := PackedVector3Array([Vector3(-high.y, high.x, high.y), Vector3(high.y, high.x, high.y), Vector3(low.y, low.x, low.y), Vector3(-low.y, low.x, low.y)])
			var placed: PackedVector3Array = Transform3D(turn, Vector3.ZERO) * corners
			for pick: int in range(placed.size()):
				var at: Vector3 = placed[pick]
				placed[pick] = Vector3(minf(at.x * elbow.x, top.y) * elbow.x, at.y, minf(at.z * elbow.y, top.y) * elbow.y)
			var normal: Vector3 = (placed[2] - placed[0]).cross(placed[1] - placed[0]).normalized()
			for pick: int in [0, 1, 2, 0, 2, 3] as Array[int]:
				var at: Vector3 = corners[pick]
				var shade: float = pow(clampf(1.0 + at.y / ChasmWell.BLACK_FROM, 0.0, 1.0), 1.5)
				points.append(placed[pick])
				normals.append(normal)
				uvs.append(PATCH.position + PATCH.size * Vector2(clampf(at.x / (2.0 * FOOT_HALF) + 0.5, 0.0, 1.0), pingpong((top.x - at.y) / PATCH_HIGH, 1.0)))
				colours.append(Color(shade, shade, shade))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colours
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	var plain := stone as StandardMaterial3D
	made.surface_set_material(0, stone if plain == null else MaterialLibrary.vertex_coloured(plain, plain.roughness))
	return made
