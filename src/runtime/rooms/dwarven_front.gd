extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const GateHead = preload("res://src/runtime/rooms/gate_head.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")
const NODE := "HallFront"
const PIER := 2.4
const COURSE := 0.8
const BLOCK := Grid.SIZE / 6.0
const OVER_ROOF := 0.08
const BED := 0.02
const PROUD := 0.05
const JOINT := 0.03
const SILL := 0.05
const ARCH_SHADE := 0.72
const LAP := 0.05

static func close(ceiling: MeshInstance3D, view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary) -> void:
	var painted := bool(plan.get("painted", false))
	if not painted and not bool(plan.get("dwarven", false)):
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(RoomCeiling.swatch(str(plan["family"])))
	var built := false
	var stair := HallStair.of(catalogue, view.id) if GradedHall.stepped(catalogue, view.id) else {}
	var over := 0.0
	for side: int in 4:
		var world_side := posmod(side - int(plan["turn"]), 4)
		var other := RoomCeiling.beside_one(catalogue, view.id, world_side)
		var open := not other.is_empty() and BakedRooms.look_sky(catalogue, other) == BakedRooms.OPEN
		if not stair.is_empty() and not open and not other.is_empty():
			built = step_back(tool, catalogue, overlay, view.id, other, plan, side) or built
		if not painted and not open:
			continue
		if open and not stair.is_empty():
			built = true
			var way := "%s:%s" % [other, Grid.SIDES[(world_side + 2) % 4]]
			beside_the_arch(tool, plan, side, stair, way, catalogue)
			var standing := stonework(catalogue, way)
			if standing > 0.0:
				over = maxf(over, standing + LAP - float(plan["edge"]) * float(plan["scale"]))
			continue
		if not inside_the_hall(view.id, catalogue, overlay, plan, side):
			built = true
			wall(tool, plan, side, painted)
			if painted and RoomCeiling.side_of(plan, side) == RoomCeiling.MOUTH and bool(plan.get("dwarven", false)):
				front(tool, side, float(plan["edge"]), crown(plan) + RoomCeiling.FACE_OVER)
	if not painted and not built:
		return
	if not RoomCeiling.broken_stone(plan):
		roof(tool, plan)
	var node := MeshInstance3D.new()
	node.name = NODE
	node.mesh = RoomCeiling.lifted(GpuReadback.made(tool), view.ground_facts.relief, int(plan["turn"]), float(plan["scale"]))
	node.material_override = RoomCeiling.material_for(view, plan)
	DrawReach.none(node)
	ceiling.add_child(node)
	if over > 0.0:
		HallStair.crest(ceiling, stair, float(plan["edge"]) * float(plan["scale"]), over)

static func beside_the_arch(tool: SurfaceTool, plan: Dictionary, side: int, stair: Dictionary, way: String,
		catalogue: MapCatalogue) -> void:
	var half := Grid.SIZE * 0.5
	var normal: Vector3 = RoomCeiling.NORMALS[side]
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	var centre := (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * Vector3(0.0, 0.0, HallStair.middle(stair))).dot(along)
	var arch := arch_of(catalogue, way)
	var top := (height(plan, 0.0, normal.z * half) if side % 2 == 1 else crown(plan)) + RoomCeiling.FACE_OVER
	var head := minf(arch.y / float(plan["scale"]), top)
	var gates := TypedRead.arr(plan, "gates")
	var uv := RoomCeiling.swatch(str(plan["family"]))
	var out := BED + half
	jambs(tool, gates, normal, out, centre, Vector2(arch.x, head), top, uv)
	var under := minf(top, float(plan["edge"]) + LAP)
	jambs(tool, gates, -normal, -out, centre, Vector2(arch.x, minf(head, under)), under, uv)

static func jambs(tool: SurfaceTool, gates: Array, facing: Vector3, out: float, centre: float, arch: Vector2, top: float,
		uv: Vector2) -> void:
	var half := Grid.SIZE * 0.5
	var rise := Vector2(-SILL, top)
	flat(tool, gates, facing, out, Vector2(-half - PROUD, centre - arch.x), rise, ARCH_SHADE, uv)
	flat(tool, gates, facing, out, Vector2(centre + arch.x, half + PROUD), rise, ARCH_SHADE, uv)
	if arch.y < top:
		flat(tool, gates, facing, out, Vector2(centre - arch.x, centre + arch.x), Vector2(arch.y, top), ARCH_SHADE, uv)

