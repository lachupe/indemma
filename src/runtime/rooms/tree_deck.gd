class_name TreeDeck
extends RefCounted

const MODELS: String = "house_parts/"
const TOP: float = 0.13
const RAIL_AT: float = 7.73
const RAIL_TURN: float = 4.97
const GAP: float = 2.2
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


static func mesh_of(path: String) -> Mesh:
	return CaveKit.loaded(CaveKit.DRAWN_KEY + path, "res://assets/%s.glb" % path)


static func piece(file: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	if mesh == null:
		push_warning("TreeDeck: no model %s" % file)
		return null
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var worn: Material = HouseScans.piece_material(mesh)
	if worn == null:
		worn = HouseScans.glass_material(mesh)
	node.material_override = worn
	node.set_meta(&"decorative", true)
	if worn != null:
		node.set_meta(&"opaque_material", worn)
	return node


static func mount(view: MapRoomView, deck: MeshInstance3D) -> void:
	deck.name = "Deck"
	view.add_child(deck)
	view.set_meta(DrawnGround.WALKED_FLOOR, func(_point: Vector3) -> float: return TOP)


static func models(folder: String = MODELS) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at("res://assets/" + folder):
		if file.get_extension() == "glb":
			found.append(folder + file.get_basename())
	for under: String in DirAccess.get_directories_at("res://assets/" + folder):
		found.append_array(models(folder + under + "/"))
	return found


static func warm_drawn() -> Array[Dictionary]:
	var holder := Node3D.new()
	var hole: Array[PackedVector3Array] = [box(Rect2(-1.0, -1.0, 2.0, 2.0))]
	var cut_decks: PackedStringArray = [MallornFlet.FOLDER + MallornFlet.DECK]
	for outline: String in WoodsmanDeck.OUTLINES:
		cut_decks.append_array([WoodsmanDeck.FOLDER + outline, WoodsmanDeck.FOLDER + outline + WoodsmanDeck.FAR])
	for path: String in models():
		var whole := mesh_of(path)
		if HouseScans.piece_finish(whole).is_empty() and HouseScans.glass_material(whole) == null:
			continue
		holder.add_child(piece(path, whole, Vector3.ZERO))
		if path in cut_decks:
			holder.add_child(piece(path, cut(whole, hole), Vector3.ZERO))
	return [{"piece": holder, "bare": true}]


static func open_sides(view: MapRoomView) -> Array[bool]:
	var open: Array[bool] = []
	for side: int in 4:
		open.append(TypedRead.flag(view.shell_facts.sides[side], ShellFacts.OPENING))
	return open


static func stair_holes(view: MapRoomView) -> Array[PackedVector3Array]:
	var holes: Array[PackedVector3Array] = []
	var stair := RoomExits.stair_hole(view) if "down" in view.vertical_exits else Rect2()
	if stair.has_area():
		holes.append(box(stair))
	return holes


static func box(rect: Rect2) -> PackedVector3Array:
	return PackedVector3Array([Vector3(1.0, 0.0, rect.position.x), Vector3(-1.0, 0.0, -rect.end.x), Vector3(0.0, 1.0, rect.position.y), Vector3(0.0, -1.0, -rect.end.y)])


static func swung(bounds: PackedVector3Array, angle: float) -> PackedVector3Array:
	var turn := Basis(Vector3.UP, angle)
	var out := PackedVector3Array()
	for bound: Vector3 in bounds:
		var way := turn * Vector3(bound.x, 0.0, bound.y)
		out.append(Vector3(way.x, way.z, bound.z))
	return out


static func runs(open: Array[bool], trunk: Vector2, gap: float = GAP) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for side: int in 4:
		var ahead := AHEAD[side]
		var along := Vector2(-ahead.y, ahead.x)
		var spans: Array[Vector2] = [Vector2(-RAIL_TURN, RAIL_TURN)]
		if open[side]:
			spans = [Vector2(-RAIL_TURN, -gap), Vector2(gap, RAIL_TURN)]
		for span: Vector2 in spans:
			out.append(PackedVector2Array([ahead * RAIL_AT + along * span.x, ahead * RAIL_AT + along * span.y]))
		var corner := (ahead + along).round()
		if corner != trunk:
			out.append(PackedVector2Array([ahead * RAIL_AT + along * RAIL_TURN, ahead * RAIL_TURN + along * RAIL_AT]))
	return out


static func build_rails(parent: Node3D, bar: String, long: float, post: String, both_ways: bool, lines: Array[PackedVector2Array]) -> void:
	var bars: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	for line: PackedVector2Array in lines:
		var way := line[1] - line[0]
		var count: int = maxi(1, roundi(way.length() / long))
		var turned := Basis(Vector3.UP, atan2(-way.y, way.x))
		var stretched := turned * Basis.from_scale(Vector3(way.length() / count / long, 1.0, 1.0))
		for i: int in count:
			var at := line[0] + way * (i + 0.5) / count
			bars.append(Transform3D(stretched, Vector3(at.x, TOP, at.y)))
		for i: int in count + 1:
			var at := line[0] + way * i / count
			posts.append(Transform3D(turned, Vector3(at.x, TOP, at.y)))
		if both_ways:
			var last := line[0] + way * (count - 0.5) / count
			bars.append(Transform3D(stretched * Basis(Vector3.UP, PI), Vector3(last.x, TOP, last.y)))
	add_many(parent, bar, bars)
	if not post.is_empty():
		add_many(parent, post, posts)


static func add_many(parent: Node3D, path: String, poses: Array[Transform3D]) -> void:
	var mesh := mesh_of(path)
	if mesh == null or poses.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = poses.size()
	var rows := BatchPoses.to_rows(poses)
	many.buffer = rows
	var largest: float = 0.0
	for pose: Transform3D in poses:
		largest = maxf(largest, pose.basis.get_scale().x)
	var node := DrawReach.batch(many, largest)
	BatchPoses.hold_rows(node, rows, 12)
	node.name = path.get_file().to_pascal_case()
	node.material_override = HouseScans.piece_material(mesh)
	node.set_meta(&"decorative", true)
	PieceSurfaces.dress(node, {&"house_cutaway": true})
	parent.add_child(node)


static func deck_mesh(path: String, holes: Array[PackedVector3Array]) -> Mesh:
	var whole := mesh_of(path)
	if whole == null or holes.is_empty() or ModelMeshes.is_stand_in(whole):
		return whole
	return ModelMeshes.of("tree_deck|%s|%s" % [path, var_to_str(holes)], func() -> Mesh: return ModelMeshes.derived(whole, cut.bind(whole, holes)))


static func cut(source: Mesh, holes: Array[PackedVector3Array]) -> ArrayMesh:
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
			var met := met_by(cloth.points[order[i]], cloth.points[order[i + 1]], cloth.points[order[i + 2]], holes)
			var corners := PackedInt32Array([order[i], order[i + 1], order[i + 2]])
			if met.is_empty():
				kept.append_array(corners)
			else:
				outside_of(cloth, corners, met, kept)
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


static func met_by(a: Vector3, b: Vector3, c: Vector3, holes: Array[PackedVector3Array]) -> Array[PackedVector3Array]:
	var met: Array[PackedVector3Array] = []
	for hole: PackedVector3Array in holes:
		var apart := false
		for bound: Vector3 in hole:
			if maxf(maxf(a.x * bound.x + a.z * bound.y, b.x * bound.x + b.z * bound.y), c.x * bound.x + c.z * bound.y) <= bound.z:
				apart = true
				break
		if not apart:
			met.append(hole)
	return met


static func outside_of(cloth: Cloth, corners: PackedInt32Array, holes: Array[PackedVector3Array], kept: PackedInt32Array) -> void:
	var left: Array[PackedInt32Array] = [corners]
	for hole: PackedVector3Array in holes:
		var outside: Array[PackedInt32Array] = []
		for shape: PackedInt32Array in left:
			var inside := shape
			for bound: Vector3 in hole:
				var out := side_of(cloth, inside, bound, true)
				if out.size() >= 3:
					outside.append(out)
				inside = side_of(cloth, inside, bound, false)
				if inside.size() < 3:
					break
		left = outside
	for shape: PackedInt32Array in left:
		fan(kept, shape)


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
