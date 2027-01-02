# tier: fast
extends "res://tests/test_support.gd"


const TOLERANCE: float = 0.1
const STEP_LIMIT_MS: float = 4.0
const TIMING_TURNS: int = 3
var failed: bool = false
const SLOPE := Vector2(0.3, -0.15)

func ground(at: Vector3) -> float:
	return SLOPE.x * at.x + SLOPE.y * at.z + 0.2 * sin(at.x * 0.4)

func run() -> void:
	check("town" in ModelFooting.SETTLED and "village" in ModelFooting.SETTLED, "ModelFooting.SETTLED holds the town and the village")
	var icon := PortalIcon.new()
	root.add_child(icon)
	var yard := PlaneMesh.new()
	yard.size = Vector2.ONE * 14.0
	yard.subdivide_width = 12
	yard.subdivide_depth = 12
	var wall := BoxMesh.new()
	wall.size = Vector3(14.0, TownModel.WALL_HIGH, TownModel.WALL_THICK)
	wall.subdivide_width = 12
	icon.add_piece(made(yard), Transform3D.IDENTITY, StandardMaterial3D.new(), "Yard")
	icon.add_piece(made(wall), Transform3D(Basis.IDENTITY, Vector3(0.0, TownModel.WALL_HIGH * 0.5, -7.0)), StandardMaterial3D.new(), "Wall")
	icon.rotation.y = PI * 0.5
	icon.position = Vector3(5.0, 0.0, -3.0)
	var middle: float = ground(icon.position)
	var spot: Placement.Spot = Placement.spot(Callable(self, "ground"))
	spot.box = ModelFooting.bounds(icon)
	spot.level = middle - Placement.bottom_of(icon, spot.box) - Placement.DRAPE_SINK
	Placement.place(icon, spot, Placement.Footing.SINK)
	var tall_before: float = spot.box.size.y
	var most: float = Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle, true)
	check(most > 1.0, "The slope bends the model: %.2f" % most)
	var first: Array = yard_gaps(icon)
	Placement.drape(icon, icon.pieces, Callable(self, "ground"), middle, true)
	var again: Array = yard_gaps(icon)
	check(int(first[0]) > 20, "The yard has vertices: %d" % int(first[0]))
	check(float(first[1]) <= TOLERANCE, "Every yard vertex lies on the land: worst %.3f" % float(first[1]))
	check(absf(float(again[1]) - float(first[1])) < 0.001, "A second drape bends from the model as built: %.3f, %.3f" % [float(first[1]), float(again[1])])
	var wall_top: float = -INF
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) != "Wall":
			continue
		for v: Vector3 in vertices_in_parent(icon, piece):
			wall_top = maxf(wall_top, v.y - ground(v))
	check(wall_top > TownModel.WALL_HIGH * 0.9 and wall_top < tall_before + TOLERANCE,
		"The walls stand their height over the land: %.2f (the model %.2f tall)" % [wall_top, tall_before])
	check(icon.has_meta(Placement.DRAPED), "The model says it is draped")
	check_cliff()
	check_steep()
	check_levels()
	check_too_steep()
	check_one_house()
	check_stepped()
	check_gentle()
	check_later()
	check_later_twice()
	check_later_freed()
	check_later_out_of_tree()
	check_later_light()
	time_standing()
	end_test(1 if failed else 0)

func cliff(at: Vector3) -> float:
	return 6.0 if at.x > 0.5 else 0.0

func check_cliff() -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	var yard := PlaneMesh.new()
	yard.size = Vector2.ONE * 14.0
	yard.subdivide_width = 27
	yard.subdivide_depth = 27
	icon.add_piece(made(yard), Transform3D.IDENTITY, StandardMaterial3D.new(), "Yard")
	Placement.drape(icon, icon.pieces, Callable(self, "cliff"), 0.0, true)
	var spots: Array[Vector3] = vertices_in_parent(icon, icon.pieces[0])
	var steepest: float = 0.0
	var span := Vector2(INF, -INF)
	for spot: Vector3 in spots:
		span = Vector2(minf(span.x, spot.y), maxf(span.y, spot.y))
		for other: Vector3 in spots:
			var apart: float = Vector2(spot.x - other.x, spot.z - other.z).length()
			if apart > 1.0 and apart < 1.5:
				steepest = maxf(steepest, absf(spot.y - other.y) / apart)
	check(steepest <= Placement.BEND_LIMIT * 1.1, "A cliff bends the model no steeper than its limit allows: %.2f" % steepest)
	check(span.y - span.x > 5.5, "The model still climbs from the foot of the cliff to its top: %.2f" % (span.y - span.x))