static func step_back(tool: SurfaceTool, catalogue: MapCatalogue, overlay: MapOverlay, id: String, other: String,
		plan: Dictionary, side: int) -> bool:
	var theirs := RoomCeiling.outline_of(catalogue, overlay, other)
	var climb := RoomCeiling.floor_of(catalogue, other) - RoomCeiling.floor_of(catalogue, id) \
		+ GradedHall.side_rise(catalogue, other, (side + 2) % 4) - GradedHall.side_rise(catalogue, id, side)
	var scale := float(plan["scale"])
	var top := ((float(theirs["edge"]) + float(theirs["rise"])) * MapLayout.room_scale(catalogue.layout, other) + climb) / scale \
		+ RoomCeiling.FACE_OVER
	if top <= crown(plan) + RoomCeiling.FACE_OVER:
		return false
	var half := Grid.SIZE * 0.5
	var normal: Vector3 = RoomCeiling.NORMALS[side]
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	var bed := normal * (half + BED)
	var uv := RoomCeiling.swatch(str(plan["family"]))
	for course: int in RoomCeiling.COURSES:
		var from := -half + Grid.SIZE * course / RoomCeiling.COURSES
		var to := -half + Grid.SIZE * (course + 1) / RoomCeiling.COURSES
		var first := bed + along * from
		var second := bed + along * to
		var low := height(plan, first.x, first.z) - LAP
		var high := height(plan, second.x, second.z) - LAP
		RoomCeiling.quad(tool, first + Vector3.UP * low, second + Vector3.UP * high, second + Vector3.UP * top,
			first + Vector3.UP * top, -normal, Color(ARCH_SHADE, ARCH_SHADE, ARCH_SHADE), uv)
	return true

static func stonework(catalogue: MapCatalogue, way: String) -> float:
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	var frame: Dictionary = TypedRead.dict(TypedRead.dict(seats as Dictionary, "frames"), way) if seats is Dictionary else {}
	var row := MouthFrame.row_of(TypedRead.text(frame, "model"))
	var scale := TypedRead.arr(frame, "scale")
	var bounds := TypedRead.dict(row, "bounds")
	if bounds.is_empty() or scale.size() != 3:
		return 0.0
	return (float(TypedRead.arr(bounds, "y")[1]) - TypedRead.num(TypedRead.dict(row, "opening"), "sill")) * float(scale[1])

static func arch_of(catalogue: MapCatalogue, way: String) -> Vector2:
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	var frame: Dictionary = TypedRead.dict(TypedRead.dict(seats as Dictionary, "frames"), way) if seats is Dictionary else {}
	var bare := TypedRead.arr(frame, "bare")
	if bare.size() == 2:
		return Vector2(float(bare[0]) * 0.5, float(bare[1]))
	var opening := TypedRead.dict(MouthFrame.row_of(TypedRead.text(frame, "model")), "opening")
	var scale := TypedRead.arr(frame, "scale")
	if opening.is_empty() or scale.size() != 3:
		return Vector2(PIER, INF)
	return Vector2(float(TypedRead.arr(opening, "x")[1]) * float(scale[0]), TypedRead.num(opening, "top") * float(scale[1]))

static func inside_the_hall(id: String, catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary, side: int) -> bool:
	if RoomCeiling.side_runs_on(plan, side):
		return true
	var other := RoomCeiling.beside_one(catalogue, id, posmod(side - int(plan["turn"]), 4))
	var hall := str(plan.get("hall_id", ""))
	return not hall.is_empty() and not other.is_empty() and str(RoomCeiling.hall_of(catalogue, overlay, other).get("id", "")) == hall

static func crown(plan: Dictionary) -> float:
	var half := Grid.SIZE * 0.5
	return maxf(height(plan, 0.0, 0.0), maxf(height(plan, 0.0, -half), height(plan, 0.0, half)))

static func height(plan: Dictionary, x: float, z: float) -> float:
	return RoomCeiling.dome_height(plan, x, z) if bool(plan.get("domed", false)) else RoomCeiling.vault_height(plan, z)

