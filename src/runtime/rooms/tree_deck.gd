class_name TreeDeck
extends RefCounted
const LapSpy_tree_deck = preload("res://tools/lap_spy.gd")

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
	LapSpy_tree_deck.lap("tree_deck:33")
	return CaveKit.loaded(CaveKit.DRAWN_KEY + path, "res://assets/%s.glb" % path)


static func piece(file: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	LapSpy_tree_deck.lap("tree_deck:37")
	if mesh == null:
		LapSpy_tree_deck.lap("tree_deck:38")
		push_warning("TreeDeck: no model %s" % file)
		LapSpy_tree_deck.lap("tree_deck:39")
		return null
	LapSpy_tree_deck.lap("tree_deck:40")
	var node := MeshInstance3D.new()
	LapSpy_tree_deck.lap("tree_deck:41")
	node.mesh = mesh
	LapSpy_tree_deck.lap("tree_deck:42")
	node.position = at
	LapSpy_tree_deck.lap("tree_deck:43")
	var worn: Material = HouseScans.piece_material(mesh)
	LapSpy_tree_deck.lap("tree_deck:44")
	if worn == null:
		LapSpy_tree_deck.lap("tree_deck:45")
		worn = HouseScans.glass_material(mesh)
	LapSpy_tree_deck.lap("tree_deck:46")
	node.material_override = worn
	LapSpy_tree_deck.lap("tree_deck:47")
	node.set_meta(&"decorative", true)
	LapSpy_tree_deck.lap("tree_deck:48")
	if worn != null:
		LapSpy_tree_deck.lap("tree_deck:49")
		node.set_meta(&"opaque_material", worn)
	LapSpy_tree_deck.lap("tree_deck:50")
	return node


static func mount(view: MapRoomView, deck: MeshInstance3D) -> void:
	LapSpy_tree_deck.lap("tree_deck:54")
	deck.name = "Deck"
	LapSpy_tree_deck.lap("tree_deck:55")
	view.add_child(deck)
	LapSpy_tree_deck.lap("tree_deck:56")
	view.set_meta(DrawnGround.WALKED_FLOOR, func(_point: Vector3) -> float: return TOP)


static func models(folder: String = MODELS) -> PackedStringArray:
	LapSpy_tree_deck.lap("tree_deck:60")
	var found: PackedStringArray = []
	LapSpy_tree_deck.lap("tree_deck:61")
	for file: String in DirAccess.get_files_at("res://assets/" + folder):
		LapSpy_tree_deck.lap("tree_deck:62")
		if file.get_extension() == "glb":
			LapSpy_tree_deck.lap("tree_deck:63")
			found.append(folder + file.get_basename())
	LapSpy_tree_deck.lap("tree_deck:64")
	for under: String in DirAccess.get_directories_at("res://assets/" + folder):
		LapSpy_tree_deck.lap("tree_deck:65")
		found.append_array(models(folder + under + "/"))
	LapSpy_tree_deck.lap("tree_deck:66")
	return found


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_tree_deck.lap("tree_deck:70")
	var holder := Node3D.new()
	LapSpy_tree_deck.lap("tree_deck:71")
	var hole: Array[PackedVector3Array] = [box(Rect2(-1.0, -1.0, 2.0, 2.0))]
	LapSpy_tree_deck.lap("tree_deck:72")
	var cut_decks: PackedStringArray = [MallornFlet.FOLDER + MallornFlet.DECK]
	LapSpy_tree_deck.lap("tree_deck:73")
	for outline: String in WoodsmanDeck.OUTLINES:
		LapSpy_tree_deck.lap("tree_deck:74")
		cut_decks.append_array([WoodsmanDeck.FOLDER + outline, WoodsmanDeck.FOLDER + outline + WoodsmanDeck.FAR])
	LapSpy_tree_deck.lap("tree_deck:75")
	for path: String in models():
		LapSpy_tree_deck.lap("tree_deck:76")
		var whole := mesh_of(path)
		LapSpy_tree_deck.lap("tree_deck:77")
		if HouseScans.piece_finish(whole).is_empty() and HouseScans.glass_material(whole) == null:
			LapSpy_tree_deck.lap("tree_deck:78")
			continue
		LapSpy_tree_deck.lap("tree_deck:79")
		holder.add_child(piece(path, whole, Vector3.ZERO))
		LapSpy_tree_deck.lap("tree_deck:80")
		if path in cut_decks:
			LapSpy_tree_deck.lap("tree_deck:81")
			holder.add_child(piece(path, cut(whole, hole), Vector3.ZERO))
	LapSpy_tree_deck.lap("tree_deck:82")
	return [{"piece": holder, "bare": true}]


static func open_sides(view: MapRoomView) -> Array[bool]:
	LapSpy_tree_deck.lap("tree_deck:86")
	var open: Array[bool] = []
	LapSpy_tree_deck.lap("tree_deck:87")
	for side: int in 4:
		LapSpy_tree_deck.lap("tree_deck:88")
		open.append(TypedRead.flag(view.shell_facts.sides[side], ShellFacts.OPENING))
	LapSpy_tree_deck.lap("tree_deck:89")
	return open


static func stair_holes(view: MapRoomView) -> Array[PackedVector3Array]:
	LapSpy_tree_deck.lap("tree_deck:93")
	var holes: Array[PackedVector3Array] = []
	LapSpy_tree_deck.lap("tree_deck:94")
	var stair := RoomExits.stair_hole(view) if "down" in view.vertical_exits else Rect2()
	LapSpy_tree_deck.lap("tree_deck:95")
	if stair.has_area():
		LapSpy_tree_deck.lap("tree_deck:96")
		holes.append(box(stair))
	LapSpy_tree_deck.lap("tree_deck:97")
	return holes


static func box(rect: Rect2) -> PackedVector3Array:
	LapSpy_tree_deck.lap("tree_deck:101")
	return PackedVector3Array([Vector3(1.0, 0.0, rect.position.x), Vector3(-1.0, 0.0, -rect.end.x), Vector3(0.0, 1.0, rect.position.y), Vector3(0.0, -1.0, -rect.end.y)])


static func swung(bounds: PackedVector3Array, angle: float) -> PackedVector3Array:
	LapSpy_tree_deck.lap("tree_deck:105")
	var turn := Basis(Vector3.UP, angle)
	LapSpy_tree_deck.lap("tree_deck:106")
	var out := PackedVector3Array()
	LapSpy_tree_deck.lap("tree_deck:107")
	for bound: Vector3 in bounds:
		LapSpy_tree_deck.lap("tree_deck:108")
		var way := turn * Vector3(bound.x, 0.0, bound.y)
		LapSpy_tree_deck.lap("tree_deck:109")
		out.append(Vector3(way.x, way.z, bound.z))
	LapSpy_tree_deck.lap("tree_deck:110")
	return out


static func runs(open: Array[bool], trunk: Vector2, gap: float = GAP) -> Array[PackedVector2Array]:
	LapSpy_tree_deck.lap("tree_deck:114")
	var out: Array[PackedVector2Array] = []
	LapSpy_tree_deck.lap("tree_deck:115")
	for side: int in 4:
		LapSpy_tree_deck.lap("tree_deck:116")
		var ahead := AHEAD[side]
		LapSpy_tree_deck.lap("tree_deck:117")
		var along := Vector2(-ahead.y, ahead.x)
		LapSpy_tree_deck.lap("tree_deck:118")
		var spans: Array[Vector2] = [Vector2(-RAIL_TURN, RAIL_TURN)]
		LapSpy_tree_deck.lap("tree_deck:119")
		if open[side]:
			LapSpy_tree_deck.lap("tree_deck:120")
			spans = [Vector2(-RAIL_TURN, -gap), Vector2(gap, RAIL_TURN)]
		LapSpy_tree_deck.lap("tree_deck:121")
		for span: Vector2 in spans:
			LapSpy_tree_deck.lap("tree_deck:122")
			out.append(PackedVector2Array([ahead * RAIL_AT + along * span.x, ahead * RAIL_AT + along * span.y]))
		LapSpy_tree_deck.lap("tree_deck:123")
		var corner := (ahead + along).round()
		LapSpy_tree_deck.lap("tree_deck:124")
		if corner != trunk:
			LapSpy_tree_deck.lap("tree_deck:125")
			out.append(PackedVector2Array([ahead * RAIL_AT + along * RAIL_TURN, ahead * RAIL_TURN + along * RAIL_AT]))
	LapSpy_tree_deck.lap("tree_deck:126")
	return out


static func build_rails(parent: Node3D, bar: String, long: float, post: String, both_ways: bool, lines: Array[PackedVector2Array]) -> void:
	LapSpy_tree_deck.lap("tree_deck:130")
	var bars: Array[Transform3D] = []
	LapSpy_tree_deck.lap("tree_deck:131")
	var posts: Array[Transform3D] = []
	LapSpy_tree_deck.lap("tree_deck:132")
	for line: PackedVector2Array in lines:
		LapSpy_tree_deck.lap("tree_deck:133")
		var way := line[1] - line[0]
		LapSpy_tree_deck.lap("tree_deck:134")
		var count: int = maxi(1, roundi(way.length() / long))
		LapSpy_tree_deck.lap("tree_deck:135")
		var turned := Basis(Vector3.UP, atan2(-way.y, way.x))
		LapSpy_tree_deck.lap("tree_deck:136")
		var stretched := turned * Basis.from_scale(Vector3(way.length() / count / long, 1.0, 1.0))
		LapSpy_tree_deck.lap("tree_deck:137")
		for i: int in count:
			LapSpy_tree_deck.lap("tree_deck:138")
			var at := line[0] + way * (i + 0.5) / count
			LapSpy_tree_deck.lap("tree_deck:139")
			bars.append(Transform3D(stretched, Vector3(at.x, TOP, at.y)))
		LapSpy_tree_deck.lap("tree_deck:140")
		for i: int in count + 1:
			LapSpy_tree_deck.lap("tree_deck:141")
			var at := line[0] + way * i / count
			LapSpy_tree_deck.lap("tree_deck:142")
			posts.append(Transform3D(turned, Vector3(at.x, TOP, at.y)))
		LapSpy_tree_deck.lap("tree_deck:143")
		if both_ways:
			LapSpy_tree_deck.lap("tree_deck:144")
			var last := line[0] + way * (count - 0.5) / count
			LapSpy_tree_deck.lap("tree_deck:145")
			bars.append(Transform3D(stretched * Basis(Vector3.UP, PI), Vector3(last.x, TOP, last.y)))
	LapSpy_tree_deck.lap("tree_deck:146")
	add_many(parent, bar, bars)
	LapSpy_tree_deck.lap("tree_deck:147")
	if not post.is_empty():
		LapSpy_tree_deck.lap("tree_deck:148")
		add_many(parent, post, posts)


static func add_many(parent: Node3D, path: String, poses: Array[Transform3D]) -> void:
	LapSpy_tree_deck.lap("tree_deck:152")
	var mesh := mesh_of(path)
	LapSpy_tree_deck.lap("tree_deck:153")
	if mesh == null or poses.is_empty():
		LapSpy_tree_deck.lap("tree_deck:154")
		return
	LapSpy_tree_deck.lap("tree_deck:155")
	var many := MultiMesh.new()
	LapSpy_tree_deck.lap("tree_deck:156")
	many.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_tree_deck.lap("tree_deck:157")
	many.mesh = mesh
	LapSpy_tree_deck.lap("tree_deck:158")
	many.instance_count = poses.size()
	LapSpy_tree_deck.lap("tree_deck:159")
	var rows := BatchPoses.to_rows(poses)
	LapSpy_tree_deck.lap("tree_deck:160")
	many.buffer = rows
	LapSpy_tree_deck.lap("tree_deck:161")
	var largest: float = 0.0
	LapSpy_tree_deck.lap("tree_deck:162")
	for pose: Transform3D in poses:
		LapSpy_tree_deck.lap("tree_deck:163")
		largest = maxf(largest, pose.basis.get_scale().x)
	LapSpy_tree_deck.lap("tree_deck:164")
	var node := DrawReach.batch(many, largest)
	LapSpy_tree_deck.lap("tree_deck:165")
	BatchPoses.hold_rows(node, rows, 12)
	LapSpy_tree_deck.lap("tree_deck:166")
	node.name = path.get_file().to_pascal_case()
	LapSpy_tree_deck.lap("tree_deck:167")
	node.material_override = HouseScans.piece_material(mesh)
	LapSpy_tree_deck.lap("tree_deck:168")
	node.set_meta(&"decorative", true)
	LapSpy_tree_deck.lap("tree_deck:169")
	PieceSurfaces.dress(node, {&"house_cutaway": true})
	LapSpy_tree_deck.lap("tree_deck:170")
	parent.add_child(node)


static func deck_mesh(path: String, holes: Array[PackedVector3Array]) -> Mesh:
	LapSpy_tree_deck.lap("tree_deck:174")
	var whole := mesh_of(path)
	LapSpy_tree_deck.lap("tree_deck:175")
	if whole == null or holes.is_empty() or ModelMeshes.is_stand_in(whole):
		LapSpy_tree_deck.lap("tree_deck:176")
		return whole
	LapSpy_tree_deck.lap("tree_deck:177")
	return ModelMeshes.of("tree_deck|%s|%s" % [path, var_to_str(holes)], func() -> Mesh: return ModelMeshes.derived(whole, cut.bind(whole, holes)))


static func cut(source: Mesh, holes: Array[PackedVector3Array]) -> ArrayMesh:
	LapSpy_tree_deck.lap("tree_deck:181")
	var made := ArrayMesh.new()
	LapSpy_tree_deck.lap("tree_deck:182")
	for part: int in source.get_surface_count():
		LapSpy_tree_deck.lap("tree_deck:183")
		var arrays: Array = GpuReadback.arrays(source, part)
		LapSpy_tree_deck.lap("tree_deck:184")
		var cloth := Cloth.new()
		LapSpy_tree_deck.lap("tree_deck:185")
		cloth.points = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_tree_deck.lap("tree_deck:186")
		cloth.normals = arrays[Mesh.ARRAY_NORMAL]
		LapSpy_tree_deck.lap("tree_deck:187")
		if arrays[Mesh.ARRAY_COLOR] != null:
			LapSpy_tree_deck.lap("tree_deck:188")
			cloth.tones = arrays[Mesh.ARRAY_COLOR]
		LapSpy_tree_deck.lap("tree_deck:189")
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			LapSpy_tree_deck.lap("tree_deck:190")
			cloth.spots = arrays[Mesh.ARRAY_TEX_UV]
		LapSpy_tree_deck.lap("tree_deck:191")
		if arrays[Mesh.ARRAY_TEX_UV2] != null:
			LapSpy_tree_deck.lap("tree_deck:192")
			cloth.more = arrays[Mesh.ARRAY_TEX_UV2]
		LapSpy_tree_deck.lap("tree_deck:193")
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		LapSpy_tree_deck.lap("tree_deck:194")
		var kept := PackedInt32Array()
		LapSpy_tree_deck.lap("tree_deck:195")
		for i: int in range(0, order.size(), 3):
			LapSpy_tree_deck.lap("tree_deck:196")
			var met := met_by(cloth.points[order[i]], cloth.points[order[i + 1]], cloth.points[order[i + 2]], holes)
			LapSpy_tree_deck.lap("tree_deck:197")
			var corners := PackedInt32Array([order[i], order[i + 1], order[i + 2]])
			LapSpy_tree_deck.lap("tree_deck:198")
			if met.is_empty():
				LapSpy_tree_deck.lap("tree_deck:199")
				kept.append_array(corners)
			else:
				LapSpy_tree_deck.lap("tree_deck:201")
				outside_of(cloth, corners, met, kept)
		LapSpy_tree_deck.lap("tree_deck:202")
		var fresh: Array = []
		LapSpy_tree_deck.lap("tree_deck:203")
		fresh.resize(Mesh.ARRAY_MAX)
		LapSpy_tree_deck.lap("tree_deck:204")
		fresh[Mesh.ARRAY_VERTEX] = cloth.points
		LapSpy_tree_deck.lap("tree_deck:205")
		fresh[Mesh.ARRAY_NORMAL] = cloth.normals
		LapSpy_tree_deck.lap("tree_deck:206")
		if not cloth.tones.is_empty():
			LapSpy_tree_deck.lap("tree_deck:207")
			fresh[Mesh.ARRAY_COLOR] = cloth.tones
		LapSpy_tree_deck.lap("tree_deck:208")
		if not cloth.spots.is_empty():
			LapSpy_tree_deck.lap("tree_deck:209")
			fresh[Mesh.ARRAY_TEX_UV] = cloth.spots
		LapSpy_tree_deck.lap("tree_deck:210")
		if not cloth.more.is_empty():
			LapSpy_tree_deck.lap("tree_deck:211")
			fresh[Mesh.ARRAY_TEX_UV2] = cloth.more
		LapSpy_tree_deck.lap("tree_deck:212")
		fresh[Mesh.ARRAY_INDEX] = kept
		LapSpy_tree_deck.lap("tree_deck:213")
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, fresh)
		LapSpy_tree_deck.lap("tree_deck:214")
		made.surface_set_material(part, source.surface_get_material(part))
	LapSpy_tree_deck.lap("tree_deck:215")
	return made