const SLAB := Vector3(14.0, 0.3, 14.0)
const HOUSE := Vector3(2.5, 2.0, 2.5)
const HOUSE_SIDE: float = 4.0

func steep(at: Vector3) -> float:
	return 0.5 * at.x + 0.15 * at.z

func too_steep(at: Vector3) -> float:
	return 1.5 * at.x

func gentle(at: Vector3) -> float:
	return 0.03 * at.x - 0.015 * at.z

func settlement(house_sides: PackedFloat32Array) -> PortalIcon:
	var tool := SurfaceTool.new()
	var slab := BoxMesh.new()
	slab.size = SLAB
	tool.append_from(slab, 0, Transform3D(Basis.IDENTITY, Vector3.UP * SLAB.y * 0.5))
	var house := BoxMesh.new()
	house.size = HOUSE
	for side: float in house_sides:
		tool.append_from(house, 0, Transform3D(Basis.IDENTITY, Vector3(side, SLAB.y + HOUSE.y * 0.5, side * 0.5)))
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.add_piece(GpuReadback.commit(tool), Transform3D.IDENTITY, StandardMaterial3D.new(), "Village")
	icon.rotation.y = PI * 0.5
	icon.position = Vector3(5.0, 1.0, -3.0)
	return icon

func drawn(icon: PortalIcon) -> PackedVector3Array:
	var found := PackedVector3Array()
	var body: MeshInstance3D = icon.pieces[0]
	for surface: int in range(body.mesh.get_surface_count()):
		var arrays: Array = body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index: int in SettlementHouses.corner_indices(arrays):
			found.append(icon.transform * (body.transform * vertices[index]))
	return found

func check_steep() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "steep"), 0.0, true)
	var corners: PackedVector3Array = drawn(icon)
	check(not corners.is_empty(), "Houses stand on the steep land")
	for side: float in [-HOUSE_SIDE, HOUSE_SIDE]:
		var middle: Vector3 = icon.transform * Vector3(side, 0.0, side * 0.5)
		var box := AABB()
		var count: int = 0
		for corner: Vector3 in corners:
			if absf(corner.x - middle.x) > HOUSE.x * 0.5 + 0.01 or absf(corner.z - middle.z) > HOUSE.z * 0.5 + 0.01:
				continue
			box = box.expand(corner) if count > 0 else AABB(corner, Vector3.ZERO)
			count += 1
		check(count >= 30, "The house at %.0f keeps its walls and roof: %d corners" % [side, count])
		check((box.size - HOUSE).length() < 0.01, "The house at %.0f is rigid and upright: %s" % [side, box.size])
		var lowest: float = steep(middle) - 0.5 * HOUSE.x * 0.5 - 0.15 * HOUSE.z * 0.5
		check(absf(box.position.y - lowest + Placement.DRAPE_SINK) < 0.01,
			"The house at %.0f stands on the lowest land under it: %.3f, land %.3f" % [side, box.position.y, lowest])
	for corner: Vector3 in corners:
		var in_model: Vector3 = icon.transform.affine_inverse() * corner
		var near: float = minf(absf(in_model.x - HOUSE_SIDE), absf(in_model.x + HOUSE_SIDE))
		check(near < HOUSE.x * 0.5 + 0.01, "No corner of the slab is left: %s" % in_model)
	Placement.drape(icon, icon.pieces, Callable(self, "steep"), 0.0, true)
	check(drawn(icon) == corners, "A second drape stands the houses from the model as built")
	Placement.drape(icon, icon.pieces, Callable(self, "gentle"), 0.0, true)
	check(drawn(icon).size() == 36 * 3, "On gentle land again the whole model is back")
	icon.free()

