extends RefCounted
const LapSpy_dwarven_galleries = preload("res://tools/lap_spy.gd")

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const FIRST := 4.18
const PITCH := 2.55
const LINTEL := 1.76
const DEPTH := 2.08
const BAY := 3.45
const MARGIN := 1.30


static func inhabited(words: String) -> bool:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:15")
	return WordLists.rx("dwarven_galleries.APARTMENTS").search(words) != null


static func build(ceiling: MeshInstance3D, room: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> void:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:19")
	if ceiling.mesh == null or not inhabited(RoomWords.description_of(catalogue, room.id)):
		LapSpy_dwarven_galleries.lap("dwarven_galleries:20")
		return
	LapSpy_dwarven_galleries.lap("dwarven_galleries:21")
	if not Ceiling.ribbed(plan) or TypedRead.flag(plan, "brackets_only") or (plan["hole"] as Rect2).has_area():
		LapSpy_dwarven_galleries.lap("dwarven_galleries:22")
		return
	LapSpy_dwarven_galleries.lap("dwarven_galleries:23")
	var dims := catalogue.layout.dims_of(room.id)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:24")
	for side: int in 4:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:25")
		if side < room.open_sides.size() and room.open_sides[side]:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:26")
			continue
		LapSpy_dwarven_galleries.lap("dwarven_galleries:27")
		var along := dims.y if side % 2 == 0 else dims.x
		LapSpy_dwarven_galleries.lap("dwarven_galleries:28")
		var deep := dims.x if side % 2 == 0 else dims.y
		LapSpy_dwarven_galleries.lap("dwarven_galleries:29")
		var mesh := gallery(plan, side, along, deep)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:30")
		if mesh == null:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:31")
			continue
		LapSpy_dwarven_galleries.lap("dwarven_galleries:32")
		var ends := Ceiling.side_ends(plan, side)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:33")
		var walk := MeshInstance3D.new()
		LapSpy_dwarven_galleries.lap("dwarven_galleries:34")
		walk.name = "ApartmentGallery%d" % side
		LapSpy_dwarven_galleries.lap("dwarven_galleries:35")
		walk.mesh = mesh
		LapSpy_dwarven_galleries.lap("dwarven_galleries:36")
		dress(walk)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:37")
		var tangent := (ends[1] - ends[0]) / Grid.SIZE
		LapSpy_dwarven_galleries.lap("dwarven_galleries:38")
		walk.transform = Transform3D(Basis(tangent / along, Vector3.UP, -ends[2] / deep), ends[0].lerp(ends[1], 0.5))
		LapSpy_dwarven_galleries.lap("dwarven_galleries:39")
		DrawReach.none(walk)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:40")
		ceiling.add_child(walk)


static func dress(walk: MeshInstance3D) -> void:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:44")
	walk.set_surface_override_material(0, Hall.stone())
	LapSpy_dwarven_galleries.lap("dwarven_galleries:45")
	if walk.mesh.get_surface_count() > 1:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:46")
		walk.set_surface_override_material(1, MaterialLibrary.standard(Color("d28b44"), 1.0, 0, 0.0, Color("ffac51"), 0.48))


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:50")
	var stone := SurfaceTool.new()
	LapSpy_dwarven_galleries.lap("dwarven_galleries:51")
	var panes := SurfaceTool.new()
	LapSpy_dwarven_galleries.lap("dwarven_galleries:52")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:53")
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:54")
	apartment(stone, panes, Vector3.ZERO, BAY, 1.0, true)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:55")
	var walk := MeshInstance3D.new()
	LapSpy_dwarven_galleries.lap("dwarven_galleries:56")
	walk.mesh = GpuReadback.made(stone)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:57")
	GpuReadback.made(panes, walk.mesh as ArrayMesh)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:58")
	dress(walk)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:59")
	return [{"piece": walk}]


static func stretches(plan: Dictionary, side: int) -> Array[Vector2]:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:63")
	var runs: Array[Vector2] = []
	LapSpy_dwarven_galleries.lap("dwarven_galleries:64")
	if plan["room_sides"][side] != Ceiling.WALL:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:65")
		return runs
	LapSpy_dwarven_galleries.lap("dwarven_galleries:66")
	var limit := Grid.SIZE * 0.5 - MARGIN
	LapSpy_dwarven_galleries.lap("dwarven_galleries:67")
	var left := -limit
	LapSpy_dwarven_galleries.lap("dwarven_galleries:68")
	var piers := Hall.piers(plan, side)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:69")
	piers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return TypedRead.num(a, "from") < TypedRead.num(b, "from"))
	LapSpy_dwarven_galleries.lap("dwarven_galleries:70")
	for pier: Dictionary in piers:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:71")
		var right := minf(limit, TypedRead.num(pier, "from") - 0.15)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:72")
		if right > left:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:73")
			runs.append(Vector2(left, right))
		LapSpy_dwarven_galleries.lap("dwarven_galleries:74")
		left = maxf(left, TypedRead.num(pier, "to") + 0.15)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:75")
	if left < limit:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:76")
		runs.append(Vector2(left, limit))
	LapSpy_dwarven_galleries.lap("dwarven_galleries:77")
	return runs