static func wall(tool: SurfaceTool, plan: Dictionary, side: int, courses_visible: bool) -> void:
	var half := Grid.SIZE * 0.5
	var normal: Vector3 = RoomCeiling.NORMALS[side]
	var edge := float(plan["edge"])
	var skirts: Array = plan.get("skirts", [])
	var skirt := float(skirts[posmod(side - int(plan["turn"]), 4)]) if not skirts.is_empty() else -1.0
	var bottom := (minf(skirt, edge) if skirt >= 0.0 else edge) - 0.05
	var top := crown(plan)
	if side % 2 == 1 and RoomCeiling.side_of(plan, side) != RoomCeiling.MOUTH:
		top = height(plan, 0.0, normal.z * half)
	if side % 2 == 0 and plan.get("hall", Rect2()).has_area():
		top = edge + float(plan["rise"])
	top += RoomCeiling.FACE_OVER
	var reach := half + PROUD
	var uv := RoomCeiling.swatch(str(plan["family"]))
	var gates := TypedRead.arr(plan, "gates")
	flat(tool, gates, normal, BED + half, Vector2(-reach, reach), Vector2(bottom, top), 0.55, uv)
	if not courses_visible:
		return
	var courses := maxi(1, roundi((top - bottom) / COURSE))
	var tall := (top - bottom) / courses
	for course: int in courses:
		var from := -half - (BLOCK * 0.5 if course % 2 == 1 else 0.0)
		var index := 0
		while from < half:
			var low := maxf(from, -half)
			var high := minf(from + BLOCK, half)
			from += BLOCK
			index += 1
			if high - low < 0.1:
				continue
			var shade := 0.84 + 0.18 * (RoomCeiling.lattice(side + 1, course, index) * 0.5 + 0.5)
			var across := Vector2(-reach if low < -half + 0.1 else low + JOINT, reach if high > half - 0.1 else high - JOINT)
			var rise := Vector2(bottom + tall * course + JOINT, bottom + tall * (course + 1) - JOINT)
			flat(tool, gates, normal, reach, across, rise, shade, uv)

static func flat(tool: SurfaceTool, gates: Array, normal: Vector3, out: float, across: Vector2, rise: Vector2, shade: float, uv: Vector2) -> void:
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	var bed := normal * out
	for panel: Array in GateHead.panels(gates, bed + along * across.x, bed + along * across.y, normal, rise.x, rise.y):
		var from: Vector3 = panel[0]
		var to: Vector3 = panel[1]
		var low: Vector3 = Vector3.UP * float(panel[2])
		var high: Vector3 = Vector3.UP * float(panel[3])
		RoomCeiling.quad(tool, from + low, to + low, to + high, from + high, normal, Color(shade, shade, shade), uv)

static func roof(tool: SurfaceTool, plan: Dictionary) -> void:
	var half := Grid.SIZE * 0.5
	var step := Grid.SIZE / RoomCeiling.COURSES
	var columns := RoomCeiling.COURSES if bool(plan.get("domed", false)) else 1
	var wide := Grid.SIZE / columns
	var hole: Rect2 = plan["hole"]
	var gaps: Array[Rect2] = []
	if hole.has_area():
		gaps.append(hole)
	var uv := RoomCeiling.swatch(str(plan["family"]))
	for course: int in RoomCeiling.COURSES:
		for column: int in columns:
			for piece: Rect2 in RoomCeiling.pieces_of(-half + wide * column, -half + wide * (column + 1),
					-half + step * course, -half + step * (course + 1), gaps):
				var corners: Array[Vector3] = []
				for at: Vector2 in [piece.position, Vector2(piece.end.x, piece.position.y), piece.end, Vector2(piece.position.x, piece.end.y)]:
					corners.append(Vector3(at.x, height(plan, at.x, at.y) + OVER_ROOF, at.y))
				RoomCeiling.quad(tool, corners[0], corners[1], corners[2], corners[3], Vector3.UP, Color(0.6, 0.6, 0.6), uv)

static func front(tool: SurfaceTool, side: int, edge: float, top: float) -> void:
	var half := Grid.SIZE * 0.5
	var normal: Vector3 = RoomCeiling.NORMALS[side]
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	var thick := normal.abs()
	var plane := normal * (half - 0.15)
	var head := edge - 0.6
	for hand: float in [-1.0, 1.0]:
		var centre := plane + along * hand * (half - PIER * 0.5)
		DwarvenHall.block(tool, centre + Vector3.UP * head * 0.5, along * PIER + thick * 0.9 + Vector3.UP * head, 0.68)
		DwarvenHall.support(tool, centre + normal * 0.45, head, DwarvenHall.SHAFT_WIDTH, 0.5, true, normal)
		for tier: int in 3:
			var reach := 1.4 - tier * 0.45
			var corbel := plane + along * hand * (half - PIER - reach * 0.5) + Vector3.UP * (head - 0.18 - tier * 0.36)
			DwarvenHall.block(tool, corbel, along * reach + thick * 0.9 + Vector3.UP * 0.36, 0.93 - tier * 0.08)
	DwarvenHall.block(tool, plane + Vector3.UP * (head + 0.35), along * Grid.SIZE + thick * 1.1 + Vector3.UP * 0.7, 0.85)
	DwarvenHall.block(tool, plane + Vector3.UP * (top - 0.15), along * Grid.SIZE + thick * 1.2 + Vector3.UP * 0.4, 1.0)
	for face: Vector3 in [normal, -normal]:
		DwarvenHall.lozenge(tool, plane + face * 0.55 + Vector3.UP * (head + 0.35), face, 0.45)