func mild(at: Vector3) -> float:
	return 0.2 * at.x

func check_levels() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	var body: MeshInstance3D = icon.pieces[0]
	var arrays: Array = GpuReadback.arrays(body.mesh, 0)
	var whole: PackedInt32Array = SettlementHouses.corner_indices(arrays)
	arrays[Mesh.ARRAY_INDEX] = whole
	var lighter := whole.slice(0, 18)
	lighter.append_array(whole.slice(36, 54))
	lighter.append_array(whole.slice(72, 90))
	var leveled := ArrayMesh.new()
	GpuReadback.add_surface(leveled, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {4.0: lighter})
	body.mesh = leveled
	var land: PackedFloat32Array = Placement.land_under(Placement.drape_extent(icon, icon.pieces), Callable(self, "mild"))
	check(Placement.span_of(land) > Placement.STEEP_SPAN and Placement.span_of(land) < 7.0, "The mild slope drops a few units: %.2f" % Placement.span_of(land))
	Placement.drape(icon, icon.pieces, Callable(self, "mild"), 0.0, true)
	check(drawn(icon).size() == 60, "On a mild slope both houses stand without their slab and undersides: %d corners" % drawn(icon).size())
	var held: Dictionary = GpuReadback.held_levels(body.mesh as ArrayMesh, 0)
	check(held.keys() == [4.0], "The standing houses keep their lighter level: %s" % [held.keys()])
	var kept: PackedInt32Array = held.get(4.0, PackedInt32Array())
	var stood: PackedVector3Array = GpuReadback.arrays(body.mesh, 0)[Mesh.ARRAY_VERTEX]
	var whole_at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var expected: PackedInt32Array = lighter.slice(18)
	var alike: bool = kept.size() == expected.size()
	for at: int in range(kept.size() if alike else 0):
		var first: int = at - at % 3
		alike = alike and (stood[kept[at]] - stood[kept[first]]).is_equal_approx(whole_at[expected[at]] - whole_at[expected[first]])
	check(alike, "The lighter level holds the houses alone: %d corners" % kept.size())
	Placement.drape(icon, icon.pieces, Callable(self, "mild"), 0.0, true, true)
	check(drawn(icon).size() == 36 * 3, "A town, joined by its paving, keeps its ground on the same slope")
	icon.free()

func check_too_steep() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "too_steep"), 0.0, true)
	var corners: PackedVector3Array = drawn(icon)
	check(corners.size() == 30 * 2, "No house is left out where the land is too steep: %d corners" % corners.size())
	for side: float in [-HOUSE_SIDE, HOUSE_SIDE]:
		var middle: Vector3 = icon.transform * Vector3(side, 0.0, side * 0.5)
		var box := AABB()
		var count: int = 0
		for corner: Vector3 in corners:
			if Vector2(corner.x - middle.x, corner.z - middle.z).length() > HOUSE.x:
				continue
			box = box.expand(corner) if count > 0 else AABB(corner, Vector3.ZERO)
			count += 1
		check((box.size - HOUSE).length() < 0.01, "The house at %.0f is neither bent nor shrunk where shrinking gains nothing: %s" % [side, box.size])
		var highest: float = too_steep(box.end)
		check(absf(box.position.y - highest + SettlementHouses.HIDES * HOUSE.y + Placement.DRAPE_SINK) < 0.01,
			"The house at %.0f shows over the high side of its land: %.3f" % [side, box.position.y])
	icon.free()
	check_squeezed()
	check_taken()
	check_composed()
	check_gate()

func beside(nodes: PackedVector3Array) -> PackedByteArray:
	var taken := PackedByteArray()
	for at: Vector3 in nodes:
		taken.append(1 if at.z > 0.5 else 0)
	return taken

func check_taken() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "gentle"), 0.0, true, false, Callable(self, "beside"))
	var corners: PackedVector3Array = drawn(icon)
	var box := AABB(corners[0], Vector3.ZERO)
	for corner: Vector3 in corners:
		box = box.expand(corner)
	check(corners.size() == 30 * 2 and box.end.z <= 0.5, "The village leaves the room a neighbour takes on gentle land: %d corners, %.2f" % [
		corners.size(), box.end.z])
	icon.free()

