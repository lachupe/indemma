class_name RoomFaces
extends RefCounted



static func build_face(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary) -> void:
	if view.surfaced:
		return
	step = in_piece(step, view.piece_span)
	var rows: FaceRows = RoomFill.of(view._catalogue).face_rows(view.id, side, view.land_segment, view._piece, step) \
		if view._catalogue != null else null
	if rows == null:
		rows = face_rows(view.face_input(RoomGroundFrame.ground_segment(view)), side, plane, step)
	attach(view, surface, side, plane, rows)
	if rows.nothing:
		return
	stand_blind(view, surface, side, plane, step)

static func stand_blind(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, step: Dictionary) -> void:
	for opening: Vector3 in step.get("blind", [] as Array[Vector3]):
		if view.piece_span == Vector2.ZERO or absf(opening.x) <= Grid.SIZE * 0.5:
			var held: Node3D = RoomGroundFrame.ground_side(view, surface, side)
			var through: bool = (step.get("passage", [] as Array[Vector3]) as Array).has(opening)
			var dark: MeshInstance3D = blind_rock(view.normals[side], plane, opening, blind_rise(step), view.kit_tint, blind_back(step), blind_lift(step),
				view.floor_tint() if through else Color.TRANSPARENT,
				float(step.get("blind_top", 0.0)), blind_low(step))
			if blind_rise(step) > 0.0:
				hang_on_room(view, held, dark)
			else:
				held.add_child(dark)

static func hang_on_room(view: MapRoomView, held: Node3D, dark: Node3D) -> void:
	var walk: Node = held
	while walk != null and walk != view:
		if walk is Node3D:
			dark.transform = (walk as Node3D).transform * dark.transform
		walk = walk.get_parent()
	view.add_child(dark)

static func blind_rise(step: Dictionary) -> float:
	return float(step.get("ground", step["rise"]))

static func blind_back(step: Dictionary) -> float:
	return maxf(BLIND_BACK, float(step.get("blind_back", 0.0)))

static func blind_lift(step: Dictionary) -> float:
	return blind_back(step) + BLIND_OVER if bool(step.get("blind_over", false)) else 0.0

static func blind_into(normal: Vector3, rise: float) -> Vector3:
	return -normal if rise < 0.0 else normal

static func blind_low(step: Dictionary) -> Vector2:
	return step.get("blind_low", Vector2.ZERO)

static func blind_box(normal: Vector3, plane: Vector3, opening: Vector3, rise: float, back: float = BLIND_BACK, under: float = FACE_TOE) -> AABB:
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var low: float = minf(rise, 0.0) - under
	var high: float = opening.z + FACE_TOE + BLIND_MARGIN
	if not is_zero_approx(rise):
		high = minf(high, maxf(rise, 0.0) + SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION))
	var middle: Vector3 = plane + tangent * opening.x * (tangent.x + tangent.z) + blind_into(normal, rise) * (back + BLIND_THICK * 0.5)
	var size: Vector3 = tangent.abs() * (opening.y + BLIND_MARGIN) * 2.0 + normal.abs() * BLIND_THICK + Vector3.UP * (high - low)
	return AABB(middle + Vector3.UP * (low + high) * 0.5 - size * 0.5, size)

static func blind_rock(normal: Vector3, plane: Vector3, opening: Vector3, rise: float, tint: Color, back: float = BLIND_BACK, lift: float = 0.0, floor_in: Color = Color.TRANSPARENT, wall_top: float = 0.0, low: Vector2 = Vector2.ZERO) -> MeshInstance3D:
	var through: bool = floor_in.a > 0.0
	var box: AABB = blind_box(normal, plane, opening, rise, back, PASSAGE_UNDER if through else FACE_TOE)
	var node := MeshInstance3D.new()
	node.name = "Blind"
	var into: Vector3 = blind_into(normal, rise)
	var mesh: PrimitiveMesh = blind_mesh(into, box.size, lift)
	node.set_meta(BLIND, into)
	node.mesh = mesh
	node.position = box.get_center()
	var cut: Dictionary = {}
	if lift > 0.0 or low.y > 0.0:
		var floor_at: float = plane.y - box.get_center().y
		var top: float = box.size.y * 0.5
		if wall_top > 0.0:
			top = minf(top, floor_at + wall_top)
		cut = OpeningDark.opening_cut(into, opening.y + BLIND_JOINT, top, back + BLIND_THICK * 0.5, Vector2(opening.y - low.x + BLIND_JOINT, floor_at + low.y) if low.y > 0.0 else Vector2.INF)
	cut["one_way"] = into
	if through:
		var gate := Vector4(opening.y * PASSAGE_WIDE, opening.z - PASSAGE_HEAD, plane.y - box.get_center().y, back + BLIND_THICK * 0.5)
		node.material_override = OpeningDark.passage(into, gate, floor_in, OpeningDark.ROCK * tint, lift, cut)
	else:
		node.material_override = OpeningDark.volume(mesh, into, OpeningDark.ROCK * tint, lift, cut)
	SightLand.mark(node)
	DrawReach.none(node)
	return node

static func blind_mesh(into: Vector3, size: Vector3, lift: float) -> PrimitiveMesh:
	if lift <= 0.0:
		var solid := BoxMesh.new()
		solid.size = size
		return solid
	var front := QuadMesh.new()
	var along_x: bool = absf(into.x) > absf(into.z)
	front.orientation = PlaneMesh.FACE_X if along_x else PlaneMesh.FACE_Z
	front.size = Vector2(size.z if along_x else size.x, size.y)
	front.center_offset = -into * BLIND_THICK * 0.5
	front.flip_faces = into.x + into.z > 0.0
	return front

static func in_piece(step: Dictionary, span: Vector2) -> Dictionary:
	if span.y <= 0.0 or not (step.has("openings") or step.has("footing") or step.has("stairs")):
		return step
	var piece: Dictionary = step.duplicate()
	for key: String in ["openings", "footing", "blind", "passage", "stairs"]:
		if not step.has(key):
			continue
		var moved: Array[Vector3] = []
		for opening: Vector3 in step[key]:
			moved.append(Vector3((opening.x - span.x) / span.y, opening.y / span.y, opening.z))
		piece[key] = moved
	return piece

static func full_wall(baked: Dictionary, gates: bool) -> bool:
	return RoomBuild.wall_run(baked, -Grid.SIZE * 0.5, Grid.SIZE * 0.5, gates)

