class_name HallPassage
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

const NODE := "HallPassage"
const GROUP := &"land_passage"
const CUT := "land_passage"
const ROW := "passage"
const NORTH := -12.0
const SOUTH := 3.96
const THROAT := 3.96
const THROAT_DEEP := 3.0
const DEEP := 10.0
const CUT_FROM := 0.3
const CUT_HIGH := 7.3
const ARCH_DEEP := 2.5
const SPRING := 5.8
const CROWN := 7.2
const THICK := 0.2
const BELOW := 0.3
const ARCS := 12
const OVERLAP := 0.04
const WALL_SHADE := 0.82
const VAULT_SHADE := 0.72
const DARK_SHADE := 0.02
const BAND := Vector2(0.9, 3.5)
const PANEL := 2.6
const PANEL_HIGH := 3.05
const BAND_PIECE := "mural_rune-band"
const TORCH := "torch"


static func hang(icon: PortalIcon, catalogue: MapCatalogue, overlay: MapOverlay, way: Dictionary) -> void:
	var old := icon.get_node_or_null(NODE)
	if old != null:
		icon.remove_child(old)
		old.queue_free()
	if not icon.has_meta(MouthFrame.FRAME_MODEL) or not TypedRead.flag(MouthFrame.row_of(str(icon.get_meta(MouthFrame.FRAME_MODEL))), ROW):
		return
	var beyond := catalogue.known_outgoing(TypedRead.text(way, "room"), TypedRead.text(way, "dir"))
	if beyond.is_empty():
		return
	var room := str(beyond[0])
	var stair := HallStair.of(catalogue, room)
	if stair.is_empty():
		return
	stair["off"] = 0.0
	var culture := BakedRooms.word(catalogue, room, "culture")
	var kit := KitStair.kit_for(str(BakedRooms.kit(catalogue, room)["kit"]), culture)
	var material: Material = DwarvenHall.stone()
	if KitStair.has_kit(kit):
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, room))
		var tint: Color = colours[0]
		material = RoomTone.kit_surface(KitStair.step_of(kit), 0, tint, float(colours[1]), overlay.region_of(catalogue, room))
	var passage := shell(stair, kit, material)
	passage.transform = seated(stair)
	icon.add_child(passage)
	light(passage, stair, culture)
	carve(passage, stair)
	if icon.faded:
		fade(passage, true, icon.look_in_way)


static func changed() -> void:
	LandHoles.version += 1


static func fade(passage: Node3D, on: bool, look: Callable) -> void:
	for child: Node in passage.get_children():
		var stone := child as GeometryInstance3D
		if stone != null:
			PieceSurfaces.fade(stone, PieceSurfaces.IN_WAY, on, look)
		elif child is Node3D:
			(child as Node3D).visible = not on


static func blocks(icon: Node3D, from: Vector3, to: Vector3) -> bool:
	var stone := icon.get_node_or_null(NODE + "/Rock") as MeshInstance3D
	if stone == null:
		return false
	var passage := stone.get_parent() as Node3D
	return SightCone.Model.blocks([stone], passage.transform * stone.mesh.get_aabb(), icon.global_transform, from, to)


static func top(stair: Dictionary) -> float:
	return float(stair["landings"].back()[2])


static func end(stair: Dictionary) -> float:
	return float(stair["landings"].back()[1])


static func seated(stair: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2.0),
		Vector3(-HallStair.middle(stair), -top(stair), MouthFrame.FRAME_FRONT + end(stair)))


static func sides(stair: Dictionary) -> Vector2:
	return Vector2(NORTH, SOUTH) + Vector2.ONE * HallStair.middle(stair)


static func throat(stair: Dictionary) -> Vector2:
	return Vector2(-THROAT, THROAT) + Vector2.ONE * HallStair.middle(stair)


static func stations(stair: Dictionary) -> PackedFloat32Array:
	var found := PackedFloat32Array([end(stair) - DEEP, end(stair) - THROAT_DEEP, end(stair) - CUT_FROM])
	for stretch: Array in stair["flights"] + stair["landings"]:
		for x: float in [float(stretch[0]), float(stretch[1])]:
			if x > found[0] and x < end(stair) - CUT_FROM and not found.has(x):
				found.append(x)
	found.sort()
	return found


static func drawn_flights(stair: Dictionary) -> Array:
	return stair["flights"].filter(func(flight: Array) -> bool: return float(flight[0]) >= end(stair) - DEEP)


