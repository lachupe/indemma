class_name MallornFlet
extends RefCounted

const FOLDER: String = "house_parts/lorien/"
const DECK: String = "flet-deck"
const TOP: float = 0.13
const RAIL_AT: float = 7.73
const RAIL_TURN: float = 4.97
const GAP: float = 2.2
const LOW: String = "low"
const CHAIN: String = "chain"
const SCREEN: String = "screen"
const PIECES: Dictionary[String, String] = {LOW: "flet-rail", CHAIN: "flet-chain", SCREEN: "screen-open"}
const LONG: Dictionary[String, float] = {LOW: 2.0, CHAIN: 2.0, SCREEN: 5.0}
const AHEAD: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]

class Cloth:
	extends RefCounted

	var points: PackedVector3Array
	var normals: PackedVector3Array
	var tones: PackedColorArray
	var spots: PackedVector2Array
	var more: PackedVector2Array

	func between(a: int, b: int, share: float) -> int:
		points.append(points[a].lerp(points[b], share))
		normals.append(normals[a].lerp(normals[b], share).normalized())
		if not tones.is_empty():
			tones.append(tones[a].lerp(tones[b], share))
		if not spots.is_empty():
			spots.append(spots[a].lerp(spots[b], share))
		if not more.is_empty():
			more.append(more[a].lerp(more[b], share))
		return points.size() - 1


static func mesh_of(file: String) -> Mesh:
	return CaveKit.loaded(CaveKit.DRAWN_KEY + FOLDER + file, "res://assets/%s%s.glb" % [FOLDER, file])


static func build(view: MapRoomView, row: Dictionary) -> void:
	var hole := RoomExits.stair_hole(view) if "down" in view.vertical_exits else Rect2()
	var deck := piece(DECK, deck_mesh(hole), Vector3.UP * TOP)
	if deck == null:
		return
	deck.name = "Deck"
	view.add_child(deck)
	var corner := TypedRead.arr(row, "trunk")
	if not corner.is_empty():
		var toward := MallornFrames.pair(corner)
		var arms := piece("flet-arms", mesh_of("flet-arms"), Vector3(toward.x * Grid.SIZE * 0.5, TOP, toward.y * Grid.SIZE * 0.5))
		if arms != null:
			arms.name = "Tree"
			arms.rotation.y = arms_turn(toward)
			view.add_child(arms)
	var standing := TypedRead.text(row, "stands")
	if not standing.is_empty():
		var hall := piece(standing, mesh_of(standing), Vector3.UP * TOP)
		if hall != null:
			hall.name = "Hall"
			view.add_child(hall)
	var rail := TypedRead.text(row, "rail")
	if not rail.is_empty():
		var open: Array[bool] = []
		for side: int in 4:
			open.append(TypedRead.flag(view.shell_facts.sides[side], ShellFacts.OPENING))
		build_rails(view, rail, runs(open, MallornFrames.pair(corner) if not corner.is_empty() else Vector2.ZERO))


static func arms_turn(toward: Vector2) -> float:
	return atan2(-toward.x, -toward.y) - PI / 4.0