func made_of(boxes: Array[AABB]) -> ArrayMesh:
	var box := BoxMesh.new()
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var arrays: Array = []
	for each: AABB in boxes:
		box.size = each.size
		arrays = box.get_mesh_arrays()
		var first: int = vertices.size()
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			vertices.append(vertex + each.get_center())
		for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			indices.append(first + index)
	var whole: Array = []
	whole.resize(Mesh.ARRAY_MAX)
	whole[Mesh.ARRAY_VERTEX] = vertices
	whole[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, whole)
	return mesh

func composed() -> PortalIcon:
	var mesh: ArrayMesh = made_of([AABB(Vector3(-HOUSE_SIDE, 0.0, -2.0) - HOUSE * Vector3(0.5, 0.0, 0.5), HOUSE),
		AABB(Vector3(HOUSE_SIDE, 0.0, 2.0) - HOUSE * Vector3(0.5, 0.0, 0.5), HOUSE)])
	var vertices: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
	var each: int = floori(vertices.size() / 2.0)
	var held: Dictionary[int, AABB] = {}
	for index: int in range(vertices.size()):
		var id: int = 0 if index < each else 1
		var box: AABB = held.get(id, AABB(vertices[index], Vector3.ZERO))
		held[id] = box.expand(vertices[index])
	mesh.set_meta(SettlementHouses.BODIES, PackedInt32Array([0, 0, each, 1, each, each]))
	mesh.set_meta(SettlementHouses.BOXES, held)
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.add_piece(mesh, Transform3D.IDENTITY, StandardMaterial3D.new(), "Camp")
	var poured: MeshInstance3D = icon.add_piece(made_of([AABB(Vector3(-1.0, 0.0, -1.0), Vector3.ONE * 2.0)]),
		Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 4.0)), StandardMaterial3D.new(), "Camp")
	poured.set_meta(SettlementHouses.BODY, 2)
	return icon

func check_composed() -> void:
	var icon: PortalIcon = composed()
	var built: Mesh = icon.pieces[0].mesh
	var pose: Transform3D = icon.pieces[1].transform
	Placement.drape(icon, icon.pieces, Callable(self, "steep"), 0.0, true)
	var stood: PackedVector3Array = GpuReadback.arrays(icon.pieces[0].mesh, 0)[Mesh.ARRAY_VERTEX]
	var whole: PackedVector3Array = GpuReadback.arrays(built, 0)[Mesh.ARRAY_VERTEX]
	check(stood.size() == whole.size(), "A composed outside keeps every piece: %d of %d vertices" % [stood.size(), whole.size()])
	var half: int = floori(whole.size() / 2.0)
	for start: int in [0, half]:
		var moved := AABB(stood[start], Vector3.ZERO)
		for index: int in range(start, start + half):
			moved = moved.expand(stood[index])
		var size: float = moved.size.x / HOUSE.x
		check((moved.size - HOUSE * size).length() < 0.01 and size <= 1.001, "A piece of a composed outside is shrunk alike and not bent: %s" % moved.size)
	Placement.drape(icon, icon.pieces, Callable(self, "gentle"), 0.0, true)
	check(icon.pieces[1].transform.is_equal_approx(pose), "On gentle land again a poured house stands where it was poured")
	icon.free()

func hill(at: Vector3) -> float:
	return 0.6 * at.x + 0.25 * at.z

func row_icon(id: String, row: Dictionary) -> PortalIcon:
	var icon := PortalIcon.new()
	root.add_child(icon)
	CampOutside.stand(icon, {"id": id, "icon": row.get("icon", "")})
	return icon

func model_icon(path: String) -> PortalIcon:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.build_model(path, Grid.SIZE, Grid.SIZE)
	return icon

