class_name RoomFaces
extends RefCounted
const LapSpy_room_faces = preload("res://tools/lap_spy.gd")



static func build_face(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary) -> void:
	LapSpy_room_faces.lap("room_faces:7")
	if view.surfaced:
		LapSpy_room_faces.lap("room_faces:8")
		return
	LapSpy_room_faces.lap("room_faces:9")
	step = in_piece(step, view.piece_span)
	LapSpy_room_faces.lap("room_faces:10")
	var rows: FaceRows = RoomFill.of(view._catalogue).face_rows(view.id, side, view.land_segment, view._piece, step) \
		if view._catalogue != null else null
	LapSpy_room_faces.lap("room_faces:12")
	if rows == null:
		LapSpy_room_faces.lap("room_faces:13")
		rows = face_rows(view.face_input(RoomGroundFrame.ground_segment(view)), side, plane, step)
	LapSpy_room_faces.lap("room_faces:14")
	attach(view, surface, side, plane, rows)
	LapSpy_room_faces.lap("room_faces:15")
	if rows.nothing:
		LapSpy_room_faces.lap("room_faces:16")
		return
	LapSpy_room_faces.lap("room_faces:17")
	stand_blind(view, surface, side, plane, step)

static func stand_blind(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary) -> void:
	LapSpy_room_faces.lap("room_faces:20")
	for opening: Vector3 in step.get("blind", [] as Array[Vector3]):
		LapSpy_room_faces.lap("room_faces:21")
		if view.piece_span == Vector2.ZERO or absf(opening.x) <= Grid.SIZE * 0.5:
			LapSpy_room_faces.lap("room_faces:22")
			var held: Node3D = RoomGroundFrame.ground_side(view, surface, side)
			LapSpy_room_faces.lap("room_faces:23")
			var through: bool = (step.get("passage", [] as Array[Vector3]) as Array).has(opening)
			LapSpy_room_faces.lap("room_faces:24")
			var dark: MeshInstance3D = blind_rock(view.normals[side], plane, opening, blind_rise(step), view.kit_tint, blind_back(step), blind_lift(step),
				view.floor_tint() if through else Color.TRANSPARENT,
				float(step.get("blind_top", 0.0)), blind_low(step))
			LapSpy_room_faces.lap("room_faces:27")
			if blind_rise(step) > 0.0:
				LapSpy_room_faces.lap("room_faces:28")
				hang_on_room(view, held, dark)
			else:
				LapSpy_room_faces.lap("room_faces:30")
				held.add_child(dark)

static func hang_on_room(view: MapRoomView, held: Node3D, dark: Node3D) -> void:
	LapSpy_room_faces.lap("room_faces:33")
	var walk: Node = held
	LapSpy_room_faces.lap("room_faces:34")
	while walk != null and walk != view:
		LapSpy_room_faces.lap("room_faces:35")
		if walk is Node3D:
			LapSpy_room_faces.lap("room_faces:36")
			dark.transform = (walk as Node3D).transform * dark.transform
		LapSpy_room_faces.lap("room_faces:37")
		walk = walk.get_parent()
	LapSpy_room_faces.lap("room_faces:38")
	view.add_child(dark)

static func blind_rise(step: Dictionary) -> float:
	LapSpy_room_faces.lap("room_faces:41")
	return float(step.get("ground", step["rise"]))

static func blind_back(step: Dictionary) -> float:
	LapSpy_room_faces.lap("room_faces:44")
	return maxf(BLIND_BACK, float(step.get("blind_back", 0.0)))

static func blind_lift(step: Dictionary) -> float:
	LapSpy_room_faces.lap("room_faces:47")
	return blind_back(step) + BLIND_OVER if bool(step.get("blind_over", false)) else 0.0

static func blind_into(normal: Vector3, rise: float) -> Vector3:
	LapSpy_room_faces.lap("room_faces:50")
	return -normal if rise < 0.0 else normal

static func blind_low(step: Dictionary) -> Vector2:
	LapSpy_room_faces.lap("room_faces:53")
	return step.get("blind_low", Vector2.ZERO)

static func blind_box(normal: Vector3, plane: Vector3, opening: Vector3, rise: float, back: float = BLIND_BACK, under: float = FACE_TOE) -> AABB:
	LapSpy_room_faces.lap("room_faces:56")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:57")
	var low: float = minf(rise, 0.0) - under
	LapSpy_room_faces.lap("room_faces:58")
	var high: float = opening.z + FACE_TOE + BLIND_MARGIN
	LapSpy_room_faces.lap("room_faces:59")
	if not is_zero_approx(rise):
		LapSpy_room_faces.lap("room_faces:60")
		high = minf(high, maxf(rise, 0.0) + SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION))
	LapSpy_room_faces.lap("room_faces:61")
	var middle: Vector3 = plane + tangent * opening.x * (tangent.x + tangent.z) + blind_into(normal, rise) * (back + BLIND_THICK * 0.5)
	LapSpy_room_faces.lap("room_faces:62")
	var size: Vector3 = tangent.abs() * (opening.y + BLIND_MARGIN) * 2.0 + normal.abs() * BLIND_THICK + Vector3.UP * (high - low)
	LapSpy_room_faces.lap("room_faces:63")
	return AABB(middle + Vector3.UP * (low + high) * 0.5 - size * 0.5, size)

static func blind_rock(normal: Vector3, plane: Vector3, opening: Vector3, rise: float, tint: Color, back: float = BLIND_BACK, lift: float = 0.0, floor_in: Color = Color.TRANSPARENT, wall_top: float = 0.0, low: Vector2 = Vector2.ZERO) -> MeshInstance3D:
	LapSpy_room_faces.lap("room_faces:66")
	var through: bool = floor_in.a > 0.0
	LapSpy_room_faces.lap("room_faces:67")
	var box: AABB = blind_box(normal, plane, opening, rise, back, PASSAGE_UNDER if through else FACE_TOE)
	LapSpy_room_faces.lap("room_faces:68")
	var node := MeshInstance3D.new()
	LapSpy_room_faces.lap("room_faces:69")
	node.name = "Blind"
	LapSpy_room_faces.lap("room_faces:70")
	var into: Vector3 = blind_into(normal, rise)
	LapSpy_room_faces.lap("room_faces:71")
	var mesh: PrimitiveMesh = blind_mesh(into, box.size, lift)
	LapSpy_room_faces.lap("room_faces:72")
	node.set_meta(BLIND, into)
	LapSpy_room_faces.lap("room_faces:73")
	node.mesh = mesh
	LapSpy_room_faces.lap("room_faces:74")
	node.position = box.get_center()
	LapSpy_room_faces.lap("room_faces:75")
	var cut: Dictionary = {}
	LapSpy_room_faces.lap("room_faces:76")
	if lift > 0.0 or low.y > 0.0:
		LapSpy_room_faces.lap("room_faces:77")
		var floor_at: float = plane.y - box.get_center().y
		LapSpy_room_faces.lap("room_faces:78")
		var top: float = box.size.y * 0.5
		LapSpy_room_faces.lap("room_faces:79")
		if wall_top > 0.0:
			LapSpy_room_faces.lap("room_faces:80")
			top = minf(top, floor_at + wall_top)
		LapSpy_room_faces.lap("room_faces:81")
		cut = OpeningDark.opening_cut(into, opening.y + BLIND_JOINT, top, back + BLIND_THICK * 0.5, Vector2(opening.y - low.x + BLIND_JOINT, floor_at + low.y) if low.y > 0.0 else Vector2.INF)
	LapSpy_room_faces.lap("room_faces:82")
	cut["one_way"] = into
	LapSpy_room_faces.lap("room_faces:83")
	if through:
		LapSpy_room_faces.lap("room_faces:84")
		var gate := Vector4(opening.y * PASSAGE_WIDE, opening.z - PASSAGE_HEAD, plane.y - box.get_center().y, back + BLIND_THICK * 0.5)
		LapSpy_room_faces.lap("room_faces:85")
		node.material_override = OpeningDark.passage(into, gate, floor_in, OpeningDark.ROCK * tint, lift, cut)
	else:
		LapSpy_room_faces.lap("room_faces:87")
		node.material_override = OpeningDark.volume(mesh, into, OpeningDark.ROCK * tint, lift, cut)
	LapSpy_room_faces.lap("room_faces:88")
	SightLand.mark(node)
	LapSpy_room_faces.lap("room_faces:89")
	DrawReach.none(node)
	LapSpy_room_faces.lap("room_faces:90")
	return node

static func blind_mesh(into: Vector3, size: Vector3, lift: float) -> PrimitiveMesh:
	LapSpy_room_faces.lap("room_faces:93")
	if lift <= 0.0:
		LapSpy_room_faces.lap("room_faces:94")
		var solid := BoxMesh.new()
		LapSpy_room_faces.lap("room_faces:95")
		solid.size = size
		LapSpy_room_faces.lap("room_faces:96")
		return solid
	LapSpy_room_faces.lap("room_faces:97")
	var front := QuadMesh.new()
	LapSpy_room_faces.lap("room_faces:98")
	var along_x: bool = absf(into.x) > absf(into.z)
	LapSpy_room_faces.lap("room_faces:99")
	front.orientation = PlaneMesh.FACE_X if along_x else PlaneMesh.FACE_Z
	LapSpy_room_faces.lap("room_faces:100")
	front.size = Vector2(size.z if along_x else size.x, size.y)
	LapSpy_room_faces.lap("room_faces:101")
	front.center_offset = -into * BLIND_THICK * 0.5
	LapSpy_room_faces.lap("room_faces:102")
	front.flip_faces = into.x + into.z > 0.0
	LapSpy_room_faces.lap("room_faces:103")
	return front

static func in_piece(step: Dictionary, span: Vector2) -> Dictionary:
	LapSpy_room_faces.lap("room_faces:106")
	if span.y <= 0.0 or not (step.has("openings") or step.has("footing") or step.has("stairs")):
		LapSpy_room_faces.lap("room_faces:107")
		return step
	LapSpy_room_faces.lap("room_faces:108")
	var piece: Dictionary = step.duplicate()
	LapSpy_room_faces.lap("room_faces:109")
	for key: String in ["openings", "footing", "blind", "passage", "stairs"]:
		LapSpy_room_faces.lap("room_faces:110")
		if not step.has(key):
			LapSpy_room_faces.lap("room_faces:111")
			continue
		LapSpy_room_faces.lap("room_faces:112")
		var moved: Array[Vector3] = []
		LapSpy_room_faces.lap("room_faces:113")
		for opening: Vector3 in step[key]:
			LapSpy_room_faces.lap("room_faces:114")
			moved.append(Vector3((opening.x - span.x) / span.y, opening.y / span.y, opening.z))
		LapSpy_room_faces.lap("room_faces:115")
		piece[key] = moved
	LapSpy_room_faces.lap("room_faces:116")
	return piece

static func full_wall(baked: Dictionary, gates: bool) -> bool:
	LapSpy_room_faces.lap("room_faces:119")
	return RoomBuild.wall_run(baked, -Grid.SIZE * 0.5, Grid.SIZE * 0.5, gates)

## Whether the bake's wall alone holds a drop of `rise`: it runs the whole side and its courses stand, without a gap, from
## the lower floor to the upper one.
static func wall_holds_drop(baked: Dictionary, rise: float) -> bool:
	LapSpy_room_faces.lap("room_faces:124")
	return full_wall(baked, false) and wall_reach(baked, rise) >= maxf(rise, 0.0) - SidePieces.STANDS_FROM

static func wall_reach(baked: Dictionary, rise: float) -> float:
	LapSpy_room_faces.lap("room_faces:127")
	var reach: float = minf(rise, 0.0)
	LapSpy_room_faces.lap("room_faces:128")
	for course: Vector2 in TypedRead.arr(baked, "heights"):
		LapSpy_room_faces.lap("room_faces:129")
		if course.x <= reach + SidePieces.STANDS_FROM:
			LapSpy_room_faces.lap("room_faces:130")
			reach = maxf(reach, course.y)
	LapSpy_room_faces.lap("room_faces:131")
	return reach

