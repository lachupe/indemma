extends RefCounted

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const FIRST := 4.18
const PITCH := 2.55
const LINTEL := 1.76
const DEPTH := 2.08
const BAY := 3.45
const MARGIN := 1.30


static func inhabited(words: String) -> bool:
	return WordLists.rx("dwarven_galleries.APARTMENTS").search(words) != null


static func build(ceiling: MeshInstance3D, room: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> void:
	if ceiling.mesh == null or not inhabited(RoomWords.description_of(catalogue, room.id)):
		return
	if not Ceiling.ribbed(plan) or TypedRead.flag(plan, "brackets_only") or (plan["hole"] as Rect2).has_area():
		return
	var dims := catalogue.layout.dims_of(room.id)
	for side: int in 4:
		if side < room.open_sides.size() and room.open_sides[side]:
			continue
		var along := dims.y if side % 2 == 0 else dims.x
		var deep := dims.x if side % 2 == 0 else dims.y
		var mesh := gallery(plan, side, along, deep)
		if mesh == null:
			continue
		var ends := Ceiling.side_ends(plan, side)
		var walk := MeshInstance3D.new()
		walk.name = "ApartmentGallery%d" % side
		walk.mesh = mesh
		dress(walk)
		var tangent := (ends[1] - ends[0]) / Grid.SIZE
		walk.transform = Transform3D(Basis(tangent / along, Vector3.UP, -ends[2] / deep), ends[0].lerp(ends[1], 0.5))
		DrawReach.none(walk)
		ceiling.add_child(walk)


static func dress(walk: MeshInstance3D) -> void:
	walk.set_surface_override_material(0, Hall.stone())
	if walk.mesh.get_surface_count() > 1:
		walk.set_surface_override_material(1, MaterialLibrary.standard(Color("d28b44"), 1.0, 0, 0.0, Color("ffac51"), 0.48))


static func warm_drawn() -> Array[Dictionary]:
	var stone := SurfaceTool.new()
	var panes := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	apartment(stone, panes, Vector3.ZERO, BAY, 1.0, true)
	var walk := MeshInstance3D.new()
	walk.mesh = GpuReadback.made(stone)
	GpuReadback.made(panes, walk.mesh as ArrayMesh)
	dress(walk)
	return [{"piece": walk}]


static func stretches(plan: Dictionary, side: int) -> Array[Vector2]:
	var runs: Array[Vector2] = []
	if plan["room_sides"][side] != Ceiling.WALL:
		return runs
	var limit := Grid.SIZE * 0.5 - MARGIN
	var left := -limit
	var piers := Hall.piers(plan, side)
	piers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return TypedRead.num(a, "from") < TypedRead.num(b, "from"))
	for pier: Dictionary in piers:
		var right := minf(limit, TypedRead.num(pier, "from") - 0.15)
		if right > left:
			runs.append(Vector2(left, right))
		left = maxf(left, TypedRead.num(pier, "to") + 0.15)
	if left < limit:
		runs.append(Vector2(left, limit))
	return runs


static func gallery(plan: Dictionary, side: int, along: float, deep: float) -> ArrayMesh:
	if deep * (MARGIN - 0.05) < DEPTH:
		return null
	var ends := Ceiling.side_ends(plan, side)
	var stone := SurfaceTool.new()
	var panes := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var built := false
	var lit := false
	for span: Vector2 in stretches(plan, side):
		var length := (span.y - span.x) * along
		var count := roundi(length / BAY)
		if count < 1 or length < 2.7:
			continue
		var width := length / count
		var levels: Array[int] = []
		for i: int in count:
			var start := span.x + width * i / along
			levels.append(storeys(plan, ends, start, width / along, DEPTH / deep))
		for i: int in count:
			var x := span.x * along + width * (i + 0.5)
			for tier: int in levels[i]:
				var at := Vector3(x, FIRST + PITCH * tier, 0.0)
				var hand := 1.0 if (i + tier) % 2 == 0 else -1.0
				var warm := (i * 3 + side + tier * 2) % 5 < 2
				apartment(stone, panes, at, width, hand, warm)
				for step: int in [-1, 1]:
					var next := i + step
					if next < 0 or next >= count or levels[next] <= tier:
						end_rail(stone, at + Vector3.RIGHT * step * (width * 0.5 - 0.10))
				lit = lit or warm
				built = true
	if not built:
		return null
	var mesh := GpuReadback.made(stone)
	if lit:
		GpuReadback.made(panes, mesh)
	return mesh