static func met_by(a: Vector3, b: Vector3, c: Vector3, holes: Array[PackedVector3Array]) -> Array[PackedVector3Array]:
	LapSpy_tree_deck.lap("tree_deck:219")
	var met: Array[PackedVector3Array] = []
	LapSpy_tree_deck.lap("tree_deck:220")
	for hole: PackedVector3Array in holes:
		LapSpy_tree_deck.lap("tree_deck:221")
		var apart := false
		LapSpy_tree_deck.lap("tree_deck:222")
		for bound: Vector3 in hole:
			LapSpy_tree_deck.lap("tree_deck:223")
			if maxf(maxf(a.x * bound.x + a.z * bound.y, b.x * bound.x + b.z * bound.y), c.x * bound.x + c.z * bound.y) <= bound.z:
				LapSpy_tree_deck.lap("tree_deck:224")
				apart = true
				LapSpy_tree_deck.lap("tree_deck:225")
				break
		LapSpy_tree_deck.lap("tree_deck:226")
		if not apart:
			LapSpy_tree_deck.lap("tree_deck:227")
			met.append(hole)
	LapSpy_tree_deck.lap("tree_deck:228")
	return met


static func outside_of(cloth: Cloth, corners: PackedInt32Array, holes: Array[PackedVector3Array], kept: PackedInt32Array) -> void:
	LapSpy_tree_deck.lap("tree_deck:232")
	var left: Array[PackedInt32Array] = [corners]
	LapSpy_tree_deck.lap("tree_deck:233")
	for hole: PackedVector3Array in holes:
		LapSpy_tree_deck.lap("tree_deck:234")
		var outside: Array[PackedInt32Array] = []
		LapSpy_tree_deck.lap("tree_deck:235")
		for shape: PackedInt32Array in left:
			LapSpy_tree_deck.lap("tree_deck:236")
			var inside := shape
			LapSpy_tree_deck.lap("tree_deck:237")
			for bound: Vector3 in hole:
				LapSpy_tree_deck.lap("tree_deck:238")
				var out := side_of(cloth, inside, bound, true)
				LapSpy_tree_deck.lap("tree_deck:239")
				if out.size() >= 3:
					LapSpy_tree_deck.lap("tree_deck:240")
					outside.append(out)
				LapSpy_tree_deck.lap("tree_deck:241")
				inside = side_of(cloth, inside, bound, false)
				LapSpy_tree_deck.lap("tree_deck:242")
				if inside.size() < 3:
					LapSpy_tree_deck.lap("tree_deck:243")
					break
		LapSpy_tree_deck.lap("tree_deck:244")
		left = outside
	LapSpy_tree_deck.lap("tree_deck:245")
	for shape: PackedInt32Array in left:
		LapSpy_tree_deck.lap("tree_deck:246")
		fan(kept, shape)