static func stand_on_walls(steps: Array[Dictionary], catalogue: MapCatalogue, id: String) -> void:
	LapSpy_room_faces.lap("room_faces:134")
	var build := RoomBuild.new(catalogue, null)
	LapSpy_room_faces.lap("room_faces:135")
	if not catalogue.room_table.has(id) or build.in_shell(id):
		LapSpy_room_faces.lap("room_faces:136")
		return
	LapSpy_room_faces.lap("room_faces:137")
	var facts: Array[Dictionary] = []
	LapSpy_room_faces.lap("room_faces:138")
	for side: int in range(4):
		LapSpy_room_faces.lap("room_faces:139")
		var step: Dictionary = steps[side]
		LapSpy_room_faces.lap("room_faces:140")
		if not bool(step.get("face", false)) or bool(step.get("plinth", false)) or bool(step.get("climb", false)) \
				or bool(step.get("ledge", false)) or str(step.get("kind", "")) == "tree":
			LapSpy_room_faces.lap("room_faces:142")
			continue
		LapSpy_room_faces.lap("room_faces:143")
		if facts.is_empty():
			LapSpy_room_faces.lap("room_faces:144")
			facts = build.read_sides(id)
		LapSpy_room_faces.lap("room_faces:145")
		var footing: Array[Vector3] = wall_footing(facts[side], FaceInput.NORMALS[side], float(step["rise"]))
		LapSpy_room_faces.lap("room_faces:146")
		if not footing.is_empty():
			LapSpy_room_faces.lap("room_faces:147")
			step["footing"] = footing

static func wall_footing(baked: Dictionary, normal: Vector3, rise: float) -> Array[Vector3]:
	LapSpy_room_faces.lap("room_faces:150")
	var footing: Array[Vector3] = []
	LapSpy_room_faces.lap("room_faces:151")
	var reach: float = wall_reach(baked, rise)
	LapSpy_room_faces.lap("room_faces:152")
	if reach <= minf(rise, 0.0) + SidePieces.STANDS_FROM:
		LapSpy_room_faces.lap("room_faces:153")
		return footing
	LapSpy_room_faces.lap("room_faces:154")
	for span: Dictionary in TypedRead.arr(baked, "stretches"):
		LapSpy_room_faces.lap("room_faces:155")
		var from: float = float(span["from"])
		LapSpy_room_faces.lap("room_faces:156")
		var to: float = float(span["to"])
		LapSpy_room_faces.lap("room_faces:157")
		if RoomBuild.wall_run(baked, from, to):
			LapSpy_room_faces.lap("room_faces:158")
			var run: float = normal.x - normal.z
			LapSpy_room_faces.lap("room_faces:159")
			footing.append(Vector3((from + to) * 0.5 * run, (to - from) * 0.5, reach))
	LapSpy_room_faces.lap("room_faces:160")
	return footing

static func retaining_lining(baked: Dictionary, finish: Dictionary) -> String:
	LapSpy_room_faces.lap("room_faces:163")
	return str(finish["lining"]) if not finish.is_empty() and full_wall(baked, false) else ""

static func retaining_material(view: MapRoomView, side: int, rows: FaceRows) -> ShaderMaterial:
	LapSpy_room_faces.lap("room_faces:166")
	if rows.cliff or rows.lip or rows.leaves or not rows.rocks.is_empty() or view.room_build == null:
		LapSpy_room_faces.lap("room_faces:167")
		return null
	LapSpy_room_faces.lap("room_faces:168")
	var rise: float = float(rows.metas.get(&"face_rise", 0.0))
	LapSpy_room_faces.lap("room_faces:169")
	if is_zero_approx(rise):
		LapSpy_room_faces.lap("room_faces:170")
		return null
	LapSpy_room_faces.lap("room_faces:171")
	if StreetDressing.fenced(view.catalogue_of(), view.id, side):
		LapSpy_room_faces.lap("room_faces:172")
		return StreetDressing.edge_material("earth", true) as ShaderMaterial
	LapSpy_room_faces.lap("room_faces:173")
	var baked := RoomBuild.side(view, side)
	LapSpy_room_faces.lap("room_faces:174")
	if not bool(baked.get("walled", false)):
		LapSpy_room_faces.lap("room_faces:175")
		return null
	LapSpy_room_faces.lap("room_faces:176")
	var edge := view.room_build.edge_at(view.id, side)
	LapSpy_room_faces.lap("room_faces:177")
	if edge == null or edge.through:
		LapSpy_room_faces.lap("room_faces:178")
		return null
	LapSpy_room_faces.lap("room_faces:179")
	var far: String = edge.b if edge.a == view.id else edge.a
	LapSpy_room_faces.lap("room_faces:180")
	var lower := view.id if rise > 0.0 else far
	LapSpy_room_faces.lap("room_faces:181")
	var higher := far if rise > 0.0 else view.id
	LapSpy_room_faces.lap("room_faces:182")
	var sockets := BuildingIndex.resolved(view.catalogue_of(), "sockets")
	LapSpy_room_faces.lap("room_faces:183")
	var kind := "stone" if sockets.has(lower) and full_wall(baked, false) else retaining_finish(baked, BuildingIndex.resolved(view.catalogue_of(), "finishes"), lower, higher)
	LapSpy_room_faces.lap("room_faces:184")
	if kind.is_empty():
		LapSpy_room_faces.lap("room_faces:185")
		return null
	LapSpy_room_faces.lap("room_faces:186")
	return HouseScans.material_for(kind, "", Palette.HOUSE_WALL) as ShaderMaterial

static func retaining_line(baked: Dictionary, fenced: bool) -> float:
	LapSpy_room_faces.lap("room_faces:189")
	if fenced or baked.has("storey_top"):
		LapSpy_room_faces.lap("room_faces:190")
		return Grid.SIZE * 0.5
	LapSpy_room_faces.lap("room_faces:191")
	var spans: Array = baked["stretches"]
	LapSpy_room_faces.lap("room_faces:192")
	return float(spans[0]["face"])

static func retaining_finish(baked: Dictionary, finishes: Dictionary, lower: String, higher: String) -> String:
	LapSpy_room_faces.lap("room_faces:195")
	if finishes.has(lower):
		LapSpy_room_faces.lap("room_faces:196")
		return retaining_lining(baked, finishes[lower])
	LapSpy_room_faces.lap("room_faces:197")
	return "stone" if finishes.has(higher) and full_wall(baked, false) else ""