static func storeys(plan: Dictionary, ends: Array[Vector3], start: float, width: float, depth: float) -> int:
	var top := INF
	for station: float in [start, start + width]:
		var wall := ends[0].lerp(ends[1], 0.5 + station / Grid.SIZE)
		top = minf(top, Ceiling.course_height(plan, wall.z))
		top = minf(top, Ceiling.course_height(plan, wall.z - ends[2].z * depth))
	top -= Ceiling.RIB_RECESS + Ceiling.rib_depth(plan) + 0.05
	return maxi(0, floori((top - FIRST - LINTEL) / PITCH) + 1)


static func end_rail(stone: SurfaceTool, at: Vector3) -> void:
	var reach := DEPTH - 0.305
	Hall.block(stone, at + Vector3(0, 0.69, reach * 0.5), Vector3(0.20, 0.16, reach), 1.0)
	Hall.block(stone, at + Vector3(0, 0.305, reach * 0.54), Vector3(0.16, 0.61, 0.16), 0.76)


static func apartment(stone: SurfaceTool, panes: SurfaceTool, at: Vector3, width: float, hand: float, warm: bool) -> void:
	Hall.block(stone, at + Vector3(0, -0.13, DEPTH / 2.0), Vector3(width, 0.26, DEPTH), 0.86)
	Hall.block(stone, at + Vector3(0, -0.32, 0.93), Vector3(width, 0.12, 1.86), 0.62)
	Hall.block(stone, at + Vector3(0, -0.51, 0.71), Vector3(0.52, 0.26, 1.42), 0.73)
	var rail := at + Vector3(0, 0, DEPTH - 0.16)
	Hall.block(stone, rail + Vector3.UP * 0.69, Vector3(width, 0.16, 0.29), 1.0)
	for offset: float in [-0.42, 0.0, 0.42]:
		Hall.block(stone, rail + Vector3(offset * width, 0.305, 0), Vector3(0.20, 0.61, 0.22), 0.76)
	Hall.lozenge(stone, rail + Vector3(0, 0.305, 0.11), Vector3.BACK, 0.23)
	var door := at + Vector3.RIGHT * hand * 0.35
	Hall.block(stone, door + Vector3(0, 0.77, 0.045), Vector3(0.92, 1.54, 0.09), 0.18)
	for sign_x: float in [-1.0, 1.0]:
		Hall.block(stone, door + Vector3(sign_x * 0.56, 0.77, 0.21), Vector3(0.20, 1.54, 0.42), 0.95)
		var shoulder := Transform3D(Basis(Vector3.BACK, PI * 0.25), door + Vector3(sign_x * 0.46, 1.54, 0.20))
		stone.set_color(Color(0.82, 0.82, 0.82))
		HouseKitCrown.append_box(stone, Vector3(0.29, 0.29, 0.40), shoulder)
	Hall.block(stone, door + Vector3(0, 1.65, 0.24), Vector3(1.54, 0.22, 0.48), 1.0)
	var window := at + Vector3(-hand * 0.86, 1.04, 0.0)
	Hall.block(stone, window + Vector3.BACK * 0.055, Vector3(0.56, 0.92, 0.11), 0.27)
	Hall.block(stone, window + Vector3(0, -0.53, 0.17), Vector3(0.70, 0.14, 0.34), 0.90)
	if warm:
		for offset: float in [-0.115, 0.115]:
			Hall.block(panes, window + Vector3(offset, 0, 0.13), Vector3(0.15, 0.77, 0.04), 1.0)