## Whether the bake's wall alone holds a drop of `rise`: it runs the whole side and its courses stand, without a gap, from
## the lower floor to the upper one.
static func wall_holds_drop(baked: Dictionary, rise: float) -> bool:
	return full_wall(baked, false) and wall_reach(baked, rise) >= maxf(rise, 0.0) - SidePieces.STANDS_FROM

static func wall_reach(baked: Dictionary, rise: float) -> float:
	var reach: float = minf(rise, 0.0)
	for course: Vector2 in TypedRead.arr(baked, "heights"):
		if course.x <= reach + SidePieces.STANDS_FROM:
			reach = maxf(reach, course.y)
	return reach

static func stand_on_walls(steps: Array[Dictionary], catalogue: MapCatalogue, id: String) -> void:
	var build := RoomBuild.new(catalogue, null)
	if not catalogue.room_table.has(id) or build.in_shell(id):
		return
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		var step: Dictionary = steps[side]
		if not bool(step.get("face", false)) or bool(step.get("plinth", false)) or bool(step.get("climb", false)) \
				or bool(step.get("ledge", false)) or str(step.get("kind", "")) == "tree":
			continue
		if facts.is_empty():
			facts = build.read_sides(id)
		var footing: Array[Vector3] = wall_footing(facts[side], FaceInput.NORMALS[side], float(step["rise"]))
		if not footing.is_empty():
			step["footing"] = footing

static func wall_footing(baked: Dictionary, normal: Vector3, rise: float) -> Array[Vector3]:
	var footing: Array[Vector3] = []
	var reach: float = wall_reach(baked, rise)
	if reach <= minf(rise, 0.0) + SidePieces.STANDS_FROM:
		return footing
	for span: Dictionary in TypedRead.arr(baked, "stretches"):
		var from: float = float(span["from"])
		var to: float = float(span["to"])
		if RoomBuild.wall_run(baked, from, to):
			var run: float = normal.x - normal.z
			footing.append(Vector3((from + to) * 0.5 * run, (to - from) * 0.5, reach))
	return footing

static func retaining_lining(baked: Dictionary, finish: Dictionary) -> String:
	return str(finish["lining"]) if not finish.is_empty() and full_wall(baked, false) else ""

static func retaining_material(view: MapRoomView, side: int, rows: FaceRows) -> ShaderMaterial:
	if rows.cliff or rows.lip or rows.leaves or not rows.rocks.is_empty() or view.room_build == null:
		return null
	var rise: float = float(rows.metas.get(&"face_rise", 0.0))
	if is_zero_approx(rise):
		return null
	if StreetDressing.fenced(view.catalogue_of(), view.id, side):
		return StreetDressing.edge_material("earth", true) as ShaderMaterial
	var baked := RoomBuild.side(view, side)
	if not bool(baked.get("walled", false)):
		return null
	var edge := view.room_build.edge_at(view.id, side)
	if edge == null or edge.through:
		return null
	var far: String = edge.b if edge.a == view.id else edge.a
	var lower := view.id if rise > 0.0 else far
	var higher := far if rise > 0.0 else view.id
	var sockets := BuildingIndex.resolved(view.catalogue_of(), "sockets")
	var kind := "stone" if sockets.has(lower) and full_wall(baked, false) else retaining_finish(baked, BuildingIndex.resolved(view.catalogue_of(), "finishes"), lower, higher)
	if kind.is_empty():
		return null
	return HouseScans.material_for(kind, "", Palette.HOUSE_WALL) as ShaderMaterial

static func retaining_line(baked: Dictionary, fenced: bool) -> float:
	if fenced or baked.has("storey_top"):
		return Grid.SIZE * 0.5
	var spans: Array = baked["stretches"]
	return float(spans[0]["face"])

static func retaining_finish(baked: Dictionary, finishes: Dictionary, lower: String, higher: String) -> String:
	if finishes.has(lower):
		return retaining_lining(baked, finishes[lower])
	return "stone" if finishes.has(higher) and full_wall(baked, false) else ""

