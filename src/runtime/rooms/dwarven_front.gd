extends RefCounted
const LapSpy_dwarven_front = preload("res://tools/lap_spy.gd")

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const NODE := "HallFront"
const PIER := 2.4
const COURSE := 0.8
const BLOCK := Grid.SIZE / 6.0
const OVER_ROOF := 0.08
const BED := 0.02
const PROUD := 0.05
const JOINT := 0.03

static func close(ceiling: MeshInstance3D, view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary) -> void:
	LapSpy_dwarven_front.lap("dwarven_front:15")
	var painted := bool(plan.get("painted", false))
	LapSpy_dwarven_front.lap("dwarven_front:16")
	if not painted and not bool(plan.get("dwarven", false)):
		LapSpy_dwarven_front.lap("dwarven_front:17")
		return
	LapSpy_dwarven_front.lap("dwarven_front:18")
	var tool := SurfaceTool.new()
	LapSpy_dwarven_front.lap("dwarven_front:19")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_front.lap("dwarven_front:20")
	tool.set_uv(RoomCeiling.swatch(str(plan["family"])))
	LapSpy_dwarven_front.lap("dwarven_front:21")
	var built := false
	LapSpy_dwarven_front.lap("dwarven_front:22")
	for side: int in 4:
		LapSpy_dwarven_front.lap("dwarven_front:23")
		if not painted:
			LapSpy_dwarven_front.lap("dwarven_front:24")
			var world_side := posmod(side - int(plan["turn"]), 4)
			LapSpy_dwarven_front.lap("dwarven_front:25")
			var other := RoomCeiling.beside_one(catalogue, view.id, world_side)
			LapSpy_dwarven_front.lap("dwarven_front:26")
			if other.is_empty() or BakedRooms.look_sky(catalogue, other) != BakedRooms.OPEN:
				LapSpy_dwarven_front.lap("dwarven_front:27")
				continue
		LapSpy_dwarven_front.lap("dwarven_front:28")
		if not inside_the_hall(view.id, catalogue, overlay, plan, side):
			LapSpy_dwarven_front.lap("dwarven_front:29")
			built = true
			LapSpy_dwarven_front.lap("dwarven_front:30")
			wall(tool, plan, side, painted)
			LapSpy_dwarven_front.lap("dwarven_front:31")
			if painted and RoomCeiling.side_of(plan, side) == RoomCeiling.MOUTH and bool(plan.get("dwarven", false)):
				LapSpy_dwarven_front.lap("dwarven_front:32")
				front(tool, side, float(plan["edge"]), crown(plan) + RoomCeiling.FACE_OVER)
	LapSpy_dwarven_front.lap("dwarven_front:33")
	if not painted and not built:
		LapSpy_dwarven_front.lap("dwarven_front:34")
		return
	LapSpy_dwarven_front.lap("dwarven_front:35")
	if not RoomCeiling.broken_stone(plan):
		LapSpy_dwarven_front.lap("dwarven_front:36")
		roof(tool, plan)
	LapSpy_dwarven_front.lap("dwarven_front:37")
	var node := MeshInstance3D.new()
	LapSpy_dwarven_front.lap("dwarven_front:38")
	node.name = NODE
	LapSpy_dwarven_front.lap("dwarven_front:39")
	node.mesh = RoomCeiling.lifted(GpuReadback.made(tool), view.ground_facts.relief, int(plan["turn"]), float(plan["scale"]))
	LapSpy_dwarven_front.lap("dwarven_front:40")
	node.material_override = RoomCeiling.material_for(view, plan)
	LapSpy_dwarven_front.lap("dwarven_front:41")
	DrawReach.none(node)
	LapSpy_dwarven_front.lap("dwarven_front:42")
	ceiling.add_child(node)

static func inside_the_hall(id: String, catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary, side: int) -> bool:
	LapSpy_dwarven_front.lap("dwarven_front:45")
	if RoomCeiling.side_runs_on(plan, side):
		LapSpy_dwarven_front.lap("dwarven_front:46")
		return true
	LapSpy_dwarven_front.lap("dwarven_front:47")
	var other := RoomCeiling.beside_one(catalogue, id, posmod(side - int(plan["turn"]), 4))
	LapSpy_dwarven_front.lap("dwarven_front:48")
	var hall := str(plan.get("hall_id", ""))
	LapSpy_dwarven_front.lap("dwarven_front:49")
	return not hall.is_empty() and not other.is_empty() and str(RoomCeiling.hall_of(catalogue, overlay, other).get("id", "")) == hall

static func crown(plan: Dictionary) -> float:
	LapSpy_dwarven_front.lap("dwarven_front:52")
	var half := Grid.SIZE * 0.5
	LapSpy_dwarven_front.lap("dwarven_front:53")
	return maxf(height(plan, 0.0, 0.0), maxf(height(plan, 0.0, -half), height(plan, 0.0, half)))

static func height(plan: Dictionary, x: float, z: float) -> float:
	LapSpy_dwarven_front.lap("dwarven_front:56")
	return RoomCeiling.dome_height(plan, x, z) if bool(plan.get("domed", false)) else RoomCeiling.vault_height(plan, z)