static func arc(stair: Dictionary, z: float) -> float:
	var across := sides(stair)
	var from_middle := (z - (across.x + across.y) * 0.5) / ((across.y - across.x) * 0.5)
	return SPRING + (CROWN - SPRING) * sqrt(maxf(0.0, 1.0 - from_middle * from_middle))


static func arc_points(stair: Dictionary, within: Vector2) -> PackedFloat32Array:
	var across := sides(stair)
	var found := PackedFloat32Array([within.x])
	for step: int in range(1, ARCS):
		var z := (across.x + across.y - (across.y - across.x) * cos(PI * step / ARCS)) * 0.5
		if z > within.x and z < within.y:
			found.append(z)
	found.append(within.y)
	return found


static func sloped(tool: SurfaceTool, stair: Dictionary, run: Vector2, z: Vector2, heights: Vector2, shade: float) -> void:
	var low := HallStair.ramp(stair, run.x)
	var high := HallStair.ramp(stair, run.y)
	var centre := Vector3((run.x + run.y) * 0.5, (low + high + heights.x + heights.y) * 0.5, (z.x + z.y) * 0.5)
	tool.set_color(Color(shade, shade, shade))
	HouseKitCrown.append_box(tool, Vector3.ONE, Transform3D(Basis(Vector3(run.y - run.x, high - low, 0.0),
		Vector3.UP * (heights.y - heights.x), Vector3.BACK * (z.y - z.x)), centre))


static func vault(tool: SurfaceTool, stair: Dictionary, run: Vector2, within: Vector2) -> void:
	var points := arc_points(stair, within)
	var low := HallStair.ramp(stair, run.x)
	var high := HallStair.ramp(stair, run.y)
	for index: int in range(1, points.size()):
		var from := Vector3(0.0, arc(stair, points[index - 1]), points[index - 1])
		var to := Vector3(0.0, arc(stair, points[index]), points[index])
		var chord := to - from
		var out := Vector3(0.0, chord.z, -chord.y).normalized()
		var centre := (from + to + out * THICK) * 0.5 + Vector3((run.x + run.y) * 0.5, (low + high) * 0.5, 0.0)
		tool.set_color(Color(VAULT_SHADE, VAULT_SHADE, VAULT_SHADE))
		HouseKitCrown.append_box(tool, Vector3.ONE, Transform3D(Basis(Vector3(run.y - run.x, high - low, 0.0),
			out * THICK, chord + chord.normalized() * OVERLAP), centre))