func vertex_count(icon: PortalIcon) -> int:
	var count: int = 0
	for piece: MeshInstance3D in icon.pieces:
		count += (GpuReadback.arrays(piece.mesh, 0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return count

func time_standing() -> void:
	var rows: Dictionary = TypedRead.dict_of(JsonFile.fixed(CampOutside.PATH))
	var icons: Dictionary[String, PortalIcon] = {}
	for id: String in rows:
		icons[id] = row_icon(id, TypedRead.dict(rows, id))
	for model: String in ["meshy-mapedits/Farmstead_Mannish", "meshy-mapedits/Village_Small_Cluster_Mannish", "meshy-mapedits/Ruined_Village_Mannish",
			"meshy-icons/Caras_Galadhon_City", "meshy-icons/Tent_Camp_Eregion"]:
		var path: String = "res://assets/props/%s.glb" % model
		if ResourceLoader.exists(path):
			icons[path] = model_icon(path)
	var heaviest: Dictionary[bool, String] = {}
	var most: Dictionary[bool, int] = {}
	for name: String in icons:
		var composed_of: bool = TypedRead.arr(TypedRead.dict(rows, name), "pieces").size() > 1
		if not composed_of and icons[name].pieces.size() != 1:
			continue
		var count: int = vertex_count(icons[name])
		if count > int(most.get(composed_of, 0)):
			most[composed_of] = count
			heaviest[composed_of] = name
	var worst: float = 0.0
	var worst_of: String = "none"
	for name: String in icons:
		var icon: PortalIcon = icons[name]
		var under: Rect2 = Placement.drape_extent(icon, icon.pieces)
		var count: Vector2i = Placement.bend_columns(under)
		var spot := SettlementHouses.Footprint.new(under, Placement.land_under(under, Callable(self, "hill")),
			beside(SettlementHouses.Footprint.nodes_of(under, 0, count.y)))
		var order: Dictionary[int, int] = {}
		var here: SettlementHouses = SettlementHouses.gathered(SettlementHouses.parts_of(icon.pieces), order)
		if TypedRead.arr(TypedRead.dict(rows, name), "pieces").size() <= 1:
			if icon.pieces.size() != 1:
				continue
			var split: SettlementHouses = SettlementHouses.of(icon.pieces[0].mesh, icon.pieces[0].transform)
			if split.houses < SettlementHouses.LEAST_HOUSES:
				continue
			here = split.seated_at(icon.pieces[0].transform)
		if here.judged.is_empty():
			continue
		var began: int = Time.get_ticks_usec()
		here.fitting(icon.transform, spot)
		var took: float = (Time.get_ticks_usec() - began) / 1000.0
		if took > worst:
			worst = took
			worst_of = name
	print("SETTLEMENT_COST worst fitting alone: %.2f ms, %s" % [worst, worst_of])
	for composed_of: bool in heaviest:
		var name: String = heaviest[composed_of]
		var icon: PortalIcon = icons[name]
		var began: int = Time.get_ticks_usec()
		if not composed_of:
			SettlementHouses.split_of(icon.pieces[0].mesh, icon.pieces[0].transform)
		var split_done: int = Time.get_ticks_usec()
		Placement.drape(icon, icon.pieces, Callable(self, "hill"), 0.0, true, false, Callable(self, "beside"))
		print("SETTLEMENT_COST heaviest %s %s, %d vertices: split %.2f ms, standing %.2f ms" % ["composed row" if composed_of else "one-body village",
			name, most[composed_of], (split_done - began) / 1000.0, (Time.get_ticks_usec() - split_done) / 1000.0])
	time_steps(icons)
	for name: String in icons:
		icons[name].free()

const GATE_ROWS: Array = [
	{"piece": "opening_gate_frame_timber", "at": [0.0, -6.25], "turn": 0.0, "size": [1.8, 1.2, 0.2]},
	{"piece": "m1121l_gate_field", "at": [0.578, -5.575], "turn": 270.0, "size": [1.15, 0.85, 0.13]},
	{"piece": "opening_gate_frame_timber", "at": [6.25, -2.65], "turn": 90.0, "size": [1.8, 1.2, 0.2]}]

func gate_land(at: Vector3) -> float:
	return 0.3 * at.x + 0.2 * at.z

func check_gate() -> void:
	var row: Dictionary = {"pieces": GATE_ROWS}
	check_gate_lifts("stood at once", CampOutside.outside_meshes("smoke:gate", row))
	var draft := OutsideDraft.new("smoke:gate-drafted", row)
	var frames: int = 0
	while not draft.step(Time.get_ticks_usec() + 4000) and frames < 5000:
		frames += 1
		OS.delay_msec(1)
	check(draft.stage == OutsideDraft.Stage.DONE, "The warmed gate is made: stage %d" % draft.stage)
	check_gate_lifts("warmed", CampOutside.outside_meshes("smoke:gate-drafted", row))

func check_gate_lifts(path: String, meshes: Array) -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	for mesh: Mesh in meshes:
		icon.add_piece(mesh, Transform3D.IDENTITY, StandardMaterial3D.new(), "Camp")
	Placement.drape(icon, icon.pieces, Callable(self, "gate_land"), 0.0, true)
	var gate := Vector2(INF, -INF)
	var apart := Vector2(INF, -INF)
	for at: int in range(meshes.size()):
		var mesh: Mesh = meshes[at]
		var built := PackedVector3Array()
		for surface: int in range(mesh.get_surface_count()):
			built.append_array(GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX])
		var stood: PackedVector3Array = GpuReadback.arrays(icon.pieces[at].mesh, 0)[Mesh.ARRAY_VERTEX]
		check(stood.size() == built.size(), "The %s gate keeps its vertices: %d of %d" % [path, stood.size(), built.size()])
		for index: int in range(mini(stood.size(), built.size())):
			var lift: float = (icon.pieces[at].transform * stood[index]).y - built[index].y
			if built[index].x < 3.0:
				gate = Vector2(minf(gate.x, lift), maxf(gate.y, lift))
			else:
				apart = Vector2(minf(apart.x, lift), maxf(apart.y, lift))
	check(gate.y - gate.x < 0.001, "Frame and leaf of the %s gate keep their heights on a slope: %.3f apart" % [path, gate.y - gate.x])
	check(apart.y - apart.x < 0.001 and apart.x - gate.y > 0.5, "Another row of the %s gate's outside is seated by itself: %.3f against %.3f" % [path, apart.x, gate.y])
	icon.free()

func check_stepped() -> void:
	for land: String in ["steep", "gentle"]:
		var at_once: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
		var stepped: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
		Placement.drape(at_once, at_once.pieces, Callable(self, land), 0.0, true, false, Callable(self, "beside"))
		var job := DrapeJob.new(stepped, stepped.pieces, Callable(self, land), 0.0, true, false, Callable(self, "beside"))
		var frames: int = 0
		while frames < 2000 and not job.step(0):
			frames += 1
			OS.delay_msec(1)
		check(frames > 3 and drawn(stepped) == drawn(at_once), "Laid over %d steps on a worker the %s village is the one laid at once" % [frames, land])
		at_once.free()
		stepped.free()

func later_root() -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	root.add_child(made)
	made.icon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	made.icon.reparent(made, false)
	return made

func later_job(made: LocalSpaceRoot) -> DrapeJob:
	return DrapeJob.new(made.icon, made.icon.pieces, Callable(self, "gentle"), 0.0, true)

func run_lay(made: LocalSpaceRoot) -> void:
	var frames: int = 0
	while made.lay != null and frames < 2000:
		made.lay_on()
		frames += 1
		OS.delay_msec(1)
	check(made.lay == null, "The later lay ends: %d frames" % frames)

func read_lay(made: LocalSpaceRoot) -> void:
	var frames: int = 0
	while made.lay != null and made.lay.task < 0 and frames < 2000:
		made.lay_on()
		frames += 1
	check(made.lay != null and made.lay.task >= 0, "The reading ends and the work runs")

func check_later() -> void:
	var made: LocalSpaceRoot = later_root()
	var job: DrapeJob = later_job(made)
	made.lay_later(job)
	check(not made.icon.visible, "An outside waiting for its land is hidden")
	var seen: Array[bool] = []
	made.once_laid(func() -> void: seen.append(made.icon.has_meta(Placement.DRAPED)))
	check(seen.is_empty(), "What waits for the land is not done before it")
	run_lay(made)
	check(seen == [true], "What waited is done once, after the land is applied: %s" % [seen])
	check(made.icon.visible, "The laid outside is shown")
	made.free()

func check_later_twice() -> void:
	var made: LocalSpaceRoot = later_root()
	var first: DrapeJob = later_job(made)
	made.lay_later(first)
	var done: Array[int] = []
	made.once_laid(func() -> void: done.append(1))
	read_lay(made)
	made.lay_later(later_job(made))
	made.once_laid(func() -> void: done.append(2))
	check(first.task < 0, "The first lay is let go")
	run_lay(made)
	check(done == [2], "Only what waits for the second lay is done: %s" % [done])
	check(made.icon.visible, "The outside laid again is shown")
	made.free()

func check_later_freed() -> void:
	var made: LocalSpaceRoot = later_root()
	var job: DrapeJob = later_job(made)
	made.lay_later(job)
	var done: Array[int] = []
	made.once_laid(func() -> void: done.append(1))
	read_lay(made)
	made.free()
	check(job.task < 0 and done.is_empty(), "A root freed midway lets its lay go and does nothing more: %s" % [done])

func check_later_out_of_tree() -> void:
	var made: LocalSpaceRoot = later_root()
	var job: DrapeJob = later_job(made)
	made.lay_later(job)
	read_lay(made)
	check(job.task >= 0, "The lay is out on a worker")
	root.remove_child(made)
	check(job.task < 0, "A root that leaves the tree lets its lay go before it is freed")
	made.free()

const NIGHT_HOUR: float = 23.0
const DAY_HOUR: float = 13.0

func pane_light(mesh: Mesh) -> float:
	var lights: PackedVector2Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_TEX_UV2]
	return lights[0].x