static func wall(tool: SurfaceTool, plan: Dictionary, side: int, courses_visible: bool) -> void:
	LapSpy_dwarven_front.lap("dwarven_front:59")
	var half := Grid.SIZE * 0.5
	LapSpy_dwarven_front.lap("dwarven_front:60")
	var normal: Vector3 = RoomCeiling.NORMALS[side]
	LapSpy_dwarven_front.lap("dwarven_front:61")
	var edge := float(plan["edge"])
	LapSpy_dwarven_front.lap("dwarven_front:62")
	var skirts: Array = plan.get("skirts", [])
	LapSpy_dwarven_front.lap("dwarven_front:63")
	var skirt := float(skirts[posmod(side - int(plan["turn"]), 4)]) if not skirts.is_empty() else -1.0
	LapSpy_dwarven_front.lap("dwarven_front:64")
	var bottom := (minf(skirt, edge) if skirt >= 0.0 else edge) - 0.05
	LapSpy_dwarven_front.lap("dwarven_front:65")
	var top := crown(plan)
	LapSpy_dwarven_front.lap("dwarven_front:66")
	if side % 2 == 1 and RoomCeiling.side_of(plan, side) != RoomCeiling.MOUTH:
		LapSpy_dwarven_front.lap("dwarven_front:67")
		top = height(plan, 0.0, normal.z * half)
	LapSpy_dwarven_front.lap("dwarven_front:68")
	if side % 2 == 0 and plan.get("hall", Rect2()).has_area():
		LapSpy_dwarven_front.lap("dwarven_front:69")
		top = edge + float(plan["rise"])
	LapSpy_dwarven_front.lap("dwarven_front:70")
	top += RoomCeiling.FACE_OVER
	LapSpy_dwarven_front.lap("dwarven_front:71")
	var reach := half + PROUD
	LapSpy_dwarven_front.lap("dwarven_front:72")
	var uv := RoomCeiling.swatch(str(plan["family"]))
	LapSpy_dwarven_front.lap("dwarven_front:73")
	flat(tool, normal, BED + half, Vector2(-reach, reach), Vector2(bottom, top), 0.55, uv)
	LapSpy_dwarven_front.lap("dwarven_front:74")
	if not courses_visible:
		LapSpy_dwarven_front.lap("dwarven_front:75")
		return
	LapSpy_dwarven_front.lap("dwarven_front:76")
	var courses := maxi(1, roundi((top - bottom) / COURSE))
	LapSpy_dwarven_front.lap("dwarven_front:77")
	var tall := (top - bottom) / courses
	LapSpy_dwarven_front.lap("dwarven_front:78")
	for course: int in courses:
		LapSpy_dwarven_front.lap("dwarven_front:79")
		var from := -half - (BLOCK * 0.5 if course % 2 == 1 else 0.0)
		LapSpy_dwarven_front.lap("dwarven_front:80")
		var index := 0
		LapSpy_dwarven_front.lap("dwarven_front:81")
		while from < half:
			LapSpy_dwarven_front.lap("dwarven_front:82")
			var low := maxf(from, -half)
			LapSpy_dwarven_front.lap("dwarven_front:83")
			var high := minf(from + BLOCK, half)
			LapSpy_dwarven_front.lap("dwarven_front:84")
			from += BLOCK
			LapSpy_dwarven_front.lap("dwarven_front:85")
			index += 1
			LapSpy_dwarven_front.lap("dwarven_front:86")
			if high - low < 0.1:
				LapSpy_dwarven_front.lap("dwarven_front:87")
				continue
			LapSpy_dwarven_front.lap("dwarven_front:88")
			var shade := 0.84 + 0.18 * (RoomCeiling.lattice(side + 1, course, index) * 0.5 + 0.5)
			LapSpy_dwarven_front.lap("dwarven_front:89")
			var across := Vector2(-reach if low < -half + 0.1 else low + JOINT, reach if high > half - 0.1 else high - JOINT)
			LapSpy_dwarven_front.lap("dwarven_front:90")
			var rise := Vector2(bottom + tall * course + JOINT, bottom + tall * (course + 1) - JOINT)
			LapSpy_dwarven_front.lap("dwarven_front:91")
			flat(tool, normal, reach, across, rise, shade, uv)

static func flat(tool: SurfaceTool, normal: Vector3, out: float, across: Vector2, rise: Vector2, shade: float, uv: Vector2) -> void:
	LapSpy_dwarven_front.lap("dwarven_front:94")
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	LapSpy_dwarven_front.lap("dwarven_front:95")
	var bed := normal * out
	LapSpy_dwarven_front.lap("dwarven_front:96")
	RoomCeiling.quad(tool, bed + along * across.x + Vector3.UP * rise.x, bed + along * across.y + Vector3.UP * rise.x,
		bed + along * across.y + Vector3.UP * rise.y, bed + along * across.x + Vector3.UP * rise.y, normal, Color(shade, shade, shade), uv)