static func rock(stair: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := sides(stair)
	var narrow := throat(stair)
	var step := end(stair) - THROAT_DEEP
	var cuts := stations(stair)
	for index: int in range(1, cuts.size()):
		var run := Vector2(cuts[index - 1], cuts[index])
		var within := narrow if run.x >= step else across
		sloped(tool, stair, run, Vector2(within.x - THICK, within.x), Vector2(-BELOW, arc(stair, within.x)), WALL_SHADE)
		sloped(tool, stair, run, Vector2(within.y, within.y + THICK), Vector2(-BELOW, arc(stair, within.y)), WALL_SHADE)
		sloped(tool, stair, run, within, Vector2(-BELOW, -HallStair.PAVING), VAULT_SHADE)
		vault(tool, stair, run, within)
	sloped(tool, stair, Vector2(step - THICK, step), Vector2(across.x, narrow.x), Vector2(-BELOW, CROWN), WALL_SHADE)
	var points := arc_points(stair, across)
	for index: int in range(1, points.size()):
		var high := maxf(arc(stair, points[index - 1]), arc(stair, points[index]))
		sloped(tool, stair, Vector2(cuts[0] - THICK, cuts[0]), Vector2(points[index - 1], points[index]), Vector2(-BELOW, high + THICK), DARK_SHADE)
	return GpuReadback.made(tool)


static func floor_stone(stair: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := end(stair) - THROAT_DEEP
	HallStair.pave(tool, stair, Vector2(end(stair) - DEEP, step), sides(stair))
	HallStair.pave(tool, stair, Vector2(step, end(stair)), throat(stair))
	return GpuReadback.made(tool)


static func part(named: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = named
	node.mesh = mesh
	node.material_override = material
	DrawReach.none(node)
	return node


static func shell(stair: Dictionary, kit: String, material: Material) -> Node3D:
	var passage := Node3D.new()
	passage.name = NODE
	passage.add_child(part("Rock", rock(stair), DwarvenHall.stone()))
	passage.add_child(part("Paving", floor_stone(stair),
		HouseKitCrown.shared_crown_material(TypedRead.text(stair, "material"), HallStair.TINT)))
	var steps := stair.duplicate()
	steps["flights"] = drawn_flights(stair)
	passage.add_child(HallStair.treads(kit, material, steps))
	var corners := PackedVector3Array()
	var narrow := throat(stair)
	for x: float in [end(stair) - ARCH_DEEP, end(stair) - CUT_FROM]:
		for z: float in [narrow.x, narrow.y]:
			corners.append(Vector3(x, top(stair) + CUT_HIGH, z))
	passage.set_meta(CUT, corners)
	passage.add_to_group(GROUP)
	passage.tree_entered.connect(changed)
	passage.tree_exiting.connect(changed)
	passage.visibility_changed.connect(changed)
	return passage


static func open_cuts(passages: Array[Node]) -> Dictionary:
	var rects: Array[Rect2] = []
	var ceilings := PackedFloat32Array()
	for node: Node in passages:
		var passage := node as Node3D
		if passage == null or not passage.is_visible_in_tree():
			continue
		var box := Rect2()
		var first := true
		var ceiling := 0.0
		var corners: PackedVector3Array = passage.get_meta(CUT)
		for corner: Vector3 in corners:
			var at := passage.global_transform * corner
			box = Rect2(Vector2(at.x, at.z), Vector2.ZERO) if first else box.expand(Vector2(at.x, at.z))
			ceiling = at.y
			first = false
		rects.append(box)
		ceilings.append(ceiling)
	return {"rects": rects, "ceilings": ceilings}


static func walls(stair: Dictionary) -> Array[Dictionary]:
	var across := sides(stair)
	return [{"z": across.x, "normal": Vector3.BACK, "run": Vector2(end(stair) - DEEP, end(stair) - THROAT_DEEP)},
		{"z": across.y, "normal": Vector3.FORWARD, "run": Vector2(end(stair) - DEEP, end(stair) - CUT_FROM)}]


static func torch_stations(stair: Dictionary, each: int) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for x: float in PropArrangement.along_side(each, false, false):
		if x > end(stair) - DEEP and x < end(stair) - CUT_FROM:
			found.append(x)
	return found


static func light(passage: Node3D, stair: Dictionary, culture: String) -> void:
	var spec := PropNames.kind_row(TORCH)
	var appearance := PropLooks.culture_appearance(spec, TORCH, culture)
	for wall: Dictionary in walls(stair):
		var normal: Vector3 = wall["normal"]
		for x: float in torch_stations(stair, int(TypedRead.dict(spec, "arranged")["each"])):
			if x < (wall["run"] as Vector2).y:
				MapProps.place(passage, spec, appearance, {"position": Vector3(x, HallStair.ramp(stair, x), float(wall["z"])) + normal * PropPlan.WALL_INSET,
					"yaw": PropPlan.facing(-normal), "exact": true, "hung": true}, null)


static func carve(passage: Node3D, stair: Dictionary) -> void:
	for wall: Dictionary in walls(stair):
		var normal: Vector3 = wall["normal"]
		var run: Vector2 = wall["run"]
		var panels := ceili((run.y - run.x) / PANEL)
		var wide := (run.y - run.x) / panels
		for index: int in panels:
			var x := run.x + wide * (index + 0.5)
			var rise := (HallStair.ramp(stair, x + wide * 0.5) - HallStair.ramp(stair, x - wide * 0.5)) / wide
			var holder := Node3D.new()
			holder.name = "Band"
			holder.transform = Transform3D(Basis(Vector3(1.0, rise, 0.0), Vector3.UP, Vector3.BACK),
				Vector3(x, HallStair.ramp(stair, x), float(wall["z"]) + normal.z * PropWallArt.FRESCO_OFF_WALL))
			passage.add_child(holder)
			var turned := Node3D.new()
			holder.add_child(turned)
			MapProps.place(turned, {"place": "wall", "pieces": [{"piece": BAND_PIECE, "height": PANEL_HIGH}]}, "",
				{"position": Vector3.ZERO, "yaw": PropPlan.facing(-normal), "exact": true, "hung": true}, null)
			PropWallArt.lay_art(turned, {"drawn": 1.0, "foot": BAND.x, "top": BAND.y, "width": wide})