static func piece(file: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	if mesh == null:
		push_warning("MallornFlet: no model %s" % file)
		return null
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var worn := HouseKitCrown.piece_material(mesh)
	node.material_override = worn
	node.set_meta(&"decorative", true)
	if worn != null:
		node.set_meta(&"opaque_material", worn)
	return node


static func runs(open: Array[bool], trunk: Vector2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for side: int in 4:
		var ahead := AHEAD[side]
		var along := Vector2(-ahead.y, ahead.x)
		var spans: Array[Vector2] = [Vector2(-RAIL_TURN, RAIL_TURN)]
		if open[side]:
			spans = [Vector2(-RAIL_TURN, -GAP), Vector2(GAP, RAIL_TURN)]
		for span: Vector2 in spans:
			out.append(PackedVector2Array([ahead * RAIL_AT + along * span.x, ahead * RAIL_AT + along * span.y]))
		var corner := (ahead + along).round()
		if corner != trunk:
			out.append(PackedVector2Array([ahead * RAIL_AT + along * RAIL_TURN, ahead * RAIL_TURN + along * RAIL_AT]))
	return out


static func build_rails(view: MapRoomView, kind: String, lines: Array[PackedVector2Array]) -> void:
	var bars: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	for line: PackedVector2Array in lines:
		var way := line[1] - line[0]
		var count: int = maxi(1, roundi(way.length() / LONG[kind]))
		var turned := Basis(Vector3.UP, atan2(-way.y, way.x))
		var stretched := turned * Basis.from_scale(Vector3(way.length() / count / LONG[kind], 1.0, 1.0))
		for i: int in count:
			var at := line[0] + way * (i + 0.5) / count
			bars.append(Transform3D(stretched, Vector3(at.x, TOP, at.y)))
		for i: int in count + 1:
			var at := line[0] + way * i / count
			posts.append(Transform3D(turned, Vector3(at.x, TOP, at.y)))
		if kind == CHAIN:
			var last := line[0] + way * (count - 0.5) / count
			bars.append(Transform3D(stretched * Basis(Vector3.UP, PI), Vector3(last.x, TOP, last.y)))
	add_many(view, PIECES[kind], bars)
	if kind == LOW:
		add_many(view, "flet-rail-post", posts)


static func add_many(view: MapRoomView, file: String, poses: Array[Transform3D]) -> void:
	var mesh := mesh_of(file)
	if mesh == null or poses.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = poses.size()
	var largest: float = 0.0
	for i: int in poses.size():
		many.set_instance_transform(i, poses[i])
		largest = maxf(largest, poses[i].basis.get_scale().x)
	var node := DrawReach.batch(many, largest)
	node.name = file.to_pascal_case()
	node.material_override = HouseKitCrown.piece_material(mesh)
	node.set_meta(&"decorative", true)
	view.add_child(node)


static func deck_mesh(hole: Rect2) -> Mesh:
	var whole := mesh_of(DECK)
	if whole == null or not hole.has_area() or ModelMeshes.is_stand_in(whole):
		return whole
	return ModelMeshes.of("mallorn_deck|%.2f|%.2f|%.2f|%.2f" % [hole.position.x, hole.position.y, hole.size.x, hole.size.y],
		func() -> Mesh: return ModelMeshes.derived(whole, cut.bind(whole, hole)))


static func cut(source: Mesh, hole: Rect2) -> ArrayMesh:
	var made := ArrayMesh.new()
	for part: int in source.get_surface_count():
		var arrays: Array = GpuReadback.arrays(source, part)
		var cloth := Cloth.new()
		cloth.points = arrays[Mesh.ARRAY_VERTEX]
		cloth.normals = arrays[Mesh.ARRAY_NORMAL]
		if arrays[Mesh.ARRAY_COLOR] != null:
			cloth.tones = arrays[Mesh.ARRAY_COLOR]
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			cloth.spots = arrays[Mesh.ARRAY_TEX_UV]
		if arrays[Mesh.ARRAY_TEX_UV2] != null:
			cloth.more = arrays[Mesh.ARRAY_TEX_UV2]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i: int in range(0, order.size(), 3):
			var corners := PackedInt32Array([order[i], order[i + 1], order[i + 2]])
			for bound: Vector3 in [Vector3(1.0, 0.0, hole.position.x), Vector3(-1.0, 0.0, -hole.end.x), Vector3(0.0, 1.0, hole.position.y), Vector3(0.0, -1.0, -hole.end.y)]:
				fan(kept, side_of(cloth, corners, bound, true))
				corners = side_of(cloth, corners, bound, false)
				if corners.size() < 3:
					break
		var fresh: Array = []
		fresh.resize(Mesh.ARRAY_MAX)
		fresh[Mesh.ARRAY_VERTEX] = cloth.points
		fresh[Mesh.ARRAY_NORMAL] = cloth.normals
		if not cloth.tones.is_empty():
			fresh[Mesh.ARRAY_COLOR] = cloth.tones
		if not cloth.spots.is_empty():
			fresh[Mesh.ARRAY_TEX_UV] = cloth.spots
		if not cloth.more.is_empty():
			fresh[Mesh.ARRAY_TEX_UV2] = cloth.more
		fresh[Mesh.ARRAY_INDEX] = kept
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, fresh)
		made.surface_set_material(part, source.surface_get_material(part))
	return made


static func fan(kept: PackedInt32Array, corners: PackedInt32Array) -> void:
	for i: int in range(1, corners.size() - 1):
		kept.append_array([corners[0], corners[i], corners[i + 1]])


static func side_of(cloth: Cloth, corners: PackedInt32Array, bound: Vector3, before: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i: int in corners.size():
		var a: int = corners[i]
		var b: int = corners[(i + 1) % corners.size()]
		var far_a := (cloth.points[a].x * bound.x + cloth.points[a].z * bound.y - bound.z) * (-1.0 if before else 1.0)
		var far_b := (cloth.points[b].x * bound.x + cloth.points[b].z * bound.y - bound.z) * (-1.0 if before else 1.0)
		if far_a >= 0.0:
			out.append(a)
		if (far_a > 0.0 and far_b < 0.0) or (far_a < 0.0 and far_b > 0.0):
			out.append(cloth.between(a, b, far_a / (far_a - far_b)))
	return out