static func wall_face(arrays: Array, normal: Vector3, rise: float, face: float) -> Array:
	LapSpy_room_faces.lap("room_faces:200")
	var copy := arrays.duplicate()
	LapSpy_room_faces.lap("room_faces:201")
	var vertices: PackedVector3Array = (copy[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	LapSpy_room_faces.lap("room_faces:202")
	var normals: PackedVector3Array = (copy[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	LapSpy_room_faces.lap("room_faces:203")
	var toward := -normal if rise > 0.0 else normal
	LapSpy_room_faces.lap("room_faces:204")
	var tangent := Vector3(-toward.z, 0.0, toward.x)
	LapSpy_room_faces.lap("room_faces:205")
	var reach := Grid.SIZE * 0.5 - face
	LapSpy_room_faces.lap("room_faces:206")
	var crest: Dictionary[float, Vector3] = {}
	LapSpy_room_faces.lap("room_faces:207")
	for i: int in vertices.size():
		LapSpy_room_faces.lap("room_faces:208")
		var vertex := vertices[i]
		LapSpy_room_faces.lap("room_faces:209")
		var at := vertex + normal * (Grid.SIZE * 0.5 - normal.dot(vertex))
		LapSpy_room_faces.lap("room_faces:210")
		var along := tangent.dot(at)
		LapSpy_room_faces.lap("room_faces:211")
		if not crest.has(along) or at.y > crest[along].y:
			LapSpy_room_faces.lap("room_faces:212")
			crest[along] = at
		LapSpy_room_faces.lap("room_faces:213")
		vertices[i] = at + toward * reach
		LapSpy_room_faces.lap("room_faces:214")
		normals[i] = toward
	LapSpy_room_faces.lap("room_faces:215")
	if reach > 0.0 and copy[Mesh.ARRAY_INDEX] is PackedInt32Array:
		LapSpy_room_faces.lap("room_faces:216")
		var indices := (copy[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
		LapSpy_room_faces.lap("room_faces:217")
		var keys := crest.keys()
		LapSpy_room_faces.lap("room_faces:218")
		keys.sort()
		LapSpy_room_faces.lap("room_faces:219")
		for i: int in range(1, keys.size()):
			LapSpy_room_faces.lap("room_faces:220")
			var a := crest[keys[i - 1]]
			LapSpy_room_faces.lap("room_faces:221")
			var b := crest[keys[i]]
			LapSpy_room_faces.lap("room_faces:222")
			var start := vertices.size()
			LapSpy_room_faces.lap("room_faces:223")
			for point: Vector3 in [a, b, b + toward * reach, a + toward * reach]:
				LapSpy_room_faces.lap("room_faces:224")
				vertices.append(point)
				LapSpy_room_faces.lap("room_faces:225")
				normals.append(Vector3.UP)
			LapSpy_room_faces.lap("room_faces:226")
			indices.append_array(PackedInt32Array([start, start + 2, start + 1, start, start + 3, start + 2]))
		LapSpy_room_faces.lap("room_faces:227")
		copy[Mesh.ARRAY_INDEX] = indices
	LapSpy_room_faces.lap("room_faces:228")
	copy[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_room_faces.lap("room_faces:229")
	copy[Mesh.ARRAY_NORMAL] = normals
	LapSpy_room_faces.lap("room_faces:230")
	return copy

static func attach(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, rows: FaceRows) -> void:
	LapSpy_room_faces.lap("room_faces:233")
	if rows.nothing:
		LapSpy_room_faces.lap("room_faces:234")
		return
	LapSpy_room_faces.lap("room_faces:235")
	var holder: Node3D = FaceHolder.new() if rows.cliff else Node3D.new()
	LapSpy_room_faces.lap("room_faces:236")
	holder.name = "FaceLip" if rows.lip else "Face"
	LapSpy_room_faces.lap("room_faces:237")
	for meta: StringName in rows.metas:
		LapSpy_room_faces.lap("room_faces:238")
		holder.set_meta(meta, rows.metas[meta])
	LapSpy_room_faces.lap("room_faces:239")
	if rows.cliff:
		LapSpy_room_faces.lap("room_faces:240")
		(holder as FaceHolder).hips = rows.hips
	LapSpy_room_faces.lap("room_faces:241")
	RoomGroundFrame.ground_side(view, surface, side).add_child(holder)
	LapSpy_room_faces.lap("room_faces:242")
	if rows.drawn():
		LapSpy_room_faces.lap("room_faces:243")
		var lining := retaining_material(view, side, rows)
		LapSpy_room_faces.lap("room_faces:244")
		var ground: Material = StreetDressing.side_ground(view, side) if lining == null and not rows.crest.is_empty() else null
		LapSpy_room_faces.lap("room_faces:245")
		var arrays := rows.arrays if ground != null or rows.crest.is_empty() else joined(rows.arrays, rows.crest)
		LapSpy_room_faces.lap("room_faces:246")
		if lining != null:
			LapSpy_room_faces.lap("room_faces:247")
			var face := retaining_line(RoomBuild.side(view, side), StreetDressing.fenced(view.catalogue_of(), view.id, side))
			LapSpy_room_faces.lap("room_faces:248")
			arrays = wall_face(arrays, view.normals[side], float(rows.metas[&"face_rise"]), face)
		LapSpy_room_faces.lap("room_faces:249")
		holder.add_child(face_piece(arrays, lining if lining != null else view.face_material(rows.leaves, rows.toned)))
		LapSpy_room_faces.lap("room_faces:250")
		if ground != null:
			LapSpy_room_faces.lap("room_faces:251")
			var crest := face_piece(rows.crest, ground)
			LapSpy_room_faces.lap("room_faces:252")
			crest.name = "Crest"
			LapSpy_room_faces.lap("room_faces:253")
			holder.add_child(crest)
	LapSpy_room_faces.lap("room_faces:254")
	if not rows.rocks.is_empty():
		LapSpy_room_faces.lap("room_faces:255")
		build_face_rocks(view, holder, side, plane, rows.rocks[0], rows.rocks[1], rows.rocks[2], rows.key, rows.rocks[3])

static func joined(arrays: Array, more: Array) -> Array:
	LapSpy_room_faces.lap("room_faces:258")
	var copy := arrays.duplicate()
	LapSpy_room_faces.lap("room_faces:259")
	var vertices: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	LapSpy_room_faces.lap("room_faces:260")
	var normals: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	LapSpy_room_faces.lap("room_faces:261")
	var colours: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	LapSpy_room_faces.lap("room_faces:262")
	vertices.append_array(more[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	LapSpy_room_faces.lap("room_faces:263")
	normals.append_array(more[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	LapSpy_room_faces.lap("room_faces:264")
	colours.append_array(more[Mesh.ARRAY_COLOR] as PackedColorArray)
	LapSpy_room_faces.lap("room_faces:265")
	copy[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_room_faces.lap("room_faces:266")
	copy[Mesh.ARRAY_NORMAL] = normals
	LapSpy_room_faces.lap("room_faces:267")
	copy[Mesh.ARRAY_COLOR] = colours
	LapSpy_room_faces.lap("room_faces:268")
	return copy

static func face_piece(arrays: Array, material: Material) -> MeshInstance3D:
	LapSpy_room_faces.lap("room_faces:271")
	var node := MeshInstance3D.new()
	LapSpy_room_faces.lap("room_faces:272")
	node.name = "Rock"
	LapSpy_room_faces.lap("room_faces:273")
	SightLand.mark(node)
	LapSpy_room_faces.lap("room_faces:274")
	var mesh := ArrayMesh.new()
	LapSpy_room_faces.lap("room_faces:275")
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_room_faces.lap("room_faces:276")
	node.mesh = mesh
	LapSpy_room_faces.lap("room_faces:277")
	DrawReach.none(node)
	LapSpy_room_faces.lap("room_faces:278")
	node.material_override = material
	LapSpy_room_faces.lap("room_faces:279")
	return node

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_faces.lap("room_faces:282")
	var normal: Vector3 = FaceInput.NORMALS[0]
	LapSpy_room_faces.lap("room_faces:283")
	var rise: float = RoomCliffs.CLIFF_LOOK_LEAST * 0.5
	LapSpy_room_faces.lap("room_faces:284")
	var shell: ShaderMaterial = RockMass.shell_rock(Color.WHITE, [])
	LapSpy_room_faces.lap("room_faces:285")
	var linings: Array[Material] = [HouseScans.material_for("stone", "", Palette.HOUSE_WALL), StreetDressing.edge_material("earth", true)]
	LapSpy_room_faces.lap("room_faces:286")
	var drawn: Array[Dictionary] = []
	LapSpy_room_faces.lap("room_faces:287")
	for rocky: bool in [false, true]:
		LapSpy_room_faces.lap("room_faces:288")
		var rows: FaceRows = face_rows(FaceInput.new(), 0, normal * Grid.SIZE * 0.5, {"rise": rise, "rocky": rocky})
		LapSpy_room_faces.lap("room_faces:289")
		if not rows.drawn():
			LapSpy_room_faces.lap("room_faces:290")
			continue
		LapSpy_room_faces.lap("room_faces:291")
		drawn.append({"piece": face_piece(rows.arrays, shell), "bare": true})
		LapSpy_room_faces.lap("room_faces:292")
		for worn: Material in [StreetDressing.edge_material("cobbles", false), RoomAttach.ground_material(null, {})]:
			LapSpy_room_faces.lap("room_faces:293")
			drawn.append({"piece": face_piece(rows.arrays, worn), "bare": true})
		LapSpy_room_faces.lap("room_faces:294")
		for lining: Material in linings:
			LapSpy_room_faces.lap("room_faces:295")
			drawn.append({"piece": face_piece(wall_face(rows.arrays, normal, rise, Grid.SIZE * 0.5), lining), "bare": true})
	LapSpy_room_faces.lap("room_faces:296")
	return drawn

static func face_rows(input: FaceInput, side: int, plane: Vector3, step: Dictionary) -> FaceRows:
	LapSpy_room_faces.lap("room_faces:299")
	var none := FaceRows.new()
	LapSpy_room_faces.lap("room_faces:300")
	if bool(step.get("aloft", false)):
		LapSpy_room_faces.lap("room_faces:301")
		return none
	LapSpy_room_faces.lap("room_faces:302")
	var rise: float = float(step.get("ground", step["rise"]))
	LapSpy_room_faces.lap("room_faces:303")
	if bool(step.get("lip", false)) and not face_lip_likely(input, side, plane, step):
		LapSpy_room_faces.lap("room_faces:304")
		return none
	LapSpy_room_faces.lap("room_faces:305")
	var grounds: Array = face_grounds(input, side, plane, step, rise)
	LapSpy_room_faces.lap("room_faces:306")
	if grounds.is_empty() or (bool(step.get("lip", false)) and absf(face_gap(step, rise, grounds)) < float(step.get("least", RoomCliffs.LIP_LEAST))):
		LapSpy_room_faces.lap("room_faces:307")
		return none
	LapSpy_room_faces.lap("room_faces:308")
	var owns: PackedFloat32Array = grounds[0]
	LapSpy_room_faces.lap("room_faces:309")
	var theirses: PackedFloat32Array = grounds[1]
	LapSpy_room_faces.lap("room_faces:310")
	var points: PackedVector3Array = grounds[2]
	LapSpy_room_faces.lap("room_faces:311")
	var breaks: PackedInt32Array = grounds[5]
	LapSpy_room_faces.lap("room_faces:312")
	var looked: bool = not face_look(step, face_gap(step, rise, grounds)).is_empty()
	LapSpy_room_faces.lap("room_faces:313")
	if looked or bool(grounds[4]):
		LapSpy_room_faces.lap("room_faces:314")
		var cliff: FaceRows = RoomCliffs.cliff_rows(input, side, plane, step, rise, grounds)
		LapSpy_room_faces.lap("room_faces:315")
		cliff.looked = looked
		LapSpy_room_faces.lap("room_faces:316")
		return cliff
	LapSpy_room_faces.lap("room_faces:317")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:318")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:319")
	var run: float = tangent.x + tangent.z
	LapSpy_room_faces.lap("room_faces:320")
	var toward: Vector3 = normal if rise < 0.0 else -normal
	LapSpy_room_faces.lap("room_faces:321")
	var key: String = input.edge_key(side)
	LapSpy_room_faces.lap("room_faces:322")
	var columns: Array[Array] = []
	LapSpy_room_faces.lap("room_faces:323")
	var climbed: bool = bool(step.get("ledge", false))
	LapSpy_room_faces.lap("room_faces:324")
	var ledge: bool = climbed or (bool(step.get("rocky", false)) and str(step.get("kind", "")) != "tree")
	LapSpy_room_faces.lap("room_faces:325")
	var rows: int = RoomCliffs.LEDGE_FACE_ROWS if ledge else 4
	LapSpy_room_faces.lap("room_faces:326")
	var waves := RandomNumberGenerator.new()
	LapSpy_room_faces.lap("room_faces:327")
	waves.seed = (key + ":buttress").hash()
	LapSpy_room_faces.lap("room_faces:328")
	var phases := Vector2(waves.randf_range(0.0, TAU), waves.randf_range(0.0, TAU))
	LapSpy_room_faces.lap("room_faces:329")
	var lows: Array[float] = []
	LapSpy_room_faces.lap("room_faces:330")
	var highs: Array[float] = []
	LapSpy_room_faces.lap("room_faces:331")
	var opened: Array[Vector3] = face_openings(step, plane, tangent)
	LapSpy_room_faces.lap("room_faces:332")
	var stairs: Array[Vector3] = face_openings(step, plane, tangent, "stairs")
	LapSpy_room_faces.lap("room_faces:333")
	for step_along: int in range(17):
		LapSpy_room_faces.lap("room_faces:334")
		var at: Vector3 = points[step_along]
		LapSpy_room_faces.lap("room_faces:335")
		var jamb: float = face_jamb(opened, (at - plane).dot(tangent))
		LapSpy_room_faces.lap("room_faces:336")
		var along: float = -8.0 + step_along if is_nan(jamb) else jamb
		LapSpy_room_faces.lap("room_faces:337")
		var own: float = owns[step_along]
		LapSpy_room_faces.lap("room_faces:338")
		var theirs: float = theirses[step_along]
		LapSpy_room_faces.lap("room_faces:339")
		var low: float = minf(own, theirs) - 0.25
		LapSpy_room_faces.lap("room_faces:340")
		var high: float = maxf(own, theirs)
		LapSpy_room_faces.lap("room_faces:341")
		lows.append(low + 0.25)
		LapSpy_room_faces.lap("room_faces:342")
		highs.append(high)
		LapSpy_room_faces.lap("room_faces:343")
		var map_along: float = along * run
		LapSpy_room_faces.lap("room_faces:344")
		var buttress: float = RoomCliffs.FACE_BUTTRESS * (0.5 + 0.3 * sin(map_along * 0.55 + phases.x) + 0.2 * sin(map_along * 1.3 + phases.y)) if ledge else 0.0
		LapSpy_room_faces.lap("room_faces:345")
		var plain: float = 1.0
		LapSpy_room_faces.lap("room_faces:346")
		var column: Array[Vector3] = []
		LapSpy_room_faces.lap("room_faces:347")
		for row: int in range(rows + 1):
			LapSpy_room_faces.lap("room_faces:348")
			var t: float = float(row) / rows
			LapSpy_room_faces.lap("room_faces:349")
			var rng := RandomNumberGenerator.new()
			LapSpy_room_faces.lap("room_faces:350")
			rng.seed = ("%s:face:%d:%d" % [key, roundi(along * run), row]).hash()
			LapSpy_room_faces.lap("room_faces:351")
			var out: float = rng.randf_range(-1.0, 1.0) * RoomCliffs.FACE_BREAK * (1.0 - t)
			LapSpy_room_faces.lap("room_faces:352")
			if ledge:
				LapSpy_room_faces.lap("room_faces:353")
				out = (rng.randf_range(-1.0, 1.0) * RoomCliffs.LEDGE_FACE_BREAK * lerpf(0.35, 1.0, plain) * (1.0 - t) - buttress * pow(1.0 - t, 1.5)) \
					* clampf(minf(step_along, 16 - step_along) / 2.0, 0.0, 1.0)
				LapSpy_room_faces.lap("room_faces:355")
				var point := Vector3(at.x, lerpf(low, high, clampf(t + (rng.randf_range(-0.35, 0.35) / rows if row > 0 and row < rows else 0.0), 0.0, 1.0)), at.z)
				LapSpy_room_faces.lap("room_faces:356")
				if row > 0 and row < rows and step_along > 0 and step_along < 16 and is_nan(jamb):
					LapSpy_room_faces.lap("room_faces:357")
					point += tangent * rng.randf_range(-RoomCliffs.FACE_SLIDE, RoomCliffs.FACE_SLIDE)
				LapSpy_room_faces.lap("room_faces:358")
				column.append(point - toward * out)
				LapSpy_room_faces.lap("room_faces:359")
				continue
			LapSpy_room_faces.lap("room_faces:360")
			column.append(Vector3(at.x, lerpf(low, high, t), at.z) + toward * out)
		LapSpy_room_faces.lap("room_faces:361")
		if ledge:
			LapSpy_room_faces.lap("room_faces:362")
			var crest_rng := RandomNumberGenerator.new()
			LapSpy_room_faces.lap("room_faces:363")
			crest_rng.seed = ("%s:crest:%d" % [key, roundi(map_along)]).hash()
			LapSpy_room_faces.lap("room_faces:364")
			var horn: float = 0.0
			LapSpy_room_faces.lap("room_faces:365")
			var crest: float = crest_rng.randf_range(0.1, RoomCliffs.FACE_CREST) if not face_in_opening(stairs, along) else 0.0
			LapSpy_room_faces.lap("room_faces:366")
			var ended: float = clampf(minf(step_along, 16 - step_along) / 1.0, 0.0, 1.0)
			LapSpy_room_faces.lap("room_faces:367")
			column.append(Vector3(at.x, high + (crest if ended > 0.0 else 0.0), at.z) - toward * (RoomCliffs.FACE_CREST_BACK.x + crest_rng.randf_range(-0.12, 0.12) + 0.2 * horn) * ended)
			LapSpy_room_faces.lap("room_faces:368")
			column.append(Vector3(at.x, high - 0.05 * ended, at.z) - toward * RoomCliffs.FACE_CREST_BACK.y * ended)
		LapSpy_room_faces.lap("room_faces:369")
		columns.append(FaceDressing.held_back(column, plane, toward, side, step["gate_hold"]) if step.has("gate_hold") else column)
	LapSpy_room_faces.lap("room_faces:370")
	var tool := SurfaceTool.new()
	LapSpy_room_faces.lap("room_faces:371")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_faces.lap("room_faces:372")
	var facets := RandomNumberGenerator.new()
	LapSpy_room_faces.lap("room_faces:373")
	facets.seed = (key + ":facets").hash()
	LapSpy_room_faces.lap("room_faces:374")
	var laid: int = 0
	LapSpy_room_faces.lap("room_faces:375")
	for c: int in range(columns.size() - 1):
		LapSpy_room_faces.lap("room_faces:376")
		if (highs[c] - lows[c] < RoomCliffs.FACE_LEAST and highs[c + 1] - lows[c + 1] < RoomCliffs.FACE_LEAST) or c in breaks:
			LapSpy_room_faces.lap("room_faces:377")
			continue
		LapSpy_room_faces.lap("room_faces:378")
		if not ledge:
			LapSpy_room_faces.lap("room_faces:379")
			var higher: float = (theirses[c] - owns[c]) + (theirses[c + 1] - owns[c + 1])
			LapSpy_room_faces.lap("room_faces:380")
			toward = normal if higher < 0.0 else -normal
		LapSpy_room_faces.lap("room_faces:381")
		for row: int in range(columns[c].size() - 1):
			LapSpy_room_faces.lap("room_faces:382")
			var a: Vector3 = columns[c][row]
			LapSpy_room_faces.lap("room_faces:383")
			var b: Vector3 = columns[c + 1][row]
			LapSpy_room_faces.lap("room_faces:384")
			var d: Vector3 = columns[c][row + 1]
			LapSpy_room_faces.lap("room_faces:385")
			var e: Vector3 = columns[c + 1][row + 1]
			LapSpy_room_faces.lap("room_faces:386")
			var cuts: Array[Array] = [[a, b, e], [a, e, d]]
			LapSpy_room_faces.lap("room_faces:387")
			if ledge and facets.randi() % 2 == 0:
				LapSpy_room_faces.lap("room_faces:388")
				cuts = [[a, b, d], [b, e, d]]
			LapSpy_room_faces.lap("room_faces:389")
			for triangle: Array in cuts:
				LapSpy_room_faces.lap("room_faces:390")
				var p0: Vector3 = triangle[0]
				LapSpy_room_faces.lap("room_faces:391")
				var p1: Vector3 = triangle[1]
				LapSpy_room_faces.lap("room_faces:392")
				var p2: Vector3 = triangle[2]
				LapSpy_room_faces.lap("room_faces:393")
				var seen_from: Vector3 = toward if row < rows else Vector3.UP + (toward if row == rows else -toward)
				LapSpy_room_faces.lap("room_faces:394")
				if (p1 - p0).cross(p2 - p0).dot(seen_from) > 0.0:
					LapSpy_room_faces.lap("room_faces:395")
					var swap: Vector3 = p1
					LapSpy_room_faces.lap("room_faces:396")
					p1 = p2
					LapSpy_room_faces.lap("room_faces:397")
					p2 = swap
				LapSpy_room_faces.lap("room_faces:398")
				if ledge:
					LapSpy_room_faces.lap("room_faces:399")
					tool.set_normal(RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized()))
					LapSpy_room_faces.lap("room_faces:400")
					var shade: float = facets.randf_range(0.8, 1.0)
					LapSpy_room_faces.lap("room_faces:401")
					tool.set_color(Color(shade, shade, shade))
				LapSpy_room_faces.lap("room_faces:402")
				for point: Vector3 in [p0, p1, p2]:
					LapSpy_room_faces.lap("room_faces:403")
					tool.add_vertex(point)
				LapSpy_room_faces.lap("room_faces:404")
				laid += 1
	LapSpy_room_faces.lap("room_faces:405")
	if laid > 0 and not ledge:
		LapSpy_room_faces.lap("room_faces:406")
		tool.index()
		LapSpy_room_faces.lap("room_faces:407")
		tool.generate_normals()
	LapSpy_room_faces.lap("room_faces:408")
	var made := FaceRows.new()
	LapSpy_room_faces.lap("room_faces:409")
	made.nothing = false
	LapSpy_room_faces.lap("room_faces:410")
	made.lip = bool(step.get("lip", false))
	LapSpy_room_faces.lap("room_faces:411")
	made.leaves = str(step.get("kind", "")) == "tree"
	LapSpy_room_faces.lap("room_faces:412")
	made.key = key
	LapSpy_room_faces.lap("room_faces:413")
	if laid > 0:
		LapSpy_room_faces.lap("room_faces:414")
		made.arrays = tool.commit_to_arrays()
	LapSpy_room_faces.lap("room_faces:415")
	made.metas = {&"face_rise": face_gap(step, rise, grounds), &"face_line": points}
	LapSpy_room_faces.lap("room_faces:416")
	if climbed:
		LapSpy_room_faces.lap("room_faces:417")
		made.rocks = [lows, highs, normal if rise < 0.0 else -normal, stairs]
	LapSpy_room_faces.lap("room_faces:418")
	return made

static func face_facts(catalogue: MapCatalogue, overlay: MapOverlay, id: String, result: Array[Dictionary], open: bool) -> Array:
	LapSpy_room_faces.lap("room_faces:421")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_faces.lap("room_faces:422")
	var readable: bool = layout.frame_of(id) == MapLayout.WORLD and layout.has_land() and not open and layout.ground.land_cell(id)
	LapSpy_room_faces.lap("room_faces:423")
	var own_spans: Array = []
	LapSpy_room_faces.lap("room_faces:424")
	if readable:
		LapSpy_room_faces.lap("room_faces:425")
		own_spans = catalogue.layout.ground.land_spans(id).duplicate()
		LapSpy_room_faces.lap("room_faces:426")
		for _side: int in range(4):
			LapSpy_room_faces.lap("room_faces:427")
			own_spans.append([])
	LapSpy_room_faces.lap("room_faces:428")
	var watery: bool = ElevationRead.water_level(layout, id)
	LapSpy_room_faces.lap("room_faces:429")
	for side: int in range(mini(4, result.size())):
		LapSpy_room_faces.lap("room_faces:430")
		var step: Dictionary = result[side]
		LapSpy_room_faces.lap("room_faces:431")
		var other: String = str(step.get("room", ""))
		LapSpy_room_faces.lap("room_faces:432")
		if other.is_empty():
			LapSpy_room_faces.lap("room_faces:433")
			var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
			LapSpy_room_faces.lap("room_faces:434")
			var land_there: bool = readable and catalogue.layout.ground.across(id, side).is_empty() and is_nan(layout.footprint_level(beside))
			LapSpy_room_faces.lap("room_faces:435")
			if step.is_empty():
				LapSpy_room_faces.lap("room_faces:436")
				if land_there and face_side_cut(own_spans, side) and catalogue.layout.ground.land_side(id, side) != ReliefMaths.FACED:
					LapSpy_room_faces.lap("room_faces:437")
					result[side] = {"room": "", "rise": 0.0, "ground": 0.0, "joined": false, "face": false, "climb": false, "kind": "",
						"relief": PackedFloat32Array(), "lip": true, "least": RoomCliffs.CLIFF_LOOK_LEAST if watery else RoomCliffs.LIP_LEAST,
						"sampled": true, "spans_own": own_spans, "runs_on": face_runs_on(catalogue, id, side, "", 0.0)}
			elif bool(step.get("face", false)):
				LapSpy_room_faces.lap("room_faces:441")
				step["sampled"] = land_there
				LapSpy_room_faces.lap("room_faces:442")
				step["spans_own"] = own_spans
				LapSpy_room_faces.lap("room_faces:443")
				step["runs_on"] = face_runs_on(catalogue, id, side, "", float(step.get("ground", 0.0)))
			LapSpy_room_faces.lap("room_faces:444")
			if land_there and readable and not result[side].is_empty():
				LapSpy_room_faces.lap("room_faces:445")
				result[side]["meets"] = face_meets(catalogue, overlay, side, float(result[side].get("ground", 0.0)), bool(result[side].get("lip", false)))
			LapSpy_room_faces.lap("room_faces:446")
			continue
		LapSpy_room_faces.lap("room_faces:447")
		if not (bool(step.get("face", false)) or bool(step.get("plinth", false))):
			LapSpy_room_faces.lap("room_faces:448")
			continue
		LapSpy_room_faces.lap("room_faces:449")
		step["edge"] = PackedFloat32Array() if open or (layout.realised(other) and not layout.ground.on_slope(other)) or BakedRooms.indoor(catalogue, other) \
			else catalogue.layout.ground.edge(other)
		LapSpy_room_faces.lap("room_faces:451")
		step["runs_on"] = face_runs_on(catalogue, id, side, other, float(step.get("ground", step["rise"])))
		LapSpy_room_faces.lap("room_faces:452")
		step["spans_own"] = own_spans
		LapSpy_room_faces.lap("room_faces:453")
		if readable and layout.ground.land_cell(other) and layout.frame_of(other) == MapLayout.WORLD:
			LapSpy_room_faces.lap("room_faces:454")
			step["spans"] = catalogue.layout.ground.floor_spans(other)
	LapSpy_room_faces.lap("room_faces:455")
	return own_spans

static func cliff_facts(_view: MapRoomView, _catalogue: MapCatalogue) -> Array:
	LapSpy_room_faces.lap("room_faces:458")
	return [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]

static func face_meets(_catalogue: MapCatalogue, _overlay: MapOverlay, _side: int, _ground: float, _lip: bool) -> Vector2:
	LapSpy_room_faces.lap("room_faces:461")
	return Vector2.ZERO

static func face_runs_on(catalogue: MapCatalogue, id: String, side: int, other: String, ground: float) -> Vector2:
	LapSpy_room_faces.lap("room_faces:464")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_faces.lap("room_faces:465")
	var found := Vector2.ZERO
	LapSpy_room_faces.lap("room_faces:466")
	if layout.frame_of(id) != MapLayout.WORLD or not layout.ground.land_cell(id):
		LapSpy_room_faces.lap("room_faces:467")
		return found
	LapSpy_room_faces.lap("room_faces:468")
	var ends := Vector2i(1, 3) if side % 2 == 0 else Vector2i(0, 2)
	LapSpy_room_faces.lap("room_faces:469")
	for end: int in range(2):
		LapSpy_room_faces.lap("room_faces:470")
		var beside: Array = layout.beside(id, ends[end])
		LapSpy_room_faces.lap("room_faces:471")
		if beside.size() != 1 or not layout.ground.land_cell(str(beside[0])):
			LapSpy_room_faces.lap("room_faces:472")
			continue
		LapSpy_room_faces.lap("room_faces:473")
		var next: Dictionary = catalogue.layout.ground.across(str(beside[0]), side)
		LapSpy_room_faces.lap("room_faces:474")
		var runs: bool = false
		LapSpy_room_faces.lap("room_faces:475")
		if other.is_empty():
			LapSpy_room_faces.lap("room_faces:476")
			runs = next.is_empty() and layout.rooms_at(MapLayout.WORLD, layout.cell_of(str(beside[0])) + Grid.OFFSETS[side]).is_empty()
		elif not next.is_empty():
			LapSpy_room_faces.lap("room_faces:478")
			var beyond: float = float(next.get("ground", next["rise"]))
			LapSpy_room_faces.lap("room_faces:479")
			runs = bool(next["face"]) and not bool(next["ledge"]) and not bool(next["climb"]) and not bool(next["plinth"]) \
				and signf(beyond) == signf(ground) and absf(beyond) > RoomCliffs.CLIFF_LOOK_LEAST
		LapSpy_room_faces.lap("room_faces:481")
		if runs:
			LapSpy_room_faces.lap("room_faces:482")
			found[end] = 1.0
	LapSpy_room_faces.lap("room_faces:483")
	return found

static func face_grounds(input: FaceInput, side: int, plane: Vector3, step: Dictionary, rise: float) -> Array:
	LapSpy_room_faces.lap("room_faces:486")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:487")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:488")
	var own := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:489")
	var theirs := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:490")
	var points := PackedVector3Array()
	LapSpy_room_faces.lap("room_faces:491")
	var spreads := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:492")
	var breaks := PackedInt32Array()
	LapSpy_room_faces.lap("room_faces:493")
	var spans: Array = step.get("spans_own", [])
	LapSpy_room_faces.lap("room_faces:494")
	var seam: bool = bool(step.get("sampled", false)) and input.catalogue != null and face_side_cut(spans, side)
	LapSpy_room_faces.lap("room_faces:495")
	if bool(step.get("lip", false)) and not seam:
		LapSpy_room_faces.lap("room_faces:496")
		return []
	LapSpy_room_faces.lap("room_faces:497")
	if seam:
		LapSpy_room_faces.lap("room_faces:498")
		var ends: Array = [face_seam_end(input, side, -1.0, spans), face_seam_end(input, side, 1.0, spans)]
		LapSpy_room_faces.lap("room_faces:499")
		var depths := PackedFloat32Array()
		LapSpy_room_faces.lap("room_faces:500")
		var bounds := PackedFloat32Array()
		LapSpy_room_faces.lap("room_faces:501")
		var alongs := PackedFloat32Array()
		LapSpy_room_faces.lap("room_faces:502")
		var loose: Array[bool] = []
		LapSpy_room_faces.lap("room_faces:503")
		var land_over: Array[bool] = []
		LapSpy_room_faces.lap("room_faces:504")
		var marches: Dictionary = {}
		LapSpy_room_faces.lap("room_faces:505")
		for step_along: int in range(17):
			LapSpy_room_faces.lap("room_faces:506")
			var found: Array = face_seam(input, side, -8.0 + step_along, spans, ends, false, marches)
			LapSpy_room_faces.lap("room_faces:507")
			var at: Vector3 = found[0]
			LapSpy_room_faces.lap("room_faces:508")
			var depth: float = Grid.SIZE / 2.0 - at.dot(normal)
			LapSpy_room_faces.lap("room_faces:509")
			var bound: float = depth + float(found[1])
			LapSpy_room_faces.lap("room_faces:510")
			var over: bool = face_land(input, at) > input.floor_at(at) + RoomCliffs.FACE_LEAST
			LapSpy_room_faces.lap("room_faces:511")
			if over:
				LapSpy_room_faces.lap("room_faces:512")
				bound = depth
				LapSpy_room_faces.lap("room_faces:513")
				depth += float(found[1])
			LapSpy_room_faces.lap("room_faces:514")
			depths.append(depth)
			LapSpy_room_faces.lap("room_faces:515")
			bounds.append(bound)
			LapSpy_room_faces.lap("room_faces:516")
			alongs.append(at.dot(tangent))
			LapSpy_room_faces.lap("room_faces:517")
			loose.append(not bool(found[2]))
			LapSpy_room_faces.lap("room_faces:518")
			land_over.append(over)
		LapSpy_room_faces.lap("room_faces:519")
		for pass_index: int in range(2):
			LapSpy_room_faces.lap("room_faces:520")
			var before: PackedFloat32Array = depths.duplicate()
			LapSpy_room_faces.lap("room_faces:521")
			for i: int in range(1, 16):
				LapSpy_room_faces.lap("room_faces:522")
				if not loose[i]:
					LapSpy_room_faces.lap("room_faces:523")
					continue
				LapSpy_room_faces.lap("room_faces:524")
				var mean: float = (before[i - 1] + 2.0 * before[i] + before[i + 1]) * 0.25
				LapSpy_room_faces.lap("room_faces:525")
				depths[i] = maxf(before[i], mean) if land_over[i] else clampf(mean, before[i] - 1.5, before[i] + 0.3)
		LapSpy_room_faces.lap("room_faces:526")
		for i: int in range(17):
			LapSpy_room_faces.lap("room_faces:527")
			var at: Vector3 = tangent * alongs[i] + normal * (Grid.SIZE / 2.0 - depths[i])
			LapSpy_room_faces.lap("room_faces:528")
			points.append(at)
			LapSpy_room_faces.lap("room_faces:529")
			spreads.append(absf(bounds[i] - depths[i]))
			LapSpy_room_faces.lap("room_faces:530")
			own.append(input.floor_at(at))
			LapSpy_room_faces.lap("room_faces:531")
			theirs.append(face_land(input, at))
		LapSpy_room_faces.lap("room_faces:532")
		return [own, theirs, points, spreads, true, breaks, Vector4.ZERO]
	LapSpy_room_faces.lap("room_faces:533")
	var gone := Vector4.ZERO
	LapSpy_room_faces.lap("room_faces:534")
	var other: String = str(step.get("room", ""))
	LapSpy_room_faces.lap("room_faces:535")
	var places: Array[float] = []
	LapSpy_room_faces.lap("room_faces:536")
	for i: int in range(17):
		LapSpy_room_faces.lap("room_faces:537")
		places.append(-8.0 + i)
	LapSpy_room_faces.lap("room_faces:538")
	var cuts: Array[float] = []
	LapSpy_room_faces.lap("room_faces:539")
	if input.catalogue != null:
		LapSpy_room_faces.lap("room_faces:540")
		for end: int in range(2):
			LapSpy_room_faces.lap("room_faces:541")
			var corner: Vector3 = plane + tangent * (-8.0 if end == 0 else 8.0)
			LapSpy_room_faces.lap("room_faces:542")
			var way: Vector3 = tangent * (1.0 if end == 0 else -1.0)
			LapSpy_room_faces.lap("room_faces:543")
			gone[end] = face_break(input, spans, Vector2(corner.x, corner.z), corner, way, -normal)
			LapSpy_room_faces.lap("room_faces:544")
			if not other.is_empty():
				LapSpy_room_faces.lap("room_faces:545")
				var there: Vector3 = corner - normal * Grid.SIZE
				LapSpy_room_faces.lap("room_faces:546")
				gone[2 + end] = face_break(input, step.get("spans", []), Vector2(there.x, there.z), corner, way, normal)
			LapSpy_room_faces.lap("room_faces:547")
			var found: Array[float] = []
			LapSpy_room_faces.lap("room_faces:548")
			if absf(gone[end] - gone[2 + end]) <= 0.3 and gone[end] > 0.0 and gone[2 + end] > 0.0:
				LapSpy_room_faces.lap("room_faces:549")
				gone[2 + end] = gone[end]
			LapSpy_room_faces.lap("room_faces:550")
			for which: int in [end, 2 + end]:
				LapSpy_room_faces.lap("room_faces:551")
				if gone[which] < 0.05:
					LapSpy_room_faces.lap("room_faces:552")
					gone[which] = 0.0
			LapSpy_room_faces.lap("room_faces:553")
			for distance: float in [gone[end], gone[2 + end]]:
				LapSpy_room_faces.lap("room_faces:554")
				if distance > 0.0 and distance < 15.5 and (found.is_empty() or absf(found[0] - distance) > 0.3):
					LapSpy_room_faces.lap("room_faces:555")
					found.append(distance)
			LapSpy_room_faces.lap("room_faces:556")
			for distance: float in found:
				LapSpy_room_faces.lap("room_faces:557")
				cuts.append(-8.0 + distance if end == 0 else 8.0 - distance)
	LapSpy_room_faces.lap("room_faces:558")
	var opened: Array[Vector3] = face_openings(step, plane, tangent)
	LapSpy_room_faces.lap("room_faces:559")
	var footed: Array[Vector3] = face_openings(step, plane, tangent, "footing", 0.0)
	LapSpy_room_faces.lap("room_faces:560")
	for wall: Vector3 in footed:
		LapSpy_room_faces.lap("room_faces:561")
		for edge: float in [wall.x, wall.y]:
			LapSpy_room_faces.lap("room_faces:562")
			if absf(edge) < 7.9:
				LapSpy_room_faces.lap("room_faces:563")
				cuts.append(edge)
	LapSpy_room_faces.lap("room_faces:564")
	var jambs: Array[float] = []
	LapSpy_room_faces.lap("room_faces:565")
	for opening: Vector3 in opened:
		LapSpy_room_faces.lap("room_faces:566")
		for edge: float in [opening.x, opening.y]:
			LapSpy_room_faces.lap("room_faces:567")
			if absf(edge) < 7.9:
				LapSpy_room_faces.lap("room_faces:568")
				jambs.append(edge)
	LapSpy_room_faces.lap("room_faces:569")
	cuts.append_array(jambs)
	LapSpy_room_faces.lap("room_faces:570")
	for cut: float in cuts:
		LapSpy_room_faces.lap("room_faces:571")
		var half: float = JAMB_HAIR if jambs.has(cut) else 0.05
		LapSpy_room_faces.lap("room_faces:572")
		for twice: int in range(2):
			LapSpy_room_faces.lap("room_faces:573")
			var nearest: int = -1
			LapSpy_room_faces.lap("room_faces:574")
			for i: int in range(places.size()):
				LapSpy_room_faces.lap("room_faces:575")
				if is_equal_approx(places[i], roundf(places[i])) and absf(places[i]) < 7.5 \
						and (nearest < 0 or absf(places[i] - cut) < absf(places[nearest] - cut)):
					LapSpy_room_faces.lap("room_faces:577")
					nearest = i
			LapSpy_room_faces.lap("room_faces:578")
			if nearest >= 0:
				LapSpy_room_faces.lap("room_faces:579")
				places.remove_at(nearest)
		LapSpy_room_faces.lap("room_faces:580")
		places.append(clampf(cut - half, -7.95, 7.9))
		LapSpy_room_faces.lap("room_faces:581")
		places.append(clampf(cut + half, -7.9, 7.95))
	LapSpy_room_faces.lap("room_faces:582")
	places.sort()
	LapSpy_room_faces.lap("room_faces:583")
	var cliffed: int = int(step.get("cliffed", 0)) if input.catalogue != null else 0
	LapSpy_room_faces.lap("room_faces:584")
	if cliffed != 0:
		LapSpy_room_faces.lap("room_faces:585")
		return cliff_grounds(input, side, plane, step, rise, cliffed, places, gone)
	LapSpy_room_faces.lap("room_faces:586")
	for i: int in range(places.size()):
		LapSpy_room_faces.lap("room_faces:587")
		var along: float = places[i]
		LapSpy_room_faces.lap("room_faces:588")
		var at: Vector3 = plane + tangent * along
		LapSpy_room_faces.lap("room_faces:589")
		points.append(at)
		LapSpy_room_faces.lap("room_faces:590")
		var lower: float = face_ground_near(input, side, step, rise, at - normal * 0.001, gone)
		LapSpy_room_faces.lap("room_faces:591")
		var upper: float = face_ground_near(input, side, step, rise, at + normal * 0.001, gone)
		LapSpy_room_faces.lap("room_faces:592")
		var lifted: Vector2 = face_footed(footed, along, face_lifted(opened, along, lower, upper))
		LapSpy_room_faces.lap("room_faces:593")
		own.append(lifted.x)
		LapSpy_room_faces.lap("room_faces:594")
		theirs.append(lifted.y)
	LapSpy_room_faces.lap("room_faces:595")
	for i: int in range(places.size() - 1):
		LapSpy_room_faces.lap("room_faces:596")
		if places[i + 1] - places[i] > 0.2:
			LapSpy_room_faces.lap("room_faces:597")
			continue
		LapSpy_room_faces.lap("room_faces:598")
		if face_opening_edge(opened, places[i], places[i + 1]):
			LapSpy_room_faces.lap("room_faces:599")
			breaks.append(i)
			LapSpy_room_faces.lap("room_faces:600")
			continue
		LapSpy_room_faces.lap("room_faces:601")
		if face_opening_edge(footed, places[i], places[i + 1]):
			LapSpy_room_faces.lap("room_faces:602")
			continue
		LapSpy_room_faces.lap("room_faces:603")
		var low_here: float = minf(own[i], theirs[i])
		LapSpy_room_faces.lap("room_faces:604")
		var low_next: float = minf(own[i + 1], theirs[i + 1])
		LapSpy_room_faces.lap("room_faces:605")
		var high_here: float = maxf(own[i], theirs[i])
		LapSpy_room_faces.lap("room_faces:606")
		var high_next: float = maxf(own[i + 1], theirs[i + 1])
		LapSpy_room_faces.lap("room_faces:607")
		if absf(low_here - low_next) > RoomCliffs.FACE_BREAK_STEP or absf(high_here - high_next) > RoomCliffs.FACE_BREAK_STEP:
			LapSpy_room_faces.lap("room_faces:608")
			breaks.append(i)
	LapSpy_room_faces.lap("room_faces:609")
	return [own, theirs, points, spreads, false, breaks, gone]

static func cliff_grounds(input: FaceInput, side: int, plane: Vector3, step: Dictionary, rise: float, cliffed: int, places: Array[float], gone: Vector4) -> Array:
	LapSpy_room_faces.lap("room_faces:612")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:613")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:614")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_faces.lap("room_faces:615")
	var across: bool = cliffed < 0
	LapSpy_room_faces.lap("room_faces:616")
	var into: Vector3 = normal if across else -normal
	LapSpy_room_faces.lap("room_faces:617")
	var cut: Array = step.get("spans", []) if across else step.get("spans_own", [])
	LapSpy_room_faces.lap("room_faces:618")
	var gone_low: float = gone.z if across else gone.x
	LapSpy_room_faces.lap("room_faces:619")
	var gone_high: float = gone.w if across else gone.y
	LapSpy_room_faces.lap("room_faces:620")
	var ends: Array = [face_seam_end(input, side, -1.0, cut, across, true), face_seam_end(input, side, 1.0, cut, across, true)]
	LapSpy_room_faces.lap("room_faces:621")
	var depths := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:622")
	var bounds := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:623")
	var alongs := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:624")
	var loose: Array[bool] = []
	LapSpy_room_faces.lap("room_faces:625")
	var marches: Dictionary = {}
	LapSpy_room_faces.lap("room_faces:626")
	for along: float in places:
		LapSpy_room_faces.lap("room_faces:627")
		var found: Array = face_seam(input, side, along, cut, ends, across, marches, CLIFF_TOP_WINDOW)
		LapSpy_room_faces.lap("room_faces:628")
		var at: Vector3 = found[0]
		LapSpy_room_faces.lap("room_faces:629")
		var depth: float = float(found[3]) if found.size() > 3 else snappedf((at - plane).dot(into), 0.01)
		LapSpy_room_faces.lap("room_faces:630")
		depths.append(depth)
		LapSpy_room_faces.lap("room_faces:631")
		bounds.append(depth + float(found[1]))
		LapSpy_room_faces.lap("room_faces:632")
		alongs.append(along if found.size() > 3 else snappedf(at.dot(tangent), 0.01))
		LapSpy_room_faces.lap("room_faces:633")
		loose.append(not bool(found[2]))
	LapSpy_room_faces.lap("room_faces:634")
	var before: PackedFloat32Array = depths.duplicate()
	LapSpy_room_faces.lap("room_faces:635")
	for i: int in range(1, places.size() - 1):
		LapSpy_room_faces.lap("room_faces:636")
		if loose[i]:
			LapSpy_room_faces.lap("room_faces:637")
			depths[i] = clampf(((before[i - 1] + before[i + 1]) + 2.0 * before[i]) * 0.25, before[i] - 0.5, before[i] + 0.15)
	LapSpy_room_faces.lap("room_faces:638")
	var own := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:639")
	var theirs := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:640")
	var points := PackedVector3Array()
	LapSpy_room_faces.lap("room_faces:641")
	var spreads := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:642")
	var breaks := PackedInt32Array()
	LapSpy_room_faces.lap("room_faces:643")
	var opened: Array[Vector3] = face_openings(step, plane, tangent)
	LapSpy_room_faces.lap("room_faces:644")
	var footed: Array[Vector3] = face_openings(step, plane, tangent, "footing", 0.0)
	LapSpy_room_faces.lap("room_faces:645")
	var knees := PackedFloat32Array()
	LapSpy_room_faces.lap("room_faces:646")
	for i: int in range(places.size()):
		LapSpy_room_faces.lap("room_faces:647")
		var at: Vector3 = plane + tangent * alongs[i] + into * snappedf(maxf(depths[i], 0.0) + 0.0031, 0.01)
		LapSpy_room_faces.lap("room_faces:648")
		points.append(at)
		LapSpy_room_faces.lap("room_faces:649")
		spreads.append(absf(bounds[i] - depths[i]))
		LapSpy_room_faces.lap("room_faces:650")
		var upper: float = maxf(face_ground_near(input, side, step, rise, at + into * 0.001, gone), face_ground_near(input, side, step, rise, at + into * 0.001, Vector4.ZERO))
		LapSpy_room_faces.lap("room_faces:651")
		var lower: float = face_ground_near(input, side, step, rise, plane + tangent * places[i] - into * 0.001, gone)
		LapSpy_room_faces.lap("room_faces:652")
		var lifted: Vector2 = face_footed(footed, places[i], face_lifted(opened, places[i], lower if across else upper, upper if across else lower))
		LapSpy_room_faces.lap("room_faces:653")
		own.append(lifted.x)
		LapSpy_room_faces.lap("room_faces:654")
		theirs.append(lifted.y)
		LapSpy_room_faces.lap("room_faces:655")
		var on_line: Vector3 = plane + tangent * places[i]
		LapSpy_room_faces.lap("room_faces:656")
		knees.append(face_land(input, on_line + into * 0.05) + LAND_LIP.y if (gone_low > 0.0 and places[i] + half < gone_low + CLIFF_KNEE)
			or (gone_high > 0.0 and half - places[i] < gone_high + CLIFF_KNEE) else NAN)
	LapSpy_room_faces.lap("room_faces:658")
	for i: int in range(places.size() - 1):
		LapSpy_room_faces.lap("room_faces:659")
		if places[i + 1] - places[i] > 0.2:
			LapSpy_room_faces.lap("room_faces:660")
			continue
		LapSpy_room_faces.lap("room_faces:661")
		var stepped: bool = absf(minf(own[i], theirs[i]) - minf(own[i + 1], theirs[i + 1])) > RoomCliffs.FACE_BREAK_STEP
		LapSpy_room_faces.lap("room_faces:662")
		if face_opening_edge(opened, places[i], places[i + 1]) or stepped and not face_opening_edge(footed, places[i], places[i + 1]):
			LapSpy_room_faces.lap("room_faces:663")
			breaks.append(i)
	LapSpy_room_faces.lap("room_faces:664")
	return [own, theirs, points, spreads, true, breaks, gone, PackedFloat32Array(places), knees]

static func face_openings(step: Dictionary, plane: Vector3, tangent: Vector3, named: String = "openings", toe: float = FACE_TOE) -> Array[Vector3]:
	LapSpy_room_faces.lap("room_faces:667")
	var result: Array[Vector3] = []
	LapSpy_room_faces.lap("room_faces:668")
	var run: float = tangent.x + tangent.z
	LapSpy_room_faces.lap("room_faces:669")
	var origin: float = plane.x * absf(tangent.x) + plane.z * absf(tangent.z)
	LapSpy_room_faces.lap("room_faces:670")
	for opening: Vector3 in step.get(named, [] as Array[Vector3]):
		LapSpy_room_faces.lap("room_faces:671")
		var near: float = (opening.x - origin - opening.y) / run
		LapSpy_room_faces.lap("room_faces:672")
		var far: float = (opening.x - origin + opening.y) / run
		LapSpy_room_faces.lap("room_faces:673")
		result.append(Vector3(minf(near, far), maxf(near, far), opening.z + toe))
	LapSpy_room_faces.lap("room_faces:674")
	return result

static func face_lifted(opened: Array[Vector3], along: float, lower: float, upper: float) -> Vector2:
	LapSpy_room_faces.lap("room_faces:677")
	if not face_in_opening(opened, along):
		LapSpy_room_faces.lap("room_faces:678")
		return Vector2(lower, upper)
	LapSpy_room_faces.lap("room_faces:679")
	var lintel: float = -INF
	LapSpy_room_faces.lap("room_faces:680")
	for opening: Vector3 in opened:
		LapSpy_room_faces.lap("room_faces:681")
		if along > opening.x and along < opening.y:
			LapSpy_room_faces.lap("room_faces:682")
			lintel = maxf(lintel, opening.z)
	LapSpy_room_faces.lap("room_faces:683")
	return Vector2(minf(maxf(lower, lintel), upper), upper) if lower <= upper else Vector2(lower, minf(maxf(upper, lintel), lower))

static func face_footed(footed: Array[Vector3], along: float, pair: Vector2) -> Vector2:
	LapSpy_room_faces.lap("room_faces:686")
	for wall: Vector3 in footed:
		LapSpy_room_faces.lap("room_faces:687")
		if face_on_wall([wall] as Array[Vector3], along):
			LapSpy_room_faces.lap("room_faces:688")
			var foot: float = minf(wall.z, maxf(pair.x, pair.y))
			LapSpy_room_faces.lap("room_faces:689")
			return Vector2(maxf(pair.x, foot), maxf(pair.y, foot))
	LapSpy_room_faces.lap("room_faces:690")
	return pair

static func face_on_wall(footed: Array[Vector3], along: float) -> bool:
	LapSpy_room_faces.lap("room_faces:693")
	for wall: Vector3 in footed:
		LapSpy_room_faces.lap("room_faces:694")
		if along >= wall.x and along <= wall.y:
			LapSpy_room_faces.lap("room_faces:695")
			return true
	LapSpy_room_faces.lap("room_faces:696")
	return false

static func face_in_opening(opened: Array[Vector3], along: float) -> bool:
	LapSpy_room_faces.lap("room_faces:699")
	for opening: Vector3 in opened:
		LapSpy_room_faces.lap("room_faces:700")
		if along > opening.x and along < opening.y:
			LapSpy_room_faces.lap("room_faces:701")
			return true
	LapSpy_room_faces.lap("room_faces:702")
	return false

static func face_opening_edge(opened: Array[Vector3], from: float, to: float) -> bool:
	LapSpy_room_faces.lap("room_faces:705")
	for opening: Vector3 in opened:
		LapSpy_room_faces.lap("room_faces:706")
		if (from > opening.x and from < opening.y) != (to > opening.x and to < opening.y):
			LapSpy_room_faces.lap("room_faces:707")
			return true
	LapSpy_room_faces.lap("room_faces:708")
	return false

static func face_jamb(opened: Array[Vector3], along: float) -> float:
	LapSpy_room_faces.lap("room_faces:711")
	for opening: Vector3 in opened:
		LapSpy_room_faces.lap("room_faces:712")
		for edge: float in [opening.x, opening.y]:
			LapSpy_room_faces.lap("room_faces:713")
			if absf(along - edge) <= JAMB_HAIR * 4.0:
				LapSpy_room_faces.lap("room_faces:714")
				return edge
	LapSpy_room_faces.lap("room_faces:715")
	return NAN

static func face_break(input: FaceInput, spans: Array, local: Vector2, point: Vector3, way: Vector3, inward: Vector3) -> float:
	LapSpy_room_faces.lap("room_faces:718")
	if spans.size() < 4 or input.catalogue == null or not face_gone(input, spans, local, point, inward):
		LapSpy_room_faces.lap("room_faces:719")
		return 0.0
	LapSpy_room_faces.lap("room_faces:720")
	var along := Vector2(way.x, way.z)
	LapSpy_room_faces.lap("room_faces:721")
	var gone: float = 0.0
	LapSpy_room_faces.lap("room_faces:722")
	var kept: float = -1.0
	LapSpy_room_faces.lap("room_faces:723")
	for k: int in range(1, 33):
		LapSpy_room_faces.lap("room_faces:724")
		var distance: float = k * 0.5
		LapSpy_room_faces.lap("room_faces:725")
		if face_gone(input, spans, local + along * distance, point + way * distance, inward):
			LapSpy_room_faces.lap("room_faces:726")
			gone = distance
		else:
			LapSpy_room_faces.lap("room_faces:728")
			kept = distance
			LapSpy_room_faces.lap("room_faces:729")
			break
	LapSpy_room_faces.lap("room_faces:730")
	if kept < 0.0:
		LapSpy_room_faces.lap("room_faces:731")
		return gone
	LapSpy_room_faces.lap("room_faces:732")
	for k: int in range(4):
		LapSpy_room_faces.lap("room_faces:733")
		var middle: float = (gone + kept) * 0.5
		LapSpy_room_faces.lap("room_faces:734")
		if face_gone(input, spans, local + along * middle, point + way * middle, inward):
			LapSpy_room_faces.lap("room_faces:735")
			gone = middle
		else:
			LapSpy_room_faces.lap("room_faces:737")
			kept = middle
	LapSpy_room_faces.lap("room_faces:738")
	return (gone + kept) * 0.5

static func face_ground_near(input: FaceInput, side: int, step: Dictionary, rise: float, point: Vector3, gone: Vector4) -> float:
	LapSpy_room_faces.lap("room_faces:741")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:742")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:743")
	var along: float = clampf(point.dot(tangent), -Grid.SIZE / 2.0, Grid.SIZE / 2.0)
	LapSpy_room_faces.lap("room_faces:744")
	var at: Vector3 = point - tangent * (point.dot(tangent) - along)
	LapSpy_room_faces.lap("room_faces:745")
	var from_low: float = along + Grid.SIZE / 2.0
	LapSpy_room_faces.lap("room_faces:746")
	var from_high: float = Grid.SIZE / 2.0 - along
	LapSpy_room_faces.lap("room_faces:747")
	if at.dot(normal) <= Grid.SIZE / 2.0:
		LapSpy_room_faces.lap("room_faces:748")
		if input.catalogue != null and (from_low < gone.x or from_high < gone.y):
			LapSpy_room_faces.lap("room_faces:749")
			return face_land(input, at)
		LapSpy_room_faces.lap("room_faces:750")
		return input.floor_at(at)
	LapSpy_room_faces.lap("room_faces:751")
	if str(step.get("room", "")).is_empty():
		LapSpy_room_faces.lap("room_faces:752")
		return face_land(input, at) if bool(step.get("sampled", false)) and input.catalogue != null else rise
	LapSpy_room_faces.lap("room_faces:753")
	if input.catalogue != null and (from_low < gone.z or from_high < gone.w):
		LapSpy_room_faces.lap("room_faces:754")
		return face_land(input, at)
	LapSpy_room_faces.lap("room_faces:755")
	var there: Vector3 = at - normal * Grid.SIZE
	LapSpy_room_faces.lap("room_faces:756")
	return rise + GroundHeight.room_drawn_at(step.get("relief", PackedFloat32Array()), step.get("edge", PackedFloat32Array()),
		Vector2(there.x, there.z))

static func face_lip_likely(input: FaceInput, side: int, plane: Vector3, step: Dictionary) -> bool:
	LapSpy_room_faces.lap("room_faces:760")
	if input.catalogue == null:
		LapSpy_room_faces.lap("room_faces:761")
		return false
	LapSpy_room_faces.lap("room_faces:762")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:763")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:764")
	var least: float = float(step.get("least", RoomCliffs.LIP_LEAST)) * 0.6
	LapSpy_room_faces.lap("room_faces:765")
	for along: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		LapSpy_room_faces.lap("room_faces:766")
		for inside: float in [0.0, 2.0]:
			LapSpy_room_faces.lap("room_faces:767")
			var at: Vector3 = plane + tangent * along - normal * inside
			LapSpy_room_faces.lap("room_faces:768")
			if absf(input.floor_at(at) - face_land(input, at)) > least:
				LapSpy_room_faces.lap("room_faces:769")
				return true
	LapSpy_room_faces.lap("room_faces:770")
	return false

static func face_side_cut(spans: Array, side: int) -> bool:
	LapSpy_room_faces.lap("room_faces:773")
	if spans.size() < 4:
		LapSpy_room_faces.lap("room_faces:774")
		return false
	LapSpy_room_faces.lap("room_faces:775")
	for stretch: Vector2 in spans[side]:
		LapSpy_room_faces.lap("room_faces:776")
		if stretch.x <= -Grid.SIZE / 2.0 and stretch.y >= Grid.SIZE / 2.0:
			LapSpy_room_faces.lap("room_faces:777")
			return true
	LapSpy_room_faces.lap("room_faces:778")
	return false

static func face_to_land(spans: Array, local: Vector2) -> float:
	LapSpy_room_faces.lap("room_faces:781")
	var nearest: float = INF
	LapSpy_room_faces.lap("room_faces:782")
	if spans.size() < 4:
		LapSpy_room_faces.lap("room_faces:783")
		return nearest
	LapSpy_room_faces.lap("room_faces:784")
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	LapSpy_room_faces.lap("room_faces:785")
	for side: int in range(4):
		LapSpy_room_faces.lap("room_faces:786")
		var along: float = local.y if side % 2 == 0 else local.x
		LapSpy_room_faces.lap("room_faces:787")
		for stretch: Vector2 in spans[side]:
			LapSpy_room_faces.lap("room_faces:788")
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			LapSpy_room_faces.lap("room_faces:789")
			nearest = minf(nearest, Vector2(from_side[side], past).length())
	LapSpy_room_faces.lap("room_faces:790")
	return nearest

static func face_cut(input: FaceInput, spans: Array, local: Vector2, point: Vector3) -> bool:
	LapSpy_room_faces.lap("room_faces:793")
	if spans.size() < 4 or input.catalogue == null:
		LapSpy_room_faces.lap("room_faces:794")
		return false
	LapSpy_room_faces.lap("room_faces:795")
	var to_land: float = face_to_land(spans, local)
	LapSpy_room_faces.lap("room_faces:796")
	if to_land >= ReliefMaths.EDGE_WANDER:
		LapSpy_room_faces.lap("room_faces:797")
		return false
	LapSpy_room_faces.lap("room_faces:798")
	var cell: Vector3i = input.cell()
	LapSpy_room_faces.lap("room_faces:799")
	return to_land < ReliefMaths.edge_reach(Vector2(cell.x * Grid.SIZE + point.x, -cell.y * Grid.SIZE + point.z))

static func face_land(input: FaceInput, point: Vector3) -> float:
	LapSpy_room_faces.lap("room_faces:802")
	var layout: MapLayout = input.catalogue.layout
	LapSpy_room_faces.lap("room_faces:803")
	if layout.frame_of(input.id) != MapLayout.WORLD:
		LapSpy_room_faces.lap("room_faces:804")
		return 0.0
	LapSpy_room_faces.lap("room_faces:805")
	var cell: Vector3i = input.cell()
	LapSpy_room_faces.lap("room_faces:806")
	return GroundHeight.land_drawn(layout, Vector2(cell.x + point.x / Grid.SIZE, cell.y - point.z / Grid.SIZE)) \
		- SurfaceRank.LAND_UNDER - layout.ground.room_floor(input.id)

static func land_read(input: FaceInput) -> bool:
	LapSpy_room_faces.lap("room_faces:810")
	return input.catalogue != null and input.catalogue.layout.frame_of(input.id) == MapLayout.WORLD and input.catalogue.layout.has_land()

static func face_gone(input: FaceInput, spans: Array, local: Vector2, point: Vector3, inward: Vector3) -> bool:
	LapSpy_room_faces.lap("room_faces:813")
	if spans.size() < 4 or face_to_land(spans, local) >= ReliefMaths.EDGE_WANDER + RoomCliffs.FACE_BEHIND.z:
		LapSpy_room_faces.lap("room_faces:814")
		return false
	LapSpy_room_faces.lap("room_faces:815")
	var gone: int = 0
	LapSpy_room_faces.lap("room_faces:816")
	for k: int in range(3):
		LapSpy_room_faces.lap("room_faces:817")
		var depth: float = RoomCliffs.FACE_BEHIND[k]
		LapSpy_room_faces.lap("room_faces:818")
		if face_cut(input, spans, local + Vector2(inward.x, inward.z) * depth, point + inward * depth):
			LapSpy_room_faces.lap("room_faces:819")
			gone += 1
	LapSpy_room_faces.lap("room_faces:820")
	return gone >= 2

static func face_seam(input: FaceInput, side: int, along: float, spans: Array, ends: Array = [{}, {}], across: bool = false, remembered: Variant = null, window: float = 1.5) -> Array:
	LapSpy_room_faces.lap("room_faces:823")
	var marched: Dictionary = remembered if remembered is Dictionary else {}
	LapSpy_room_faces.lap("room_faces:824")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:825")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:826")
	var plane: Vector3 = normal * Grid.SIZE / 2.0
	LapSpy_room_faces.lap("room_faces:827")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_faces.lap("room_faces:828")
	var into: Vector3 = normal if across else -normal
	LapSpy_room_faces.lap("room_faces:829")
	var shift: Vector3 = -normal * Grid.SIZE if across else Vector3.ZERO
	LapSpy_room_faces.lap("room_faces:830")
	var limits := Vector2(-half, half)
	LapSpy_room_faces.lap("room_faces:831")
	for end: int in range(2):
		LapSpy_room_faces.lap("room_faces:832")
		var ended: Dictionary = ends[end]
		LapSpy_room_faces.lap("room_faces:833")
		if ended.is_empty():
			LapSpy_room_faces.lap("room_faces:834")
			continue
		LapSpy_room_faces.lap("room_faces:835")
		var within: float = float(ended["within"])
		LapSpy_room_faces.lap("room_faces:836")
		if (along <= -half + within + 0.001) if end == 0 else (along >= half - within - 0.001):
			LapSpy_room_faces.lap("room_faces:837")
			return [ended["point"], 0.0, true]
		LapSpy_room_faces.lap("room_faces:838")
		limits[end] = (-half + within) if end == 0 else (half - within)
	LapSpy_room_faces.lap("room_faces:839")
	var least: float = INF
	LapSpy_room_faces.lap("room_faces:840")
	var most: float = 0.0
	LapSpy_room_faces.lap("room_faces:841")
	for off: float in [0.0, -1.5, -1.0, -0.5, 0.5, 1.0, 1.5]:
		LapSpy_room_faces.lap("room_faces:842")
		if absf(off) > window + 0.001:
			LapSpy_room_faces.lap("room_faces:843")
			continue
		LapSpy_room_faces.lap("room_faces:844")
		var from_along: float = clampf(along + off, limits.x, limits.y)
		LapSpy_room_faces.lap("room_faces:845")
		var key: int = roundi(from_along * 100.0)
		LapSpy_room_faces.lap("room_faces:846")
		if not marched.has(key):
			LapSpy_room_faces.lap("room_faces:847")
			marched[key] = face_march(input, spans, plane + tangent * from_along, into, shift)
		LapSpy_room_faces.lap("room_faces:848")
		var d: float = marched[key]
		LapSpy_room_faces.lap("room_faces:849")
		if d < 0.0:
			LapSpy_room_faces.lap("room_faces:850")
			if off == 0.0:
				LapSpy_room_faces.lap("room_faces:851")
				least = -1.0
				LapSpy_room_faces.lap("room_faces:852")
				break
			LapSpy_room_faces.lap("room_faces:853")
			continue
		LapSpy_room_faces.lap("room_faces:854")
		least = minf(least, d)
		LapSpy_room_faces.lap("room_faces:855")
		most = maxf(most, d)
	LapSpy_room_faces.lap("room_faces:856")
	if least >= 0.0 and least < INF:
		LapSpy_room_faces.lap("room_faces:857")
		return [plane + tangent * along + into * least, most - least, false, least]
	LapSpy_room_faces.lap("room_faces:858")
	var towards_end: Vector3 = tangent * signf(along)
	LapSpy_room_faces.lap("room_faces:859")
	var corner: Vector3 = plane + towards_end * half
	LapSpy_room_faces.lap("room_faces:860")
	var way: Vector3 = into - towards_end
	LapSpy_room_faces.lap("room_faces:861")
	return [corner + way * maxf(face_march(input, spans, corner, way, shift), 0.0), 0.0, true]

static func face_march(input: FaceInput, spans: Array, from: Vector3, way: Vector3, shift: Vector3 = Vector3.ZERO) -> float:
	LapSpy_room_faces.lap("room_faces:864")
	var cell: Vector3i = input.cell()
	LapSpy_room_faces.lap("room_faces:865")
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	LapSpy_room_faces.lap("room_faces:866")
	var before: float = 0.0
	LapSpy_room_faces.lap("room_faces:867")
	for k: int in range(FACE_MARCH):
		LapSpy_room_faces.lap("room_faces:868")
		var d: float = k * 0.3
		LapSpy_room_faces.lap("room_faces:869")
		var p: Vector3 = from + way * d
		LapSpy_room_faces.lap("room_faces:870")
		if GroundKinds.floor_gap(spans, Vector2(p.x + shift.x, p.z + shift.z), origin + Vector2(p.x, p.z)) >= -0.001:
			LapSpy_room_faces.lap("room_faces:871")
			var after: float = d
			LapSpy_room_faces.lap("room_faces:872")
			for halving: int in range(3 if k > 0 else 0):
				LapSpy_room_faces.lap("room_faces:873")
				var middle: float = (before + after) * 0.5
				LapSpy_room_faces.lap("room_faces:874")
				var q: Vector3 = from + way * middle
				LapSpy_room_faces.lap("room_faces:875")
				if GroundKinds.floor_gap(spans, Vector2(q.x + shift.x, q.z + shift.z), origin + Vector2(q.x, q.z)) >= -0.001:
					LapSpy_room_faces.lap("room_faces:876")
					after = middle
				else:
					LapSpy_room_faces.lap("room_faces:878")
					before = middle
			LapSpy_room_faces.lap("room_faces:879")
			return (before + after) * 0.5
		LapSpy_room_faces.lap("room_faces:880")
		before = d
	LapSpy_room_faces.lap("room_faces:881")
	return -1.0

const FACE_TOE: float = 0.25

const JAMB_HAIR: float = 0.0005

const BLIND: StringName = &"blind_dark"

const BLIND_BACK: float = 0.35

const BLIND_THICK: float = 0.2

const BLIND_OVER: float = 0.02

const BLIND_MARGIN: float = 0.6

const BLIND_JOINT: float = 0.1

const PASSAGE_WIDE: float = 0.9

const PASSAGE_HEAD: float = 0.1

const PASSAGE_UNDER: float = 0.7

const FACE_MARCH: int = 18

const LAND_LIP: Vector3 = Vector3(0.7, 0.25, 0.1)

const CLIFF_TAIL: Vector3 = Vector3(6.0, 4.0, 0.45)

const CLIFF_STEEP: Vector2 = Vector2(0.6, 0.8)

const CLIFF_TOP_WINDOW: float = 0.5

const CLIFF_KNEE: float = 1.0

static func face_seam_end(input: FaceInput, side: int, toward: float, spans: Array, across: bool = false, cliff: bool = false) -> Dictionary:
	LapSpy_room_faces.lap("room_faces:918")
	var normal: Vector3 = input.normals[side]
	LapSpy_room_faces.lap("room_faces:919")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:920")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_faces.lap("room_faces:921")
	var into: Vector3 = normal if across else -normal
	LapSpy_room_faces.lap("room_faces:922")
	var shift: Vector3 = -normal * Grid.SIZE if across else Vector3.ZERO
	LapSpy_room_faces.lap("room_faces:923")
	var corner: Vector3 = normal * half + tangent * toward * half
	LapSpy_room_faces.lap("room_faces:924")
	var next: int = -1
	LapSpy_room_faces.lap("room_faces:925")
	for other: int in range(mini(4, input.normals.size())):
		LapSpy_room_faces.lap("room_faces:926")
		if input.normals[other].dot(tangent * toward) > 0.9:
			LapSpy_room_faces.lap("room_faces:927")
			next = other
	LapSpy_room_faces.lap("room_faces:928")
	if next < 0:
		LapSpy_room_faces.lap("room_faces:929")
		return {}
	LapSpy_room_faces.lap("room_faces:930")
	var there: Vector3 = corner + shift
	LapSpy_room_faces.lap("room_faces:931")
	if face_side_cut(spans, next) or (spans.size() >= 8 and GroundKinds.span_covers(spans[4 + next], there.z if next % 2 == 0 else there.x)):
		LapSpy_room_faces.lap("room_faces:932")
		var way: Vector3 = into - tangent * toward
		LapSpy_room_faces.lap("room_faces:933")
		var reach: float = maxf(face_march(input, spans, corner, way, shift), 0.0)
		LapSpy_room_faces.lap("room_faces:934")
		return {"point": corner + way * reach, "within": reach}
	LapSpy_room_faces.lap("room_faces:935")
	var beside: Dictionary = input.side_steps[next] if next < input.side_steps.size() and not cliff else {}
	LapSpy_room_faces.lap("room_faces:936")
	if bool(beside.get("face", false)):
		LapSpy_room_faces.lap("room_faces:937")
		var broken: float = face_break(input, spans, Vector2(corner.x, corner.z), corner, -normal, -tangent * toward)
		LapSpy_room_faces.lap("room_faces:938")
		return {"point": corner - normal * broken, "within": 0.0}
	LapSpy_room_faces.lap("room_faces:939")
	var begins: float = face_march(input, spans, corner, into, shift)
	LapSpy_room_faces.lap("room_faces:940")
	if begins < 0.0:
		LapSpy_room_faces.lap("room_faces:941")
		return {}
	LapSpy_room_faces.lap("room_faces:942")
	return {"point": corner + into * begins, "within": 0.0}

static func face_gap(step: Dictionary, rise: float, grounds: Array) -> float:
	LapSpy_room_faces.lap("room_faces:945")
	if not bool(step.get("sampled", false)):
		LapSpy_room_faces.lap("room_faces:946")
		return rise
	LapSpy_room_faces.lap("room_faces:947")
	var own: PackedFloat32Array = grounds[0]
	LapSpy_room_faces.lap("room_faces:948")
	var theirs: PackedFloat32Array = grounds[1]
	LapSpy_room_faces.lap("room_faces:949")
	var most: float = 0.0
	LapSpy_room_faces.lap("room_faces:950")
	for i: int in range(own.size()):
		LapSpy_room_faces.lap("room_faces:951")
		if absf(theirs[i] - own[i]) > absf(most):
			LapSpy_room_faces.lap("room_faces:952")
			most = theirs[i] - own[i]
	LapSpy_room_faces.lap("room_faces:953")
	return snappedf(most, 0.05)

static func face_row(input: FaceInput, side: int) -> Array:
	LapSpy_room_faces.lap("room_faces:956")
	if not input.keyed_by_cell():
		LapSpy_room_faces.lap("room_faces:957")
		return [input.edge_key(side), 0.0]
	LapSpy_room_faces.lap("room_faces:958")
	var cell: Vector3i = input.piece_cell()
	LapSpy_room_faces.lap("room_faces:959")
	if side % 2 == 0:
		LapSpy_room_faces.lap("room_faces:960")
		return ["v:%d:%d" % [cell.x + (1 if side == 2 else 0), cell.z], -cell.y * Grid.SIZE]
	LapSpy_room_faces.lap("room_faces:961")
	return ["h:%d:%d" % [cell.y + (1 if side == 1 else 0), cell.z], cell.x * Grid.SIZE]

static func build_face_rocks(view: MapRoomView, holder: Node3D, side: int, plane: Vector3, lows: Array[float], highs: Array[float], toward: Vector3,
		key: String, stairs: Array[Vector3]) -> void:
	LapSpy_room_faces.lap("room_faces:965")
	if not NatureKit.available():
		LapSpy_room_faces.lap("room_faces:966")
		return
	LapSpy_room_faces.lap("room_faces:967")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_faces.lap("room_faces:968")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_faces.lap("room_faces:969")
	var run: float = tangent.x + tangent.z
	LapSpy_room_faces.lap("room_faces:970")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_faces.lap("room_faces:971")
	rng.seed = (key + ":face-rocks").hash()
	LapSpy_room_faces.lap("room_faces:972")
	var rocks: Array[String] = RoomWaysBuilder.LEDGE_ROCKS
	LapSpy_room_faces.lap("room_faces:973")
	for at_rim: bool in [false, true]:
		LapSpy_room_faces.lap("room_faces:974")
		var along: float = -7.2 + rng.randf_range(0.0, 1.2)
		LapSpy_room_faces.lap("room_faces:975")
		var placed: int = 0
		LapSpy_room_faces.lap("room_faces:976")
		while along < 7.4 and placed < RoomCliffs.FACE_ROCKS:
			LapSpy_room_faces.lap("room_faces:977")
			var piece: String = rocks[rng.randi() % rocks.size()]
			LapSpy_room_faces.lap("room_faces:978")
			var height: float = rng.randf_range(0.3, 0.7) if at_rim else rng.randf_range(0.5, 1.1)
			LapSpy_room_faces.lap("room_faces:979")
			var off: float = rng.randf_range(0.25, 0.6) if at_rim else rng.randf_range(0.5, 1.3)
			LapSpy_room_faces.lap("room_faces:980")
			var turn: float = rng.randf_range(0.0, TAU)
			LapSpy_room_faces.lap("room_faces:981")
			var shade: int = 1 + rng.randi() % 3
			LapSpy_room_faces.lap("room_faces:982")
			var here: float = along
			LapSpy_room_faces.lap("room_faces:983")
			along += rng.randf_range(1.6, 3.0)
			LapSpy_room_faces.lap("room_faces:984")
			var map_along: float = here * run * (1.0 if side % 2 == 1 else -1.0)
			LapSpy_room_faces.lap("room_faces:985")
			var mesh: Mesh = NatureMeshes.mesh(piece)
			LapSpy_room_faces.lap("room_faces:986")
			if mesh == null:
				LapSpy_room_faces.lap("room_faces:987")
				continue
			LapSpy_room_faces.lap("room_faces:988")
			var column: int = clampi(roundi(here + 8.0), 0, lows.size() - 1)
			LapSpy_room_faces.lap("room_faces:989")
			var rock := MeshInstance3D.new()
			LapSpy_room_faces.lap("room_faces:990")
			rock.name = "FaceRock"
			LapSpy_room_faces.lap("room_faces:991")
			rock.mesh = mesh
			LapSpy_room_faces.lap("room_faces:992")
			rock.scale = Vector3.ONE * minf(height / maxf(NatureKit.height_of(piece), 0.01), 2.4 / maxf(NatureKit.width_of(piece), 0.01))
			LapSpy_room_faces.lap("room_faces:993")
			if at_rim:
				LapSpy_room_faces.lap("room_faces:994")
				off = maxf(off, NatureKit.width_of(piece) * rock.scale.x * 0.5 + RoomCliffs.FACE_CREST_BACK.x)
			LapSpy_room_faces.lap("room_faces:995")
			if FaceDressing.on_stair(stairs, here, NatureKit.width_of(piece) * rock.scale.x * 0.5):
				LapSpy_room_faces.lap("room_faces:996")
				rock.free()
				LapSpy_room_faces.lap("room_faces:997")
				continue
			LapSpy_room_faces.lap("room_faces:998")
			rock.rotation = Vector3(0.0, turn, 0.0)
			LapSpy_room_faces.lap("room_faces:999")
			rock.position = plane + tangent * here + toward * (-off if at_rim else off) \
				+ Vector3.UP * ((highs[column] if at_rim else lows[column]) - height * 0.2)
			LapSpy_room_faces.lap("room_faces:1001")
			rock.material_override = view.shaded_material(mesh, shade, NatureKit.ROCK_TONES["neutral"])
			LapSpy_room_faces.lap("room_faces:1002")
			holder.add_child(rock)
			LapSpy_room_faces.lap("room_faces:1003")
			placed += 1

static func face_look(step: Dictionary, rise: float) -> String:
	LapSpy_room_faces.lap("room_faces:1006")
	if bool(step.get("ledge", false)) or bool(step.get("walled", false)) or bool(step.get("climb", false)) \
			or str(step.get("kind", "")) == "tree":
		LapSpy_room_faces.lap("room_faces:1008")
		return ""
	LapSpy_room_faces.lap("room_faces:1009")
	if absf(rise) <= RoomCliffs.CLIFF_LOOK_LEAST:
		LapSpy_room_faces.lap("room_faces:1010")
		return ""
	LapSpy_room_faces.lap("room_faces:1011")
	return "cliff" if absf(rise) > RoomCliffs.CLIFF_BENCH_EVERY else "crag"