func check_later_light() -> void:
	var made := LocalSpaceRoot.new()
	root.add_child(made)
	made.icon = PortalIcon.new()
	made.add_child(made.icon)
	var rows := PackedFloat32Array()
	rows.resize(WindowLight.ROW)
	rows[WindowLight.LIT] = 1.0
	rows[WindowLight.REST] = 1.0
	var quad := QuadMesh.new()
	var pane: MeshInstance3D = made.icon.add_piece(WindowLight.relit(made_of([AABB(Vector3.ZERO, Vector3(quad.size.x, quad.size.y, 0.1))]), rows),
		Transform3D.IDENTITY, StandardMaterial3D.new(), "Glass")
	WindowLight.follow_night_on(pane, rows)
	var glass: WindowLight.PieceGlass = null
	for child: Node in pane.get_children():
		if child is WindowLight.PieceGlass:
			glass = child
	check(glass != null, "The pane follows the night")
	if glass == null:
		made.free()
		return
	for hour: float in [NIGHT_HOUR, DAY_HOUR]:
		made.lay_later(later_job(made))
		read_lay(made)
		check(glass.show_hour(hour, 6.0, 19.0), "The window turns at %.0f, between the reading and the applying" % hour)
		run_lay(made)
		var lit: float = 0.0 if hour == NIGHT_HOUR else 1.0
		check(is_equal_approx(pane_light(pane.mesh), lit), "The laid pane shows the light of %.0f: %.2f" % [hour, pane_light(pane.mesh)])
		var built: Mesh = pane.get_meta(Placement.DRAPED)
		check(is_equal_approx(pane_light(built), lit), "So does the mesh the next lay starts from: %.2f" % pane_light(built))
	made.free()