static func roof(tool: SurfaceTool, plan: Dictionary) -> void:
	LapSpy_dwarven_front.lap("dwarven_front:100")
	var half := Grid.SIZE * 0.5
	LapSpy_dwarven_front.lap("dwarven_front:101")
	var step := Grid.SIZE / RoomCeiling.COURSES
	LapSpy_dwarven_front.lap("dwarven_front:102")
	var columns := RoomCeiling.COURSES if bool(plan.get("domed", false)) else 1
	LapSpy_dwarven_front.lap("dwarven_front:103")
	var wide := Grid.SIZE / columns
	LapSpy_dwarven_front.lap("dwarven_front:104")
	var hole: Rect2 = plan["hole"]
	LapSpy_dwarven_front.lap("dwarven_front:105")
	var gaps: Array[Rect2] = []
	LapSpy_dwarven_front.lap("dwarven_front:106")
	if hole.has_area():
		LapSpy_dwarven_front.lap("dwarven_front:107")
		gaps.append(hole)
	LapSpy_dwarven_front.lap("dwarven_front:108")
	var uv := RoomCeiling.swatch(str(plan["family"]))
	LapSpy_dwarven_front.lap("dwarven_front:109")
	for course: int in RoomCeiling.COURSES:
		LapSpy_dwarven_front.lap("dwarven_front:110")
		for column: int in columns:
			LapSpy_dwarven_front.lap("dwarven_front:111")
			for piece: Rect2 in RoomCeiling.pieces_of(-half + wide * column, -half + wide * (column + 1),
					-half + step * course, -half + step * (course + 1), gaps):
				LapSpy_dwarven_front.lap("dwarven_front:113")
				var corners: Array[Vector3] = []
				LapSpy_dwarven_front.lap("dwarven_front:114")
				for at: Vector2 in [piece.position, Vector2(piece.end.x, piece.position.y), piece.end, Vector2(piece.position.x, piece.end.y)]:
					LapSpy_dwarven_front.lap("dwarven_front:115")
					corners.append(Vector3(at.x, height(plan, at.x, at.y) + OVER_ROOF, at.y))
				LapSpy_dwarven_front.lap("dwarven_front:116")
				RoomCeiling.quad(tool, corners[0], corners[1], corners[2], corners[3], Vector3.UP, Color(0.6, 0.6, 0.6), uv)

static func front(tool: SurfaceTool, side: int, edge: float, top: float) -> void:
	LapSpy_dwarven_front.lap("dwarven_front:119")
	var half := Grid.SIZE * 0.5
	LapSpy_dwarven_front.lap("dwarven_front:120")
	var normal: Vector3 = RoomCeiling.NORMALS[side]
	LapSpy_dwarven_front.lap("dwarven_front:121")
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	LapSpy_dwarven_front.lap("dwarven_front:122")
	var thick := normal.abs()
	LapSpy_dwarven_front.lap("dwarven_front:123")
	var plane := normal * (half - 0.15)
	LapSpy_dwarven_front.lap("dwarven_front:124")
	var head := edge - 0.6
	LapSpy_dwarven_front.lap("dwarven_front:125")
	for hand: float in [-1.0, 1.0]:
		LapSpy_dwarven_front.lap("dwarven_front:126")
		var centre := plane + along * hand * (half - PIER * 0.5)
		LapSpy_dwarven_front.lap("dwarven_front:127")
		DwarvenHall.block(tool, centre + Vector3.UP * head * 0.5, along * PIER + thick * 0.9 + Vector3.UP * head, 0.68)
		LapSpy_dwarven_front.lap("dwarven_front:128")
		DwarvenHall.support(tool, centre + normal * 0.45, head, DwarvenHall.SHAFT_WIDTH, 0.5, true, normal)
		LapSpy_dwarven_front.lap("dwarven_front:129")
		for tier: int in 3:
			LapSpy_dwarven_front.lap("dwarven_front:130")
			var reach := 1.4 - tier * 0.45
			LapSpy_dwarven_front.lap("dwarven_front:131")
			var corbel := plane + along * hand * (half - PIER - reach * 0.5) + Vector3.UP * (head - 0.18 - tier * 0.36)
			LapSpy_dwarven_front.lap("dwarven_front:132")
			DwarvenHall.block(tool, corbel, along * reach + thick * 0.9 + Vector3.UP * 0.36, 0.93 - tier * 0.08)
	LapSpy_dwarven_front.lap("dwarven_front:133")
	DwarvenHall.block(tool, plane + Vector3.UP * (head + 0.35), along * Grid.SIZE + thick * 1.1 + Vector3.UP * 0.7, 0.85)
	LapSpy_dwarven_front.lap("dwarven_front:134")
	DwarvenHall.block(tool, plane + Vector3.UP * (top - 0.15), along * Grid.SIZE + thick * 1.2 + Vector3.UP * 0.4, 1.0)
	LapSpy_dwarven_front.lap("dwarven_front:135")
	for face: Vector3 in [normal, -normal]:
		LapSpy_dwarven_front.lap("dwarven_front:136")
		DwarvenHall.lozenge(tool, plane + face * 0.55 + Vector3.UP * (head + 0.35), face, 0.45)