static func wall_face(arrays: Array, normal: Vector3, rise: float, face: float) -> Array:
	var copy := arrays.duplicate()
	var vertices: PackedVector3Array = (copy[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (copy[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var toward := -normal if rise > 0.0 else normal
	var tangent := Vector3(-toward.z, 0.0, toward.x)
	var reach := Grid.SIZE * 0.5 - face
	var crest: Dictionary[float, Vector3] = {}
	for i: int in vertices.size():
		var vertex := vertices[i]
		var at := vertex + normal * (Grid.SIZE * 0.5 - normal.dot(vertex))
		var along := tangent.dot(at)
		if not crest.has(along) or at.y > crest[along].y:
			crest[along] = at
		vertices[i] = at + toward * reach
		normals[i] = toward
	if reach > 0.0 and copy[Mesh.ARRAY_INDEX] is PackedInt32Array:
		var indices := (copy[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
		var keys := crest.keys()
		keys.sort()
		for i: int in range(1, keys.size()):
			var a := crest[keys[i - 1]]
			var b := crest[keys[i]]
			var start := vertices.size()
			for point: Vector3 in [a, b, b + toward * reach, a + toward * reach]:
				vertices.append(point)
				normals.append(Vector3.UP)
			indices.append_array(PackedInt32Array([start, start + 2, start + 1, start, start + 3, start + 2]))
		copy[Mesh.ARRAY_INDEX] = indices
	copy[Mesh.ARRAY_VERTEX] = vertices
	copy[Mesh.ARRAY_NORMAL] = normals
	return copy

static func attach(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, rows: FaceRows) -> void:
	if rows.nothing:
		return
	var holder: Node3D = FaceHolder.new() if rows.cliff else Node3D.new()
	holder.name = "FaceLip" if rows.lip else "Face"
	for meta: StringName in rows.metas:
		holder.set_meta(meta, rows.metas[meta])
	if rows.cliff:
		(holder as FaceHolder).hips = rows.hips
	RoomGroundFrame.ground_side(view, surface, side).add_child(holder)
	if rows.drawn():
		var lining := retaining_material(view, side, rows)
		var ground: Material = StreetDressing.side_ground(view, side) if lining == null and not rows.crest.is_empty() else null
		var arrays := rows.arrays if ground != null or rows.crest.is_empty() else joined(rows.arrays, rows.crest)
		if lining != null:
			var face := retaining_line(RoomBuild.side(view, side), StreetDressing.fenced(view.catalogue_of(), view.id, side))
			arrays = wall_face(arrays, view.normals[side], float(rows.metas[&"face_rise"]), face)
		holder.add_child(face_piece(arrays, lining if lining != null else view.face_material(rows.leaves, rows.toned)))
		if ground != null:
			var crest := face_piece(rows.crest, ground)
			crest.name = "Crest"
			holder.add_child(crest)
	if not rows.rocks.is_empty():
		build_face_rocks(view, holder, side, plane, rows.rocks[0], rows.rocks[1], rows.rocks[2], rows.key, rows.rocks[3])

static func joined(arrays: Array, more: Array) -> Array:
	var copy := arrays.duplicate()
	var vertices: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var colours: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	vertices.append_array(more[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	normals.append_array(more[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	colours.append_array(more[Mesh.ARRAY_COLOR] as PackedColorArray)
	copy[Mesh.ARRAY_VERTEX] = vertices
	copy[Mesh.ARRAY_NORMAL] = normals
	copy[Mesh.ARRAY_COLOR] = colours
	return copy

static func face_piece(arrays: Array, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Rock"
	SightLand.mark(node)
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	node.mesh = mesh
	DrawReach.none(node)
	node.material_override = material
	return node

static func warm_drawn() -> Array[Dictionary]:
	var normal: Vector3 = FaceInput.NORMALS[0]
	var rise: float = RoomCliffs.CLIFF_LOOK_LEAST * 0.5
	var shell: ShaderMaterial = RockMass.shell_rock(Color.WHITE, [])
	var linings: Array[Material] = [HouseScans.material_for("stone", "", Palette.HOUSE_WALL), StreetDressing.edge_material("earth", true)]
	var drawn: Array[Dictionary] = []
	for rocky: bool in [false, true]:
		var rows: FaceRows = face_rows(FaceInput.new(), 0, normal * Grid.SIZE * 0.5, {"rise": rise, "rocky": rocky})
		if not rows.drawn():
			continue
		drawn.append({"piece": face_piece(rows.arrays, shell), "bare": true})
		for worn: Material in [StreetDressing.edge_material("cobbles", false), RoomAttach.ground_material(null, {})]:
			drawn.append({"piece": face_piece(rows.arrays, worn), "bare": true})
		for lining: Material in linings:
			drawn.append({"piece": face_piece(wall_face(rows.arrays, normal, rise, Grid.SIZE * 0.5), lining), "bare": true})
	return drawn

static func face_rows(input: FaceInput, side: int, plane: Vector3, step: Dictionary) -> FaceRows:
	var none := FaceRows.new()
	if bool(step.get("aloft", false)):
		return none
	var rise: float = float(step.get("ground", step["rise"]))
	if bool(step.get("lip", false)) and not face_lip_likely(input, side, plane, step):
		return none
	var grounds: Array = face_grounds(input, side, plane, step, rise)
	if grounds.is_empty() or (bool(step.get("lip", false)) and absf(face_gap(step, rise, grounds)) < float(step.get("least", RoomCliffs.LIP_LEAST))):
		return none
	var owns: PackedFloat32Array = grounds[0]
	var theirses: PackedFloat32Array = grounds[1]
	var points: PackedVector3Array = grounds[2]
	var breaks: PackedInt32Array = grounds[5]
	var looked: bool = not face_look(step, face_gap(step, rise, grounds)).is_empty()
	if looked or bool(grounds[4]):
		var cliff: FaceRows = RoomCliffs.cliff_rows(input, side, plane, step, rise, grounds)
		cliff.looked = looked
		return cliff
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var toward: Vector3 = normal if rise < 0.0 else -normal
	var key: String = input.edge_key(side)
	var columns: Array[Array] = []
	var climbed: bool = bool(step.get("ledge", false))
	var ledge: bool = climbed or (bool(step.get("rocky", false)) and str(step.get("kind", "")) != "tree")
	var rows: int = RoomCliffs.LEDGE_FACE_ROWS if ledge else 4
	var waves := RandomNumberGenerator.new()
	waves.seed = (key + ":buttress").hash()
	var phases := Vector2(waves.randf_range(0.0, TAU), waves.randf_range(0.0, TAU))
	var lows: Array[float] = []
	var highs: Array[float] = []
	var opened: Array[Vector3] = face_openings(step, plane, tangent)
	var stairs: Array[Vector3] = face_openings(step, plane, tangent, "stairs")
	for step_along: int in range(17):
		var at: Vector3 = points[step_along]
		var jamb: float = face_jamb(opened, (at - plane).dot(tangent))
		var along: float = -8.0 + step_along if is_nan(jamb) else jamb
		var own: float = owns[step_along]
		var theirs: float = theirses[step_along]
		var low: float = minf(own, theirs) - 0.25
		var high: float = maxf(own, theirs)
		lows.append(low + 0.25)
		highs.append(high)
		var map_along: float = along * run
		var buttress: float = RoomCliffs.FACE_BUTTRESS * (0.5 + 0.3 * sin(map_along * 0.55 + phases.x) + 0.2 * sin(map_along * 1.3 + phases.y)) if ledge else 0.0
		var plain: float = 1.0
		var column: Array[Vector3] = []
		for row: int in range(rows + 1):
			var t: float = float(row) / rows
			var rng := RandomNumberGenerator.new()
			rng.seed = ("%s:face:%d:%d" % [key, roundi(along * run), row]).hash()
			var out: float = rng.randf_range(-1.0, 1.0) * RoomCliffs.FACE_BREAK * (1.0 - t)
			if ledge:
				out = (rng.randf_range(-1.0, 1.0) * RoomCliffs.LEDGE_FACE_BREAK * lerpf(0.35, 1.0, plain) * (1.0 - t) - buttress * pow(1.0 - t, 1.5)) \
					* clampf(minf(step_along, 16 - step_along) / 2.0, 0.0, 1.0)
				var point := Vector3(at.x, lerpf(low, high, clampf(t + (rng.randf_range(-0.35, 0.35) / rows if row > 0 and row < rows else 0.0), 0.0, 1.0)), at.z)
				if row > 0 and row < rows and step_along > 0 and step_along < 16 and is_nan(jamb):
					point += tangent * rng.randf_range(-RoomCliffs.FACE_SLIDE, RoomCliffs.FACE_SLIDE)
				column.append(point - toward * out)
				continue
			column.append(Vector3(at.x, lerpf(low, high, t), at.z) + toward * out)
		if ledge:
			var crest_rng := RandomNumberGenerator.new()
			crest_rng.seed = ("%s:crest:%d" % [key, roundi(map_along)]).hash()
			var horn: float = 0.0
			var crest: float = crest_rng.randf_range(0.1, RoomCliffs.FACE_CREST) if not face_in_opening(stairs, along) else 0.0
			var ended: float = clampf(minf(step_along, 16 - step_along) / 1.0, 0.0, 1.0)
			column.append(Vector3(at.x, high + (crest if ended > 0.0 else 0.0), at.z) - toward * (RoomCliffs.FACE_CREST_BACK.x + crest_rng.randf_range(-0.12, 0.12) + 0.2 * horn) * ended)
			column.append(Vector3(at.x, high - 0.05 * ended, at.z) - toward * RoomCliffs.FACE_CREST_BACK.y * ended)
		columns.append(FaceDressing.held_back(column, plane, toward, side, step["gate_hold"]) if step.has("gate_hold") else column)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var facets := RandomNumberGenerator.new()
	facets.seed = (key + ":facets").hash()
	var laid: int = 0
	for c: int in range(columns.size() - 1):
		if (highs[c] - lows[c] < RoomCliffs.FACE_LEAST and highs[c + 1] - lows[c + 1] < RoomCliffs.FACE_LEAST) or c in breaks:
			continue
		if not ledge:
			var higher: float = (theirses[c] - owns[c]) + (theirses[c + 1] - owns[c + 1])
			toward = normal if higher < 0.0 else -normal
		for row: int in range(columns[c].size() - 1):
			var a: Vector3 = columns[c][row]
			var b: Vector3 = columns[c + 1][row]
			var d: Vector3 = columns[c][row + 1]
			var e: Vector3 = columns[c + 1][row + 1]
			var cuts: Array[Array] = [[a, b, e], [a, e, d]]
			if ledge and facets.randi() % 2 == 0:
				cuts = [[a, b, d], [b, e, d]]
			for triangle: Array in cuts:
				var p0: Vector3 = triangle[0]
				var p1: Vector3 = triangle[1]
				var p2: Vector3 = triangle[2]
				var seen_from: Vector3 = toward if row < rows else Vector3.UP + (toward if row == rows else -toward)
				if (p1 - p0).cross(p2 - p0).dot(seen_from) > 0.0:
					var swap: Vector3 = p1
					p1 = p2
					p2 = swap
				if ledge:
					tool.set_normal(RoomWaysBuilder.lit_normal((p2 - p0).cross(p1 - p0).normalized()))
					var shade: float = facets.randf_range(0.8, 1.0)
					tool.set_color(Color(shade, shade, shade))
				for point: Vector3 in [p0, p1, p2]:
					tool.add_vertex(point)
				laid += 1
	if laid > 0 and not ledge:
		tool.index()
		tool.generate_normals()
	var made := FaceRows.new()
	made.nothing = false
	made.lip = bool(step.get("lip", false))
	made.leaves = str(step.get("kind", "")) == "tree"
	made.key = key
	if laid > 0:
		made.arrays = tool.commit_to_arrays()
	made.metas = {&"face_rise": face_gap(step, rise, grounds), &"face_line": points}
	if climbed:
		made.rocks = [lows, highs, normal if rise < 0.0 else -normal, stairs]
	return made

static func face_facts(catalogue: MapCatalogue, overlay: MapOverlay, id: String, result: Array[Dictionary], open: bool) -> Array:
	var layout: MapLayout = catalogue.layout
	var readable: bool = layout.frame_of(id) == MapLayout.WORLD and layout.has_land() and not open and layout.ground.land_cell(id)
	var own_spans: Array = []
	if readable:
		own_spans = catalogue.layout.ground.land_spans(id).duplicate()
		for _side: int in range(4):
			own_spans.append([])
	var watery: bool = ElevationRead.water_level(layout, id)
	for side: int in range(mini(4, result.size())):
		var step: Dictionary = result[side]
		var other: String = str(step.get("room", ""))
		if other.is_empty():
			var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
			var land_there: bool = readable and catalogue.layout.ground.across(id, side).is_empty() and is_nan(layout.footprint_level(beside))
			if step.is_empty():
				if land_there and face_side_cut(own_spans, side) and catalogue.layout.ground.land_side(id, side) != ReliefMaths.FACED:
					result[side] = {"room": "", "rise": 0.0, "ground": 0.0, "joined": false, "face": false, "climb": false, "kind": "",
						"relief": PackedFloat32Array(), "lip": true, "least": RoomCliffs.CLIFF_LOOK_LEAST if watery else RoomCliffs.LIP_LEAST,
						"sampled": true, "spans_own": own_spans, "runs_on": face_runs_on(catalogue, id, side, "", 0.0)}
			elif bool(step.get("face", false)):
				step["sampled"] = land_there
				step["spans_own"] = own_spans
				step["runs_on"] = face_runs_on(catalogue, id, side, "", float(step.get("ground", 0.0)))
			if land_there and readable and not result[side].is_empty():
				result[side]["meets"] = face_meets(catalogue, overlay, side, float(result[side].get("ground", 0.0)), bool(result[side].get("lip", false)))
			continue
		if not (bool(step.get("face", false)) or bool(step.get("plinth", false))):
			continue
		step["edge"] = PackedFloat32Array() if open or (layout.realised(other) and not layout.ground.on_slope(other)) or BakedRooms.indoor(catalogue, other) \
			else catalogue.layout.ground.edge(other)
		step["runs_on"] = face_runs_on(catalogue, id, side, other, float(step.get("ground", step["rise"])))
		step["spans_own"] = own_spans
		if readable and layout.ground.land_cell(other) and layout.frame_of(other) == MapLayout.WORLD:
			step["spans"] = catalogue.layout.ground.floor_spans(other)
	return own_spans

static func cliff_facts(_view: MapRoomView, _catalogue: MapCatalogue) -> Array:
	return [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]

static func face_meets(_catalogue: MapCatalogue, _overlay: MapOverlay, _side: int, _ground: float, _lip: bool) -> Vector2:
	return Vector2.ZERO

static func face_runs_on(catalogue: MapCatalogue, id: String, side: int, other: String, ground: float) -> Vector2:
	var layout: MapLayout = catalogue.layout
	var found := Vector2.ZERO
	if layout.frame_of(id) != MapLayout.WORLD or not layout.ground.land_cell(id):
		return found
	var ends := Vector2i(1, 3) if side % 2 == 0 else Vector2i(0, 2)
	for end: int in range(2):
		var beside: Array = layout.beside(id, ends[end])
		if beside.size() != 1 or not layout.ground.land_cell(str(beside[0])):
			continue
		var next: Dictionary = catalogue.layout.ground.across(str(beside[0]), side)
		var runs: bool = false
		if other.is_empty():
			runs = next.is_empty() and layout.rooms_at(MapLayout.WORLD, layout.cell_of(str(beside[0])) + Grid.OFFSETS[side]).is_empty()
		elif not next.is_empty():
			var beyond: float = float(next.get("ground", next["rise"]))
			runs = bool(next["face"]) and not bool(next["ledge"]) and not bool(next["climb"]) and not bool(next["plinth"]) \
				and signf(beyond) == signf(ground) and absf(beyond) > RoomCliffs.CLIFF_LOOK_LEAST
		if runs:
			found[end] = 1.0
	return found

static func face_grounds(input: FaceInput, side: int, plane: Vector3, step: Dictionary, rise: float) -> Array:
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var own := PackedFloat32Array()
	var theirs := PackedFloat32Array()
	var points := PackedVector3Array()
	var spreads := PackedFloat32Array()
	var breaks := PackedInt32Array()
	var spans: Array = step.get("spans_own", [])
	var seam: bool = bool(step.get("sampled", false)) and input.catalogue != null and face_side_cut(spans, side)
	if bool(step.get("lip", false)) and not seam:
		return []
	if seam:
		var ends: Array = [face_seam_end(input, side, -1.0, spans), face_seam_end(input, side, 1.0, spans)]
		var depths := PackedFloat32Array()
		var bounds := PackedFloat32Array()
		var alongs := PackedFloat32Array()
		var loose: Array[bool] = []
		var land_over: Array[bool] = []
		var marches: Dictionary = {}
		for step_along: int in range(17):
			var found: Array = face_seam(input, side, -8.0 + step_along, spans, ends, false, marches)
			var at: Vector3 = found[0]
			var depth: float = Grid.SIZE / 2.0 - at.dot(normal)
			var bound: float = depth + float(found[1])
			var over: bool = face_land(input, at) > input.floor_at(at) + RoomCliffs.FACE_LEAST
			if over:
				bound = depth
				depth += float(found[1])
			depths.append(depth)
			bounds.append(bound)
			alongs.append(at.dot(tangent))
			loose.append(not bool(found[2]))
			land_over.append(over)
		for pass_index: int in range(2):
			var before: PackedFloat32Array = depths.duplicate()
			for i: int in range(1, 16):
				if not loose[i]:
					continue
				var mean: float = (before[i - 1] + 2.0 * before[i] + before[i + 1]) * 0.25
				depths[i] = maxf(before[i], mean) if land_over[i] else clampf(mean, before[i] - 1.5, before[i] + 0.3)
		for i: int in range(17):
			var at: Vector3 = tangent * alongs[i] + normal * (Grid.SIZE / 2.0 - depths[i])
			points.append(at)
			spreads.append(absf(bounds[i] - depths[i]))
			own.append(input.floor_at(at))
			theirs.append(face_land(input, at))
		return [own, theirs, points, spreads, true, breaks, Vector4.ZERO]
	var gone := Vector4.ZERO
	var other: String = str(step.get("room", ""))
	var places: Array[float] = []
	for i: int in range(17):
		places.append(-8.0 + i)
	var cuts: Array[float] = []
	if input.catalogue != null:
		for end: int in range(2):
			var corner: Vector3 = plane + tangent * (-8.0 if end == 0 else 8.0)
			var way: Vector3 = tangent * (1.0 if end == 0 else -1.0)
			gone[end] = face_break(input, spans, Vector2(corner.x, corner.z), corner, way, -normal)
			if not other.is_empty():
				var there: Vector3 = corner - normal * Grid.SIZE
				gone[2 + end] = face_break(input, step.get("spans", []), Vector2(there.x, there.z), corner, way, normal)
			var found: Array[float] = []
			if absf(gone[end] - gone[2 + end]) <= 0.3 and gone[end] > 0.0 and gone[2 + end] > 0.0:
				gone[2 + end] = gone[end]
			for which: int in [end, 2 + end]:
				if gone[which] < 0.05:
					gone[which] = 0.0
			for distance: float in [gone[end], gone[2 + end]]:
				if distance > 0.0 and distance < 15.5 and (found.is_empty() or absf(found[0] - distance) > 0.3):
					found.append(distance)
			for distance: float in found:
				cuts.append(-8.0 + distance if end == 0 else 8.0 - distance)
	var opened: Array[Vector3] = face_openings(step, plane, tangent)
	var footed: Array[Vector3] = face_openings(step, plane, tangent, "footing", 0.0)
	for wall: Vector3 in footed:
		for edge: float in [wall.x, wall.y]:
			if absf(edge) < 7.9:
				cuts.append(edge)
	var jambs: Array[float] = []
	for opening: Vector3 in opened:
		for edge: float in [opening.x, opening.y]:
			if absf(edge) < 7.9:
				jambs.append(edge)
	cuts.append_array(jambs)
	for cut: float in cuts:
		var half: float = JAMB_HAIR if jambs.has(cut) else 0.05
		for twice: int in range(2):
			var nearest: int = -1
			for i: int in range(places.size()):
				if is_equal_approx(places[i], roundf(places[i])) and absf(places[i]) < 7.5 \
						and (nearest < 0 or absf(places[i] - cut) < absf(places[nearest] - cut)):
					nearest = i
			if nearest >= 0:
				places.remove_at(nearest)
		places.append(clampf(cut - half, -7.95, 7.9))
		places.append(clampf(cut + half, -7.9, 7.95))
	places.sort()
	var cliffed: int = int(step.get("cliffed", 0)) if input.catalogue != null else 0
	if cliffed != 0:
		return cliff_grounds(input, side, plane, step, rise, cliffed, places, gone)
	for i: int in range(places.size()):
		var along: float = places[i]
		var at: Vector3 = plane + tangent * along
		points.append(at)
		var lower: float = face_ground_near(input, side, step, rise, at - normal * 0.001, gone)
		var upper: float = face_ground_near(input, side, step, rise, at + normal * 0.001, gone)
		var lifted: Vector2 = face_footed(footed, along, face_lifted(opened, along, lower, upper))
		own.append(lifted.x)
		theirs.append(lifted.y)
	for i: int in range(places.size() - 1):
		if places[i + 1] - places[i] > 0.2:
			continue
		if face_opening_edge(opened, places[i], places[i + 1]):
			breaks.append(i)
			continue
		if face_opening_edge(footed, places[i], places[i + 1]):
			continue
		var low_here: float = minf(own[i], theirs[i])
		var low_next: float = minf(own[i + 1], theirs[i + 1])
		var high_here: float = maxf(own[i], theirs[i])
		var high_next: float = maxf(own[i + 1], theirs[i + 1])
		if absf(low_here - low_next) > RoomCliffs.FACE_BREAK_STEP or absf(high_here - high_next) > RoomCliffs.FACE_BREAK_STEP:
			breaks.append(i)
	return [own, theirs, points, spreads, false, breaks, gone]

static func cliff_grounds(input: FaceInput, side: int, plane: Vector3, step: Dictionary, rise: float, cliffed: int, places: Array[float], gone: Vector4) -> Array:
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE / 2.0
	var across: bool = cliffed < 0
	var into: Vector3 = normal if across else -normal
	var cut: Array = step.get("spans", []) if across else step.get("spans_own", [])
	var gone_low: float = gone.z if across else gone.x
	var gone_high: float = gone.w if across else gone.y
	var ends: Array = [face_seam_end(input, side, -1.0, cut, across, true), face_seam_end(input, side, 1.0, cut, across, true)]
	var depths := PackedFloat32Array()
	var bounds := PackedFloat32Array()
	var alongs := PackedFloat32Array()
	var loose: Array[bool] = []
	var marches: Dictionary = {}
	for along: float in places:
		var found: Array = face_seam(input, side, along, cut, ends, across, marches, CLIFF_TOP_WINDOW)
		var at: Vector3 = found[0]
		var depth: float = float(found[3]) if found.size() > 3 else snappedf((at - plane).dot(into), 0.01)
		depths.append(depth)
		bounds.append(depth + float(found[1]))
		alongs.append(along if found.size() > 3 else snappedf(at.dot(tangent), 0.01))
		loose.append(not bool(found[2]))
	var before: PackedFloat32Array = depths.duplicate()
	for i: int in range(1, places.size() - 1):
		if loose[i]:
			depths[i] = clampf(((before[i - 1] + before[i + 1]) + 2.0 * before[i]) * 0.25, before[i] - 0.5, before[i] + 0.15)
	var own := PackedFloat32Array()
	var theirs := PackedFloat32Array()
	var points := PackedVector3Array()
	var spreads := PackedFloat32Array()
	var breaks := PackedInt32Array()
	var opened: Array[Vector3] = face_openings(step, plane, tangent)
	var footed: Array[Vector3] = face_openings(step, plane, tangent, "footing", 0.0)
	var knees := PackedFloat32Array()
	for i: int in range(places.size()):
		var at: Vector3 = plane + tangent * alongs[i] + into * snappedf(maxf(depths[i], 0.0) + 0.0031, 0.01)
		points.append(at)
		spreads.append(absf(bounds[i] - depths[i]))
		var upper: float = maxf(face_ground_near(input, side, step, rise, at + into * 0.001, gone), face_ground_near(input, side, step, rise, at + into * 0.001, Vector4.ZERO))
		var lower: float = face_ground_near(input, side, step, rise, plane + tangent * places[i] - into * 0.001, gone)
		var lifted: Vector2 = face_footed(footed, places[i], face_lifted(opened, places[i], lower if across else upper, upper if across else lower))
		own.append(lifted.x)
		theirs.append(lifted.y)
		var on_line: Vector3 = plane + tangent * places[i]
		knees.append(face_land(input, on_line + into * 0.05) + LAND_LIP.y if (gone_low > 0.0 and places[i] + half < gone_low + CLIFF_KNEE)
			or (gone_high > 0.0 and half - places[i] < gone_high + CLIFF_KNEE) else NAN)
	for i: int in range(places.size() - 1):
		if places[i + 1] - places[i] > 0.2:
			continue
		var stepped: bool = absf(minf(own[i], theirs[i]) - minf(own[i + 1], theirs[i + 1])) > RoomCliffs.FACE_BREAK_STEP
		if face_opening_edge(opened, places[i], places[i + 1]) or stepped and not face_opening_edge(footed, places[i], places[i + 1]):
			breaks.append(i)
	return [own, theirs, points, spreads, true, breaks, gone, PackedFloat32Array(places), knees]

static func face_openings(step: Dictionary, plane: Vector3, tangent: Vector3, named: String = "openings", toe: float = FACE_TOE) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var run: float = tangent.x + tangent.z
	var origin: float = plane.x * absf(tangent.x) + plane.z * absf(tangent.z)
	for opening: Vector3 in step.get(named, [] as Array[Vector3]):
		var near: float = (opening.x - origin - opening.y) / run
		var far: float = (opening.x - origin + opening.y) / run
		result.append(Vector3(minf(near, far), maxf(near, far), opening.z + toe))
	return result

static func face_lifted(opened: Array[Vector3], along: float, lower: float, upper: float) -> Vector2:
	if not face_in_opening(opened, along):
		return Vector2(lower, upper)
	var lintel: float = -INF
	for opening: Vector3 in opened:
		if along > opening.x and along < opening.y:
			lintel = maxf(lintel, opening.z)
	return Vector2(minf(maxf(lower, lintel), upper), upper) if lower <= upper else Vector2(lower, minf(maxf(upper, lintel), lower))

static func face_footed(footed: Array[Vector3], along: float, pair: Vector2) -> Vector2:
	for wall: Vector3 in footed:
		if face_on_wall([wall] as Array[Vector3], along):
			var foot: float = minf(wall.z, maxf(pair.x, pair.y))
			return Vector2(maxf(pair.x, foot), maxf(pair.y, foot))
	return pair

static func face_on_wall(footed: Array[Vector3], along: float) -> bool:
	for wall: Vector3 in footed:
		if along >= wall.x and along <= wall.y:
			return true
	return false

static func face_in_opening(opened: Array[Vector3], along: float) -> bool:
	for opening: Vector3 in opened:
		if along > opening.x and along < opening.y:
			return true
	return false

static func face_opening_edge(opened: Array[Vector3], from: float, to: float) -> bool:
	for opening: Vector3 in opened:
		if (from > opening.x and from < opening.y) != (to > opening.x and to < opening.y):
			return true
	return false

static func face_jamb(opened: Array[Vector3], along: float) -> float:
	for opening: Vector3 in opened:
		for edge: float in [opening.x, opening.y]:
			if absf(along - edge) <= JAMB_HAIR * 4.0:
				return edge
	return NAN

static func face_break(input: FaceInput, spans: Array, local: Vector2, point: Vector3, way: Vector3, inward: Vector3) -> float:
	if spans.size() < 4 or input.catalogue == null or not face_gone(input, spans, local, point, inward):
		return 0.0
	var along := Vector2(way.x, way.z)
	var gone: float = 0.0
	var kept: float = -1.0
	for k: int in range(1, 33):
		var distance: float = k * 0.5
		if face_gone(input, spans, local + along * distance, point + way * distance, inward):
			gone = distance
		else:
			kept = distance
			break
	if kept < 0.0:
		return gone
	for k: int in range(4):
		var middle: float = (gone + kept) * 0.5
		if face_gone(input, spans, local + along * middle, point + way * middle, inward):
			gone = middle
		else:
			kept = middle
	return (gone + kept) * 0.5

static func face_ground_near(input: FaceInput, side: int, step: Dictionary, rise: float, point: Vector3, gone: Vector4) -> float:
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along: float = clampf(point.dot(tangent), -Grid.SIZE / 2.0, Grid.SIZE / 2.0)
	var at: Vector3 = point - tangent * (point.dot(tangent) - along)
	var from_low: float = along + Grid.SIZE / 2.0
	var from_high: float = Grid.SIZE / 2.0 - along
	if at.dot(normal) <= Grid.SIZE / 2.0:
		if input.catalogue != null and (from_low < gone.x or from_high < gone.y):
			return face_land(input, at)
		return input.floor_at(at)
	if str(step.get("room", "")).is_empty():
		return face_land(input, at) if bool(step.get("sampled", false)) and input.catalogue != null else rise
	if input.catalogue != null and (from_low < gone.z or from_high < gone.w):
		return face_land(input, at)
	var there: Vector3 = at - normal * Grid.SIZE
	return rise + GroundHeight.room_drawn_at(step.get("relief", PackedFloat32Array()), step.get("edge", PackedFloat32Array()),
		Vector2(there.x, there.z))

static func face_lip_likely(input: FaceInput, side: int, plane: Vector3, step: Dictionary) -> bool:
	if input.catalogue == null:
		return false
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var least: float = float(step.get("least", RoomCliffs.LIP_LEAST)) * 0.6
	for along: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		for inside: float in [0.0, 2.0]:
			var at: Vector3 = plane + tangent * along - normal * inside
			if absf(input.floor_at(at) - face_land(input, at)) > least:
				return true
	return false

static func face_side_cut(spans: Array, side: int) -> bool:
	if spans.size() < 4:
		return false
	for stretch: Vector2 in spans[side]:
		if stretch.x <= -Grid.SIZE / 2.0 and stretch.y >= Grid.SIZE / 2.0:
			return true
	return false

static func face_to_land(spans: Array, local: Vector2) -> float:
	var nearest: float = INF
	if spans.size() < 4:
		return nearest
	var from_side: Array[float] = [local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y]
	for side: int in range(4):
		var along: float = local.y if side % 2 == 0 else local.x
		for stretch: Vector2 in spans[side]:
			var past: float = maxf(maxf(stretch.x - along, along - stretch.y), 0.0)
			nearest = minf(nearest, Vector2(from_side[side], past).length())
	return nearest

static func face_cut(input: FaceInput, spans: Array, local: Vector2, point: Vector3) -> bool:
	if spans.size() < 4 or input.catalogue == null:
		return false
	var to_land: float = face_to_land(spans, local)
	if to_land >= ReliefMaths.EDGE_WANDER:
		return false
	var cell: Vector3i = input.cell()
	return to_land < ReliefMaths.edge_reach(Vector2(cell.x * Grid.SIZE + point.x, -cell.y * Grid.SIZE + point.z))

static func face_land(input: FaceInput, point: Vector3) -> float:
	var layout: MapLayout = input.catalogue.layout
	if layout.frame_of(input.id) != MapLayout.WORLD:
		return 0.0
	var cell: Vector3i = input.cell()
	return GroundHeight.land_drawn(layout, Vector2(cell.x + point.x / Grid.SIZE, cell.y - point.z / Grid.SIZE)) \
		- SurfaceRank.LAND_UNDER - layout.ground.room_floor(input.id)

static func land_read(input: FaceInput) -> bool:
	return input.catalogue != null and input.catalogue.layout.frame_of(input.id) == MapLayout.WORLD and input.catalogue.layout.has_land()

static func face_gone(input: FaceInput, spans: Array, local: Vector2, point: Vector3, inward: Vector3) -> bool:
	if spans.size() < 4 or face_to_land(spans, local) >= ReliefMaths.EDGE_WANDER + RoomCliffs.FACE_BEHIND.z:
		return false
	var gone: int = 0
	for k: int in range(3):
		var depth: float = RoomCliffs.FACE_BEHIND[k]
		if face_cut(input, spans, local + Vector2(inward.x, inward.z) * depth, point + inward * depth):
			gone += 1
	return gone >= 2

static func face_seam(input: FaceInput, side: int, along: float, spans: Array, ends: Array = [{}, {}], across: bool = false, remembered: Variant = null, window: float = 1.5) -> Array:
	var marched: Dictionary = remembered if remembered is Dictionary else {}
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var plane: Vector3 = normal * Grid.SIZE / 2.0
	var half: float = Grid.SIZE / 2.0
	var into: Vector3 = normal if across else -normal
	var shift: Vector3 = -normal * Grid.SIZE if across else Vector3.ZERO
	var limits := Vector2(-half, half)
	for end: int in range(2):
		var ended: Dictionary = ends[end]
		if ended.is_empty():
			continue
		var within: float = float(ended["within"])
		if (along <= -half + within + 0.001) if end == 0 else (along >= half - within - 0.001):
			return [ended["point"], 0.0, true]
		limits[end] = (-half + within) if end == 0 else (half - within)
	var least: float = INF
	var most: float = 0.0
	for off: float in [0.0, -1.5, -1.0, -0.5, 0.5, 1.0, 1.5]:
		if absf(off) > window + 0.001:
			continue
		var from_along: float = clampf(along + off, limits.x, limits.y)
		var key: int = roundi(from_along * 100.0)
		if not marched.has(key):
			marched[key] = face_march(input, spans, plane + tangent * from_along, into, shift)
		var d: float = marched[key]
		if d < 0.0:
			if off == 0.0:
				least = -1.0
				break
			continue
		least = minf(least, d)
		most = maxf(most, d)
	if least >= 0.0 and least < INF:
		return [plane + tangent * along + into * least, most - least, false, least]
	var towards_end: Vector3 = tangent * signf(along)
	var corner: Vector3 = plane + towards_end * half
	var way: Vector3 = into - towards_end
	return [corner + way * maxf(face_march(input, spans, corner, way, shift), 0.0), 0.0, true]

static func face_march(input: FaceInput, spans: Array, from: Vector3, way: Vector3, shift: Vector3 = Vector3.ZERO) -> float:
	var cell: Vector3i = input.cell()
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var before: float = 0.0
	for k: int in range(FACE_MARCH):
		var d: float = k * 0.3
		var p: Vector3 = from + way * d
		if GroundKinds.floor_gap(spans, Vector2(p.x + shift.x, p.z + shift.z), origin + Vector2(p.x, p.z)) >= -0.001:
			var after: float = d
			for halving: int in range(3 if k > 0 else 0):
				var middle: float = (before + after) * 0.5
				var q: Vector3 = from + way * middle
				if GroundKinds.floor_gap(spans, Vector2(q.x + shift.x, q.z + shift.z), origin + Vector2(q.x, q.z)) >= -0.001:
					after = middle
				else:
					before = middle
			return (before + after) * 0.5
		before = d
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
	var normal: Vector3 = input.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE / 2.0
	var into: Vector3 = normal if across else -normal
	var shift: Vector3 = -normal * Grid.SIZE if across else Vector3.ZERO
	var corner: Vector3 = normal * half + tangent * toward * half
	var next: int = -1
	for other: int in range(mini(4, input.normals.size())):
		if input.normals[other].dot(tangent * toward) > 0.9:
			next = other
	if next < 0:
		return {}
	var there: Vector3 = corner + shift
	if face_side_cut(spans, next) or (spans.size() >= 8 and GroundKinds.span_covers(spans[4 + next], there.z if next % 2 == 0 else there.x)):
		var way: Vector3 = into - tangent * toward
		var reach: float = maxf(face_march(input, spans, corner, way, shift), 0.0)
		return {"point": corner + way * reach, "within": reach}
	var beside: Dictionary = input.side_steps[next] if next < input.side_steps.size() and not cliff else {}
	if bool(beside.get("face", false)):
		var broken: float = face_break(input, spans, Vector2(corner.x, corner.z), corner, -normal, -tangent * toward)
		return {"point": corner - normal * broken, "within": 0.0}
	var begins: float = face_march(input, spans, corner, into, shift)
	if begins < 0.0:
		return {}
	return {"point": corner + into * begins, "within": 0.0}

static func face_gap(step: Dictionary, rise: float, grounds: Array) -> float:
	if not bool(step.get("sampled", false)):
		return rise
	var own: PackedFloat32Array = grounds[0]
	var theirs: PackedFloat32Array = grounds[1]
	var most: float = 0.0
	for i: int in range(own.size()):
		if absf(theirs[i] - own[i]) > absf(most):
			most = theirs[i] - own[i]
	return snappedf(most, 0.05)

static func face_row(input: FaceInput, side: int) -> Array:
	if not input.keyed_by_cell():
		return [input.edge_key(side), 0.0]
	var cell: Vector3i = input.piece_cell()
	if side % 2 == 0:
		return ["v:%d:%d" % [cell.x + (1 if side == 2 else 0), cell.z], -cell.y * Grid.SIZE]
	return ["h:%d:%d" % [cell.y + (1 if side == 1 else 0), cell.z], cell.x * Grid.SIZE]

static func build_face_rocks(view: MapRoomView, holder: Node3D, side: int, plane: Vector3, lows: Array[float], highs: Array[float], toward: Vector3,
		key: String, stairs: Array[Vector3]) -> void:
	if not NatureKit.available():
		return
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":face-rocks").hash()
	var rocks: Array[String] = RoomWaysBuilder.LEDGE_ROCKS
	for at_rim: bool in [false, true]:
		var along: float = -7.2 + rng.randf_range(0.0, 1.2)
		var placed: int = 0
		while along < 7.4 and placed < RoomCliffs.FACE_ROCKS:
			var piece: String = rocks[rng.randi() % rocks.size()]
			var height: float = rng.randf_range(0.3, 0.7) if at_rim else rng.randf_range(0.5, 1.1)
			var off: float = rng.randf_range(0.25, 0.6) if at_rim else rng.randf_range(0.5, 1.3)
			var turn: float = rng.randf_range(0.0, TAU)
			var shade: int = 1 + rng.randi() % 3
			var here: float = along
			along += rng.randf_range(1.6, 3.0)
			var map_along: float = here * run * (1.0 if side % 2 == 1 else -1.0)
			var mesh: Mesh = NatureMeshes.mesh(piece)
			if mesh == null:
				continue
			var column: int = clampi(roundi(here + 8.0), 0, lows.size() - 1)
			var rock := MeshInstance3D.new()
			rock.name = "FaceRock"
			rock.mesh = mesh
			rock.scale = Vector3.ONE * minf(height / maxf(NatureKit.height_of(piece), 0.01), 2.4 / maxf(NatureKit.width_of(piece), 0.01))
			if at_rim:
				off = maxf(off, NatureKit.width_of(piece) * rock.scale.x * 0.5 + RoomCliffs.FACE_CREST_BACK.x)
			if FaceDressing.on_stair(stairs, here, NatureKit.width_of(piece) * rock.scale.x * 0.5):
				rock.free()
				continue
			rock.rotation = Vector3(0.0, turn, 0.0)
			rock.position = plane + tangent * here + toward * (-off if at_rim else off) \
				+ Vector3.UP * ((highs[column] if at_rim else lows[column]) - height * 0.2)
			rock.material_override = view.shaded_material(mesh, shade, NatureKit.ROCK_TONES["neutral"])
			holder.add_child(rock)
			placed += 1

static func face_look(step: Dictionary, rise: float) -> String:
	if bool(step.get("ledge", false)) or bool(step.get("walled", false)) or bool(step.get("climb", false)) \
			or str(step.get("kind", "")) == "tree":
		return ""
	if absf(rise) <= RoomCliffs.CLIFF_LOOK_LEAST:
		return ""
	return "cliff" if absf(rise) > RoomCliffs.CLIFF_BENCH_EVERY else "crag"