func time_steps(icons: Dictionary[String, PortalIcon]) -> void:
	for land: String in ["hill", "gentle"]:
		var worst := Vector2.ZERO
		var read_of := "none"
		var apply_of := "none"
		for name: String in icons:
			var here := Vector2(INF, INF)
			for turn: int in range(TIMING_TURNS):
				here = here.min(steps_of(icons[name], land))
			print("SETTLEMENT_COST steps on %s, %s: longest read %.2f ms, apply %.2f ms" % [land, name, here.x, here.y])
			if here.x > worst.x:
				worst.x = here.x
				read_of = name
			if here.y > worst.y:
				worst.y = here.y
				apply_of = name
		print("SETTLEMENT_COST on %s longest read step %.2f ms, %s; longest apply step %.2f ms, %s" % [land, worst.x, read_of, worst.y, apply_of])
		check(worst.x <= STEP_LIMIT_MS, "No read step on %s land takes over %.0f ms: %.2f ms, %s" % [land, STEP_LIMIT_MS, worst.x, read_of])
		check(worst.y <= STEP_LIMIT_MS, "No apply step on %s land takes over %.0f ms: %.2f ms, %s" % [land, STEP_LIMIT_MS, worst.y, apply_of])

func steps_of(icon: PortalIcon, land: String) -> Vector2:
	var job := DrapeJob.new(icon, icon.pieces, Callable(self, land), 0.0, true, false, Callable(self, "beside"))
	var found := Vector2(longest_step(job.read), 0.0)
	job.work()
	if job.waiting:
		found.x = maxf(found.x, longest_step(job.read_wanted))
		job.bend()
	var applying: int = Time.get_ticks_usec()
	job.apply()
	found.y = (Time.get_ticks_usec() - applying) / 1000.0
	return found