static func gallery(plan: Dictionary, side: int, along: float, deep: float) -> ArrayMesh:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:81")
	if deep * (MARGIN - 0.05) < DEPTH:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:82")
		return null
	LapSpy_dwarven_galleries.lap("dwarven_galleries:83")
	var ends := Ceiling.side_ends(plan, side)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:84")
	var stone := SurfaceTool.new()
	LapSpy_dwarven_galleries.lap("dwarven_galleries:85")
	var panes := SurfaceTool.new()
	LapSpy_dwarven_galleries.lap("dwarven_galleries:86")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:87")
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:88")
	var built := false
	LapSpy_dwarven_galleries.lap("dwarven_galleries:89")
	var lit := false
	LapSpy_dwarven_galleries.lap("dwarven_galleries:90")
	for span: Vector2 in stretches(plan, side):
		LapSpy_dwarven_galleries.lap("dwarven_galleries:91")
		var length := (span.y - span.x) * along
		LapSpy_dwarven_galleries.lap("dwarven_galleries:92")
		var count := roundi(length / BAY)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:93")
		if count < 1 or length < 2.7:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:94")
			continue
		LapSpy_dwarven_galleries.lap("dwarven_galleries:95")
		var width := length / count
		LapSpy_dwarven_galleries.lap("dwarven_galleries:96")
		var levels: Array[int] = []
		LapSpy_dwarven_galleries.lap("dwarven_galleries:97")
		for i: int in count:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:98")
			var start := span.x + width * i / along
			LapSpy_dwarven_galleries.lap("dwarven_galleries:99")
			levels.append(storeys(plan, ends, start, width / along, DEPTH / deep))
		LapSpy_dwarven_galleries.lap("dwarven_galleries:100")
		for i: int in count:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:101")
			var x := span.x * along + width * (i + 0.5)
			LapSpy_dwarven_galleries.lap("dwarven_galleries:102")
			for tier: int in levels[i]:
				LapSpy_dwarven_galleries.lap("dwarven_galleries:103")
				var at := Vector3(x, FIRST + PITCH * tier, 0.0)
				LapSpy_dwarven_galleries.lap("dwarven_galleries:104")
				var hand := 1.0 if (i + tier) % 2 == 0 else -1.0
				LapSpy_dwarven_galleries.lap("dwarven_galleries:105")
				var warm := (i * 3 + side + tier * 2) % 5 < 2
				LapSpy_dwarven_galleries.lap("dwarven_galleries:106")
				apartment(stone, panes, at, width, hand, warm)
				LapSpy_dwarven_galleries.lap("dwarven_galleries:107")
				for step: int in [-1, 1]:
					LapSpy_dwarven_galleries.lap("dwarven_galleries:108")
					var next := i + step
					LapSpy_dwarven_galleries.lap("dwarven_galleries:109")
					if next < 0 or next >= count or levels[next] <= tier:
						LapSpy_dwarven_galleries.lap("dwarven_galleries:110")
						end_rail(stone, at + Vector3.RIGHT * step * (width * 0.5 - 0.10))
				LapSpy_dwarven_galleries.lap("dwarven_galleries:111")
				lit = lit or warm
				LapSpy_dwarven_galleries.lap("dwarven_galleries:112")
				built = true
	LapSpy_dwarven_galleries.lap("dwarven_galleries:113")
	if not built:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:114")
		return null
	LapSpy_dwarven_galleries.lap("dwarven_galleries:115")
	var mesh := GpuReadback.made(stone)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:116")
	if lit:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:117")
		GpuReadback.made(panes, mesh)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:118")
	return mesh