static func fan(kept: PackedInt32Array, corners: PackedInt32Array) -> void:
	LapSpy_tree_deck.lap("tree_deck:250")
	for i: int in range(1, corners.size() - 1):
		LapSpy_tree_deck.lap("tree_deck:251")
		kept.append_array([corners[0], corners[i], corners[i + 1]])


static func side_of(cloth: Cloth, corners: PackedInt32Array, bound: Vector3, before: bool) -> PackedInt32Array:
	LapSpy_tree_deck.lap("tree_deck:255")
	var out := PackedInt32Array()
	LapSpy_tree_deck.lap("tree_deck:256")
	for i: int in corners.size():
		LapSpy_tree_deck.lap("tree_deck:257")
		var a: int = corners[i]
		LapSpy_tree_deck.lap("tree_deck:258")
		var b: int = corners[(i + 1) % corners.size()]
		LapSpy_tree_deck.lap("tree_deck:259")
		var far_a := (cloth.points[a].x * bound.x + cloth.points[a].z * bound.y - bound.z) * (-1.0 if before else 1.0)
		LapSpy_tree_deck.lap("tree_deck:260")
		var far_b := (cloth.points[b].x * bound.x + cloth.points[b].z * bound.y - bound.z) * (-1.0 if before else 1.0)
		LapSpy_tree_deck.lap("tree_deck:261")
		if far_a >= 0.0:
			LapSpy_tree_deck.lap("tree_deck:262")
			out.append(a)
		LapSpy_tree_deck.lap("tree_deck:263")
		if (far_a > 0.0 and far_b < 0.0) or (far_a < 0.0 and far_b > 0.0):
			LapSpy_tree_deck.lap("tree_deck:264")
			out.append(cloth.between(a, b, far_a / (far_a - far_b)))
	LapSpy_tree_deck.lap("tree_deck:265")
	return out