func longest_step(step: Callable) -> float:
	var longest: float = 0.0
	var done: bool = false
	while not done:
		var began: int = Time.get_ticks_usec()
		done = step.call(0)
		longest = maxf(longest, (Time.get_ticks_usec() - began) / 1000.0)
	return longest

func shelf(at: Vector3) -> float:
	return 4.0 * maxf(at.z - 0.5, 0.0)

func check_squeezed() -> void:
	var icon: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(icon, icon.pieces, Callable(self, "shelf"), 0.0, true)
	var corners: PackedVector3Array = drawn(icon)
	check(corners.size() == 30 * 2, "Both houses stand in the part of the room that holds them: %d corners" % corners.size())
	var box := AABB(corners[0], Vector3.ZERO)
	for corner: Vector3 in corners:
		box = box.expand(corner)
	var least: float = SettlementHouses.DOOR_OF_FIGURE * SettlementHouses.FIGURE_HEIGHT / (SettlementHouses.DOOR_OF_HOUSE * HOUSE.y)
	check(absf(box.size.y - HOUSE.y * least) < 0.01, "The village shrinks, both houses alike and upright on flat land: %s" % box.size)
	check(box.end.z <= 0.5, "The village moved off the steep land: %.2f" % box.end.z)
	icon.free()

func check_one_house() -> void:
	var limited: PortalIcon = settlement(PackedFloat32Array([HOUSE_SIDE]))
	Placement.drape(limited, limited.pieces, Callable(self, "steep"), 0.0, true)
	check(drawn(limited).size() == 36 * 2, "A model of one house keeps its ground on steep land")
	limited.free()

func check_gentle() -> void:
	var limited: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	var plain: PortalIcon = settlement(PackedFloat32Array([-HOUSE_SIDE, HOUSE_SIDE]))
	Placement.drape(limited, limited.pieces, Callable(self, "gentle"), 0.0, true)
	Placement.drape(plain, plain.pieces, Callable(self, "gentle"), 0.0)
	check(limited.pieces[0].mesh.surface_get_arrays(0) == plain.pieces[0].mesh.surface_get_arrays(0),
		"On gentle land a settlement bends as every draped model does")
	limited.free()
	plain.free()

func made(shape: PrimitiveMesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, shape.get_mesh_arrays())
	return mesh

func yard_gaps(icon: PortalIcon) -> Array:
	var count: int = 0
	var worst: float = 0.0
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) != "Yard":
			continue
		for v: Vector3 in vertices_in_parent(icon, piece):
			count += 1
			worst = maxf(worst, absf(v.y - ground(v)))
	return [count, worst]

func vertices_in_parent(icon: PortalIcon, piece: MeshInstance3D) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for surface: int in range(piece.mesh.get_surface_count()):
		for v: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			found.append(icon.transform * (piece.transform * v))
	return found