static func storeys(plan: Dictionary, ends: Array[Vector3], start: float, width: float, depth: float) -> int:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:122")
	var top := INF
	LapSpy_dwarven_galleries.lap("dwarven_galleries:123")
	for station: float in [start, start + width]:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:124")
		var wall := ends[0].lerp(ends[1], 0.5 + station / Grid.SIZE)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:125")
		top = minf(top, Ceiling.course_height(plan, wall.z))
		LapSpy_dwarven_galleries.lap("dwarven_galleries:126")
		top = minf(top, Ceiling.course_height(plan, wall.z - ends[2].z * depth))
	LapSpy_dwarven_galleries.lap("dwarven_galleries:127")
	top -= Ceiling.RIB_RECESS + Ceiling.rib_depth(plan) + 0.05
	LapSpy_dwarven_galleries.lap("dwarven_galleries:128")
	return maxi(0, floori((top - FIRST - LINTEL) / PITCH) + 1)


static func end_rail(stone: SurfaceTool, at: Vector3) -> void:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:132")
	var reach := DEPTH - 0.305
	LapSpy_dwarven_galleries.lap("dwarven_galleries:133")
	Hall.block(stone, at + Vector3(0, 0.69, reach * 0.5), Vector3(0.20, 0.16, reach), 1.0)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:134")
	Hall.block(stone, at + Vector3(0, 0.305, reach * 0.54), Vector3(0.16, 0.61, 0.16), 0.76)


static func apartment(stone: SurfaceTool, panes: SurfaceTool, at: Vector3, width: float, hand: float, warm: bool) -> void:
	LapSpy_dwarven_galleries.lap("dwarven_galleries:138")
	Hall.block(stone, at + Vector3(0, -0.13, DEPTH / 2.0), Vector3(width, 0.26, DEPTH), 0.86)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:139")
	Hall.block(stone, at + Vector3(0, -0.32, 0.93), Vector3(width, 0.12, 1.86), 0.62)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:140")
	Hall.block(stone, at + Vector3(0, -0.51, 0.71), Vector3(0.52, 0.26, 1.42), 0.73)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:141")
	var rail := at + Vector3(0, 0, DEPTH - 0.16)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:142")
	Hall.block(stone, rail + Vector3.UP * 0.69, Vector3(width, 0.16, 0.29), 1.0)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:143")
	for offset: float in [-0.42, 0.0, 0.42]:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:144")
		Hall.block(stone, rail + Vector3(offset * width, 0.305, 0), Vector3(0.20, 0.61, 0.22), 0.76)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:145")
	var door := at + Vector3.RIGHT * hand * 0.35
	LapSpy_dwarven_galleries.lap("dwarven_galleries:146")
	Hall.block(stone, door + Vector3(0, 0.77, 0.045), Vector3(0.92, 1.54, 0.09), 0.18)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:147")
	for sign_x: float in [-1.0, 1.0]:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:148")
		Hall.block(stone, door + Vector3(sign_x * 0.56, 0.77, 0.21), Vector3(0.20, 1.54, 0.42), 0.95)
		LapSpy_dwarven_galleries.lap("dwarven_galleries:149")
		var shoulder := Transform3D(Basis(Vector3.BACK, PI * 0.25), door + Vector3(sign_x * 0.46, 1.54, 0.20))
		LapSpy_dwarven_galleries.lap("dwarven_galleries:150")
		stone.set_color(Color(0.82, 0.82, 0.82))
		LapSpy_dwarven_galleries.lap("dwarven_galleries:151")
		HouseKitCrown.append_box(stone, Vector3(0.29, 0.29, 0.40), shoulder)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:152")
	Hall.block(stone, door + Vector3(0, 1.65, 0.24), Vector3(1.54, 0.22, 0.48), 1.0)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:153")
	var window := at + Vector3(-hand * 0.86, 1.04, 0.0)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:154")
	Hall.block(stone, window + Vector3.BACK * 0.055, Vector3(0.56, 0.92, 0.11), 0.27)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:155")
	Hall.block(stone, window + Vector3(0, -0.53, 0.17), Vector3(0.70, 0.14, 0.34), 0.90)
	LapSpy_dwarven_galleries.lap("dwarven_galleries:156")
	if warm:
		LapSpy_dwarven_galleries.lap("dwarven_galleries:157")
		for offset: float in [-0.115, 0.115]:
			LapSpy_dwarven_galleries.lap("dwarven_galleries:158")
			Hall.block(panes, window + Vector3(offset, 0, 0.13), Vector3(0.15, 0.77, 0.04), 1.0)
