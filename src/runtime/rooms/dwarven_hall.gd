extends RefCounted
const LapSpy_dwarven_hall = preload("res://tools/lap_spy.gd")

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")
const WALLS := ["wall", "wall-half", "wall-half-column", "wall-course", "wall-half-course"]
const STATIONS: Array[float] = [-4.0, 4.0]
const PIER_FACE := Grid.SIZE * 0.5 - 1.18
const PILASTER_WIDTH := 1.05
const SHAFT_WIDTH := 1.74
const CORE := 0.82
const RETURN_DEPTH := 0.26
const PANEL_DEPTH := 0.5
const COLUMN_DEPTH := 0.8
enum Finish { STONE, MARBLE, THREADED, OBSIDIAN }


class Column extends MeshInstance3D:
	var finish: int


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_dwarven_hall.lap("dwarven_hall:22")
	var drawn: Array[Dictionary] = []
	LapSpy_dwarven_hall.lap("dwarven_hall:23")
	for finish: int in Finish.values():
		LapSpy_dwarven_hall.lap("dwarven_hall:24")
		var shaft := MeshInstance3D.new()
		LapSpy_dwarven_hall.lap("dwarven_hall:25")
		shaft.mesh = column(RoomCeiling.standard_edge(), finish)
		LapSpy_dwarven_hall.lap("dwarven_hall:26")
		drawn.append({"piece": shaft})
	LapSpy_dwarven_hall.lap("dwarven_hall:27")
	return drawn


static func selected(catalogue: MapCatalogue, id: String, kit: Dictionary) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:31")
	if catalogue == null or catalogue.layout == null:
		LapSpy_dwarven_hall.lap("dwarven_hall:32")
		return false
	LapSpy_dwarven_hall.lap("dwarven_hall:33")
	var space := str(catalogue.layout.space_of(id))
	LapSpy_dwarven_hall.lap("dwarven_hall:34")
	if space in TypedRead.arr(kit, "fitted_halls"):
		LapSpy_dwarven_hall.lap("dwarven_hall:35")
		return true
	LapSpy_dwarven_hall.lap("dwarven_hall:36")
	var rooms := TypedRead.dict(kit, "fitted_rooms")
	LapSpy_dwarven_hall.lap("dwarven_hall:37")
	if not rooms.has(space):
		LapSpy_dwarven_hall.lap("dwarven_hall:38")
		return false
	LapSpy_dwarven_hall.lap("dwarven_hall:39")
	var keys := RoomKey.every_key(catalogue, id)
	LapSpy_dwarven_hall.lap("dwarven_hall:40")
	for key: String in TypedRead.arr(rooms, space):
		LapSpy_dwarven_hall.lap("dwarven_hall:41")
		if key in keys:
			LapSpy_dwarven_hall.lap("dwarven_hall:42")
			return true
	LapSpy_dwarven_hall.lap("dwarven_hall:43")
	return false


static func fitted_edge(catalogue: MapCatalogue, rooms: PackedStringArray) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:47")
	var kit := WallKits.row("dwarven")
	LapSpy_dwarven_hall.lap("dwarven_hall:48")
	for id: String in rooms:
		LapSpy_dwarven_hall.lap("dwarven_hall:49")
		if not selected(catalogue, id, kit):
			LapSpy_dwarven_hall.lap("dwarven_hall:50")
			return false
	LapSpy_dwarven_hall.lap("dwarven_hall:51")
	return not rooms.is_empty()


static func fitted(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:55")
	return room != null and room.masonry == "worked" and room.wall_kit in ["dwarven", "dwarven_ruined", "dwarven_hall", "dwarven_hall_ruined"] \
			and selected(catalogue, room.id, WallKits.row("dwarven"))


static func panel_kind(path: String) -> String:
	LapSpy_dwarven_hall.lap("dwarven_hall:60")
	if path.get_base_dir() != "res://assets/wallkits/dwarven":
		LapSpy_dwarven_hall.lap("dwarven_hall:61")
		return ""
	LapSpy_dwarven_hall.lap("dwarven_hall:62")
	var part := path.get_file().get_basename()
	LapSpy_dwarven_hall.lap("dwarven_hall:63")
	return part if part in WALLS else ""


static func stone() -> ShaderMaterial:
	LapSpy_dwarven_hall.lap("dwarven_hall:67")
	return Palette.shade(null, Color(0.54, 0.53, 0.51), 0.0, 0.0, Palette.DETAIL_ROCK)


static func block(tool: SurfaceTool, centre: Vector3, size: Vector3, shade: float) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:71")
	tool.set_color(Color(shade, shade, shade))
	LapSpy_dwarven_hall.lap("dwarven_hall:72")
	HouseKitCrown.append_box(tool, size, Transform3D(Basis.IDENTITY, centre))


static func return_depth(stretch: float) -> float:
	LapSpy_dwarven_hall.lap("dwarven_hall:76")
	return maxf(RETURN_DEPTH, COLUMN_DEPTH / stretch) if RETURN_DEPTH * stretch >= PANEL_DEPTH else RETURN_DEPTH


static func return_wall(tool: SurfaceTool, ends: Array[Vector3], bottom: float, top: float, depth: float = RETURN_DEPTH) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:80")
	var along := ends[1] - ends[0]
	LapSpy_dwarven_hall.lap("dwarven_hall:81")
	var across := ends[2]
	LapSpy_dwarven_hall.lap("dwarven_hall:82")
	var centre := (ends[0] + ends[1]) * 0.5
	LapSpy_dwarven_hall.lap("dwarven_hall:83")
	var tall := top - bottom
	LapSpy_dwarven_hall.lap("dwarven_hall:84")
	block(tool, centre + Vector3.UP * (bottom + tall * 0.5), along.abs() + Vector3.UP * tall + across.abs() * depth * 2.0, 0.82)
	LapSpy_dwarven_hall.lap("dwarven_hall:85")
	for level: float in [bottom + 0.32, top - 0.28]:
		LapSpy_dwarven_hall.lap("dwarven_hall:86")
		block(tool, centre + Vector3.UP * level, along.abs() + Vector3.UP * 0.44 + across.abs() * (depth * 2.0 + 0.29), 0.94)
	LapSpy_dwarven_hall.lap("dwarven_hall:87")
	if along.length() > 2.4:
		LapSpy_dwarven_hall.lap("dwarven_hall:88")
		for end: Vector3 in [ends[0], ends[1]]:
			LapSpy_dwarven_hall.lap("dwarven_hall:89")
			var foot := end.move_toward(centre, 0.61) - across * (depth + 0.07) + Vector3.UP * bottom
			LapSpy_dwarven_hall.lap("dwarven_hall:90")
			support(tool, foot, tall, 0.74, 0.48, true, -across)


static func landing_arch(tool: SurfaceTool, ends: Array[Vector3], runs: Array, head: float, uv: Vector2) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:94")
	var half := Grid.SIZE * 0.5
	LapSpy_dwarven_hall.lap("dwarven_hall:95")
	var low := -half
	LapSpy_dwarven_hall.lap("dwarven_hall:96")
	var high := half
	LapSpy_dwarven_hall.lap("dwarven_hall:97")
	for run: Vector3 in runs:
		LapSpy_dwarven_hall.lap("dwarven_hall:98")
		if run.z >= 0.0:
			LapSpy_dwarven_hall.lap("dwarven_hall:99")
			return
		LapSpy_dwarven_hall.lap("dwarven_hall:100")
		if is_equal_approx(run.x, -half):
			LapSpy_dwarven_hall.lap("dwarven_hall:101")
			low = run.y
		elif is_equal_approx(run.y, half):
			LapSpy_dwarven_hall.lap("dwarven_hall:103")
			high = run.x
		else:
			LapSpy_dwarven_hall.lap("dwarven_hall:105")
			return
	LapSpy_dwarven_hall.lap("dwarven_hall:106")
	var span := high - low
	LapSpy_dwarven_hall.lap("dwarven_hall:107")
	var cut := minf(span * 0.21, head - 3.75)
	LapSpy_dwarven_hall.lap("dwarven_hall:108")
	if runs.is_empty() or span < 4.0 or cut < 0.7:
		LapSpy_dwarven_hall.lap("dwarven_hall:109")
		return
	LapSpy_dwarven_hall.lap("dwarven_hall:110")
	var along := (ends[1] - ends[0]) / Grid.SIZE
	LapSpy_dwarven_hall.lap("dwarven_hall:111")
	var inward := -ends[2]
	LapSpy_dwarven_hall.lap("dwarven_hall:112")
	var centre := (ends[0] + ends[1]) * 0.5 + Vector3.UP * head
	LapSpy_dwarven_hall.lap("dwarven_hall:113")
	tool.set_uv(uv)
	LapSpy_dwarven_hall.lap("dwarven_hall:114")
	block(tool, centre + along * ((low + high) * 0.5) + inward * 0.24, along.abs() * (span + 0.36) + inward.abs() * 0.72 + Vector3.UP * 0.38, 0.94)
	LapSpy_dwarven_hall.lap("dwarven_hall:115")
	for left: bool in [true, false]:
		LapSpy_dwarven_hall.lap("dwarven_hall:116")
		var shoulder := centre + along * (low if left else high)
		LapSpy_dwarven_hall.lap("dwarven_hall:117")
		var toward := along if left else -along
		LapSpy_dwarven_hall.lap("dwarven_hall:118")
		var front := shoulder + inward * 0.54
		LapSpy_dwarven_hall.lap("dwarven_hall:119")
		var foot := front - Vector3.UP * cut
		LapSpy_dwarven_hall.lap("dwarven_hall:120")
		var tip := front + toward * cut
		LapSpy_dwarven_hall.lap("dwarven_hall:121")
		var back := inward * 0.64
		LapSpy_dwarven_hall.lap("dwarven_hall:122")
		RoomCeiling.triangle(tool, front, foot, tip, inward, Color(0.82, 0.82, 0.82), uv)
		LapSpy_dwarven_hall.lap("dwarven_hall:123")
		RoomCeiling.triangle(tool, front - back, foot - back, tip - back, -inward, Color(0.76, 0.76, 0.76), uv)
		LapSpy_dwarven_hall.lap("dwarven_hall:124")
		RoomCeiling.quad(tool, foot, tip, tip - back, foot - back, toward - Vector3.UP, Color(0.66, 0.66, 0.66), uv)
		LapSpy_dwarven_hall.lap("dwarven_hall:125")
		block(tool, foot - back * 0.5, along.abs() * 0.56 + inward.abs() * 0.8 + Vector3.UP * 0.26, 0.9)


static func panel(bounds: AABB, pilaster: bool) -> Mesh:
	LapSpy_dwarven_hall.lap("dwarven_hall:129")
	var tool := SurfaceTool.new()
	LapSpy_dwarven_hall.lap("dwarven_hall:130")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_hall.lap("dwarven_hall:131")
	var size := bounds.size
	LapSpy_dwarven_hall.lap("dwarven_hall:132")
	var y := bounds.position.y
	LapSpy_dwarven_hall.lap("dwarven_hall:133")
	var x := bounds.get_center().x
	LapSpy_dwarven_hall.lap("dwarven_hall:134")
	var depth := minf(1.0, size.z)
	LapSpy_dwarven_hall.lap("dwarven_hall:135")
	var back := bounds.end.z
	LapSpy_dwarven_hall.lap("dwarven_hall:136")
	var front := back - depth
	LapSpy_dwarven_hall.lap("dwarven_hall:137")
	var bed := size.y * 0.12
	LapSpy_dwarven_hall.lap("dwarven_hall:138")
	var crown := size.y * 0.15
	LapSpy_dwarven_hall.lap("dwarven_hall:139")
	var field := size.y - bed - crown
	LapSpy_dwarven_hall.lap("dwarven_hall:140")
	block(tool, Vector3(x, y + bed + field * 0.5, back - depth * 0.46), Vector3(size.x, field, depth * 0.92), 0.89)
	LapSpy_dwarven_hall.lap("dwarven_hall:141")
	block(tool, Vector3(x, y + bed * 0.5, back - depth * 0.5), Vector3(size.x, bed, depth), 0.79)
	LapSpy_dwarven_hall.lap("dwarven_hall:142")
	for step: int in 3:
		LapSpy_dwarven_hall.lap("dwarven_hall:143")
		var reach := depth * (0.94 if step == 1 else 1.0)
		LapSpy_dwarven_hall.lap("dwarven_hall:144")
		var level := bounds.end.y - (step + 0.5) * crown / 3.0
		LapSpy_dwarven_hall.lap("dwarven_hall:145")
		block(tool, Vector3(x, level, back - reach * 0.5), Vector3(size.x, crown / 3.0, reach), 0.77 if step == 1 else 1.0)
	LapSpy_dwarven_hall.lap("dwarven_hall:146")
	if pilaster:
		LapSpy_dwarven_hall.lap("dwarven_hall:147")
		support(tool, Vector3(x, y, front + 0.08), size.y, PILASTER_WIDTH, 2.0 * (size.z - depth + 0.08), true)
	LapSpy_dwarven_hall.lap("dwarven_hall:148")
	return GpuReadback.made(tool)


static func lozenge(tool: SurfaceTool, face: Vector3, normal: Vector3, band: float) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:152")
	var basis := Basis(normal, PI * 0.25) * Basis(Vector3.UP.cross(normal), Vector3.UP, normal)
	LapSpy_dwarven_hall.lap("dwarven_hall:153")
	var side := band * 0.55
	LapSpy_dwarven_hall.lap("dwarven_hall:154")
	tool.set_color(Color(1.0, 0.82, 0.51))
	LapSpy_dwarven_hall.lap("dwarven_hall:155")
	HouseKitCrown.append_box(tool, Vector3(side, side, 0.02), Transform3D(basis, face + normal * 0.006))
	LapSpy_dwarven_hall.lap("dwarven_hall:156")
	tool.set_color(Color(0.39, 0.46, 0.55))
	LapSpy_dwarven_hall.lap("dwarven_hall:157")
	HouseKitCrown.append_box(tool, Vector3(side * 0.58, side * 0.58, 0.012), Transform3D(basis, face + normal * 0.018))


static func support(tool: SurfaceTool, foot: Vector3, height: float, width: float, depth: float, attached: bool, facing: Vector3 = Vector3.FORWARD) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:161")
	var end := end_height(height, attached)
	LapSpy_dwarven_hall.lap("dwarven_hall:162")
	var shaft := height - end * 2.0
	LapSpy_dwarven_hall.lap("dwarven_hall:163")
	var core := 0.72 if attached else CORE
	LapSpy_dwarven_hall.lap("dwarven_hall:164")
	var bottom := foot + Vector3.UP * end
	LapSpy_dwarven_hall.lap("dwarven_hall:165")
	var span := Vector3(width, 0.0, depth) * core
	LapSpy_dwarven_hall.lap("dwarven_hall:166")
	var bevel := minf(span.x, span.z) * 0.11
	LapSpy_dwarven_hall.lap("dwarven_hall:167")
	for normal: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		LapSpy_dwarven_hall.lap("dwarven_hall:168")
		var across := Vector3.UP.cross(normal)
		LapSpy_dwarven_hall.lap("dwarven_hall:169")
		var half := span.dot(across.abs()) * 0.5
		LapSpy_dwarven_hall.lap("dwarven_hall:170")
		var face := bottom + normal * span.dot(normal.abs()) * 0.5
		LapSpy_dwarven_hall.lap("dwarven_hall:171")
		var a := face - across * (half - bevel)
		LapSpy_dwarven_hall.lap("dwarven_hall:172")
		var b := face + across * (half - bevel)
		LapSpy_dwarven_hall.lap("dwarven_hall:173")
		if not attached or normal == facing:
			LapSpy_dwarven_hall.lap("dwarven_hall:174")
			channel_face(tool, face, across, normal, half, bevel, shaft)
		else:
			LapSpy_dwarven_hall.lap("dwarven_hall:176")
			shaft_face(tool, a, b, shaft, 0.78)
		LapSpy_dwarven_hall.lap("dwarven_hall:177")
		shaft_face(tool, b, b + (across - normal) * bevel, shaft, 0.93)
	LapSpy_dwarven_hall.lap("dwarven_hall:178")
	for top: bool in [false, true]:
		LapSpy_dwarven_hall.lap("dwarven_hall:179")
		var base := foot + Vector3.UP * (height if top else 0.0)
		LapSpy_dwarven_hall.lap("dwarven_hall:180")
		var at := 0.0
		LapSpy_dwarven_hall.lap("dwarven_hall:181")
		var portions := Vector3(0.42, 0.33, 0.25) if top else Vector3(0.62, 0.13, 0.25)
		LapSpy_dwarven_hall.lap("dwarven_hall:182")
		for step: int in 3:
			LapSpy_dwarven_hall.lap("dwarven_hall:183")
			var rise := end * portions[step]
			LapSpy_dwarven_hall.lap("dwarven_hall:184")
			var centre := base + Vector3.UP * (at + rise * 0.5) * (-1.0 if top else 1.0)
			LapSpy_dwarven_hall.lap("dwarven_hall:185")
			var scale := lerpf(1.0, core, step / 3.0)
			LapSpy_dwarven_hall.lap("dwarven_hall:186")
			block(tool, centre, Vector3(width * scale, rise, depth * scale), 0.97 - step * 0.11)
			LapSpy_dwarven_hall.lap("dwarven_hall:187")
			at += rise


static func channel_face(tool: SurfaceTool, face: Vector3, across: Vector3, normal: Vector3, half: float, bevel: float, height: float) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:191")
	var last := face - across * (half - bevel)
	LapSpy_dwarven_hall.lap("dwarven_hall:192")
	for sign_x: float in [-1.0, 1.0]:
		LapSpy_dwarven_hall.lap("dwarven_hall:193")
		var axis := face + across * (half * 0.55 * sign_x)
		LapSpy_dwarven_hall.lap("dwarven_hall:194")
		var edge := across * half * 0.065
		LapSpy_dwarven_hall.lap("dwarven_hall:195")
		var recess := normal * bevel * 0.34
		LapSpy_dwarven_hall.lap("dwarven_hall:196")
		shaft_face(tool, last, axis - edge, height, 0.82)
		LapSpy_dwarven_hall.lap("dwarven_hall:197")
		shaft_face(tool, axis - edge, axis - edge - recess, height, 0.64)
		LapSpy_dwarven_hall.lap("dwarven_hall:198")
		shaft_face(tool, axis - edge - recess, axis + edge - recess, height, 0.46)
		LapSpy_dwarven_hall.lap("dwarven_hall:199")
		shaft_face(tool, axis + edge - recess, axis + edge, height, 0.64)
		LapSpy_dwarven_hall.lap("dwarven_hall:200")
		last = axis + edge
	LapSpy_dwarven_hall.lap("dwarven_hall:201")
	shaft_face(tool, last, face + across * (half - bevel), height, 0.82)


static func shaft_face(tool: SurfaceTool, a: Vector3, b: Vector3, height: float, shade: float) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:205")
	var rise := Vector3.UP * height
	LapSpy_dwarven_hall.lap("dwarven_hall:206")
	tool.set_color(Color(shade, shade, shade))
	LapSpy_dwarven_hall.lap("dwarven_hall:207")
	HouseKitCrown.emit_quad(tool, a, b, b + rise, a + rise, (b - a).cross(Vector3.UP).normalized())


static func jambs(plan: Dictionary, side: int) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:211")
	if not bool(plan.get("dwarven", false)) or side not in [1, 3]:
		LapSpy_dwarven_hall.lap("dwarven_hall:212")
		return false
	LapSpy_dwarven_hall.lap("dwarven_hall:213")
	if bool(plan.get("domed", false)) or bool(plan.get("unseen", false)) or (plan["hole"] as Rect2).has_area():
		LapSpy_dwarven_hall.lap("dwarven_hall:214")
		return false
	LapSpy_dwarven_hall.lap("dwarven_hall:215")
	return plan["sides"][side] == "wall" and (int(plan.get("dwarven_openings", 0)) & (1 << side)) == 0


static func bears(plan: Dictionary, side: int) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:219")
	return GradedHall.springs(plan, side) if plan.has("grade") else jambs(plan, side)


static func pier_foot(plan: Dictionary, side: int, rib: float) -> float:
	LapSpy_dwarven_hall.lap("dwarven_hall:223")
	if plan.has("grade"):
		LapSpy_dwarven_hall.lap("dwarven_hall:224")
		return GradedHall.foot_of(plan, side, rib)
	LapSpy_dwarven_hall.lap("dwarven_hall:225")
	return 0.0 if jambs(plan, side) and full_piers(plan) else NAN


static func full_piers(plan: Dictionary) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:229")
	return not TypedRead.flag(plan, "brackets_only") and not TypedRead.flag(plan, "painted") and not TypedRead.flag(plan, "loose_columns")


static func seam(tool: SurfaceTool, start: Vector3, finish: Vector3, normal: Vector3, width: float) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:233")
	var along := finish - start
	LapSpy_dwarven_hall.lap("dwarven_hall:234")
	var across := along.normalized().cross(normal) * width * 0.5
	LapSpy_dwarven_hall.lap("dwarven_hall:235")
	var rim := normal * 0.005
	LapSpy_dwarven_hall.lap("dwarven_hall:236")
	tool.set_color(Color(0.94, 0.59, 0.26))
	LapSpy_dwarven_hall.lap("dwarven_hall:237")
	HouseKitCrown.emit_quad(tool, start - across + rim, start + across + rim, finish + across + rim, finish - across + rim, normal)
	LapSpy_dwarven_hall.lap("dwarven_hall:238")
	var count := clampi(roundi(along.length() / (width * 1.65)), 1, 24)
	LapSpy_dwarven_hall.lap("dwarven_hall:239")
	var step := along / count
	LapSpy_dwarven_hall.lap("dwarven_hall:240")
	for i: int in count:
		LapSpy_dwarven_hall.lap("dwarven_hall:241")
		var low := start + step * i + normal * 0.009
		LapSpy_dwarven_hall.lap("dwarven_hall:242")
		var high := low + step
		LapSpy_dwarven_hall.lap("dwarven_hall:243")
		var ridge := normal * 0.007
		LapSpy_dwarven_hall.lap("dwarven_hall:244")
		var edge := across * 0.72
		LapSpy_dwarven_hall.lap("dwarven_hall:245")
		tool.set_color(Color(0.54, 0.075, 0.13) if i % 2 == 0 else Color(0.37, 0.048, 0.094))
		LapSpy_dwarven_hall.lap("dwarven_hall:246")
		HouseKitCrown.emit_quad(tool, low - edge, low + ridge, high + ridge, high - edge, normal)
		LapSpy_dwarven_hall.lap("dwarven_hall:247")
		tool.set_color(Color(0.28, 0.032, 0.066) if i % 2 == 0 else Color(0.48, 0.06, 0.105))
		LapSpy_dwarven_hall.lap("dwarven_hall:248")
		HouseKitCrown.emit_quad(tool, low + ridge, low + edge, high + edge, high + ridge, normal)


static func ruby(tool: SurfaceTool, at: Vector3, normal: Vector3, height: float, width: float) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:252")
	var across := Vector3.UP.cross(normal)
	LapSpy_dwarven_hall.lap("dwarven_hall:253")
	var band := width * 0.19
	LapSpy_dwarven_hall.lap("dwarven_hall:254")
	seam(tool, at, at + Vector3.UP * height, normal, band)
	LapSpy_dwarven_hall.lap("dwarven_hall:255")
	var count := clampi(roundi(height / 1.2), 1, 6)
	LapSpy_dwarven_hall.lap("dwarven_hall:256")
	for i: int in count:
		LapSpy_dwarven_hall.lap("dwarven_hall:257")
		var base := at + Vector3.UP * (height * (i + 0.44) / count - width * 0.15)
		LapSpy_dwarven_hall.lap("dwarven_hall:258")
		for hand: float in [-1.0, 1.0]:
			LapSpy_dwarven_hall.lap("dwarven_hall:259")
			var arm := across * hand
			LapSpy_dwarven_hall.lap("dwarven_hall:260")
			seam(tool, base + arm * (band * 0.61), base + arm * (width * 0.46) + Vector3.UP * width * 0.34, normal, band * 0.56)


static func loose_column(item: Dictionary) -> bool:
	LapSpy_dwarven_hall.lap("dwarven_hall:264")
	return not item.has("pieces") and not item.has("at") and PropNames.kind_of(TypedRead.text(item, "prop")) == "column"


static func column_stations(items: Array[Dictionary], turn: int, placed: Array[Vector3] = []) -> Array[float]:
	LapSpy_dwarven_hall.lap("dwarven_hall:268")
	var stations: Array[float] = []
	LapSpy_dwarven_hall.lap("dwarven_hall:269")
	var seats := placed.duplicate()
	LapSpy_dwarven_hall.lap("dwarven_hall:270")
	for item: Dictionary in items:
		LapSpy_dwarven_hall.lap("dwarven_hall:271")
		if item.has("pieces") or PropNames.kind_of(TypedRead.text(item, "prop")) != "column":
			LapSpy_dwarven_hall.lap("dwarven_hall:272")
			continue
		LapSpy_dwarven_hall.lap("dwarven_hall:273")
		var at := TypedRead.arr(item, "at")
		LapSpy_dwarven_hall.lap("dwarven_hall:274")
		if at.size() >= 2:
			LapSpy_dwarven_hall.lap("dwarven_hall:275")
			seats.append(Vector3(TypedRead.num_of(at[0]), 0.0, -TypedRead.num_of(at[1])))
	LapSpy_dwarven_hall.lap("dwarven_hall:276")
	for seat: Vector3 in seats:
		LapSpy_dwarven_hall.lap("dwarven_hall:277")
		var along := seat.x if turn % 2 == 0 else -seat.z
		LapSpy_dwarven_hall.lap("dwarven_hall:278")
		var station := snappedf(along if turn < 2 else -along, 0.0001)
		LapSpy_dwarven_hall.lap("dwarven_hall:279")
		if station not in stations:
			LapSpy_dwarven_hall.lap("dwarven_hall:280")
			stations.append(station)
	LapSpy_dwarven_hall.lap("dwarven_hall:281")
	stations.sort()
	LapSpy_dwarven_hall.lap("dwarven_hall:282")
	return stations


static func interior_ribs(plan: Dictionary) -> Array[float]:
	LapSpy_dwarven_hall.lap("dwarven_hall:286")
	var stations: Array[float] = []
	LapSpy_dwarven_hall.lap("dwarven_hall:287")
	if plan.has("column_stations"):
		LapSpy_dwarven_hall.lap("dwarven_hall:288")
		stations = plan["column_stations"]
	LapSpy_dwarven_hall.lap("dwarven_hall:289")
	if not stations.is_empty() or TypedRead.flag(plan, "painted"):
		LapSpy_dwarven_hall.lap("dwarven_hall:290")
		return stations
	LapSpy_dwarven_hall.lap("dwarven_hall:291")
	return STATIONS


static func piers(plan: Dictionary, side: int) -> Array[Dictionary]:
	LapSpy_dwarven_hall.lap("dwarven_hall:295")
	var parts: Array[Dictionary] = []
	LapSpy_dwarven_hall.lap("dwarven_hall:296")
	var local := posmod(side + TypedRead.int_of(plan, "turn"), 4)
	LapSpy_dwarven_hall.lap("dwarven_hall:297")
	for rib: float in interior_ribs(plan):
		LapSpy_dwarven_hall.lap("dwarven_hall:298")
		if not is_nan(pier_foot(plan, local, rib)):
			LapSpy_dwarven_hall.lap("dwarven_hall:299")
			var station := rib if local == 1 else -rib
			LapSpy_dwarven_hall.lap("dwarven_hall:300")
			parts.append({"from": station - PILASTER_WIDTH * 0.5, "to": station + PILASTER_WIDTH * 0.5,
				"face": PIER_FACE, "kind": "pier"})
	LapSpy_dwarven_hall.lap("dwarven_hall:302")
	return parts


static func finish_of(text: String) -> int:
	LapSpy_dwarven_hall.lap("dwarven_hall:306")
	if WordLists.rx("dwarven_hall.THREADED").search(text) != null:
		LapSpy_dwarven_hall.lap("dwarven_hall:307")
		return Finish.THREADED
	LapSpy_dwarven_hall.lap("dwarven_hall:308")
	if WordLists.rx("dwarven_hall.MARBLE").search(text) != null:
		LapSpy_dwarven_hall.lap("dwarven_hall:309")
		return Finish.MARBLE
	LapSpy_dwarven_hall.lap("dwarven_hall:310")
	if WordLists.rx("dwarven_hall.OBSIDIAN").search(text) != null:
		LapSpy_dwarven_hall.lap("dwarven_hall:311")
		return Finish.OBSIDIAN
	LapSpy_dwarven_hall.lap("dwarven_hall:312")
	return Finish.STONE


static func end_height(height: float, attached: bool = true) -> float:
	LapSpy_dwarven_hall.lap("dwarven_hall:316")
	return minf(height * 0.24, 0.85 if attached else 1.25)


static func polished(finish: int) -> ShaderMaterial:
	LapSpy_dwarven_hall.lap("dwarven_hall:320")
	var source := MaterialLibrary.standard(Color.WHITE, 0.24 if finish == Finish.OBSIDIAN else 0.4)
	LapSpy_dwarven_hall.lap("dwarven_hall:321")
	var tone := Color(0.17, 0.15, 0.22) if finish == Finish.OBSIDIAN else Color(0.87, 0.86, 0.82)
	LapSpy_dwarven_hall.lap("dwarven_hall:322")
	return Palette.shade(source, tone, 0.0, 0.0, Palette.DETAIL_ROCK)


static func inlay(mesh: ArrayMesh, height: float, finish: int) -> void:
	LapSpy_dwarven_hall.lap("dwarven_hall:326")
	var tool := SurfaceTool.new()
	LapSpy_dwarven_hall.lap("dwarven_hall:327")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_dwarven_hall.lap("dwarven_hall:328")
	var start := end_height(height, false)
	LapSpy_dwarven_hall.lap("dwarven_hall:329")
	var shaft := height - start * 2.0
	LapSpy_dwarven_hall.lap("dwarven_hall:330")
	var steps := 2 * maxi(1, roundi(shaft / 1.4))
	LapSpy_dwarven_hall.lap("dwarven_hall:331")
	var rise := shaft / steps
	LapSpy_dwarven_hall.lap("dwarven_hall:332")
	var swing := SHAFT_WIDTH * 0.05
	LapSpy_dwarven_hall.lap("dwarven_hall:333")
	for normal: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		LapSpy_dwarven_hall.lap("dwarven_hall:334")
		var across := Vector3.UP.cross(normal)
		LapSpy_dwarven_hall.lap("dwarven_hall:335")
		for hand: float in [-1.0, 1.0]:
			LapSpy_dwarven_hall.lap("dwarven_hall:336")
			tool.set_color(Color(1.0, 0.74, 0.33) if finish == Finish.OBSIDIAN and hand > 0 else Color(0.87, 0.93, 1.0))
			LapSpy_dwarven_hall.lap("dwarven_hall:337")
			var centre := across * hand * SHAFT_WIDTH * 0.07 + normal * SHAFT_WIDTH * CORE * 0.5
			LapSpy_dwarven_hall.lap("dwarven_hall:338")
			var bend := across * swing * (hand if finish == Finish.OBSIDIAN else 1.0)
			LapSpy_dwarven_hall.lap("dwarven_hall:339")
			var low := centre + bend + Vector3.UP * start
			LapSpy_dwarven_hall.lap("dwarven_hall:340")
			for i: int in steps:
				LapSpy_dwarven_hall.lap("dwarven_hall:341")
				if finish == Finish.OBSIDIAN:
					LapSpy_dwarven_hall.lap("dwarven_hall:342")
					var drift := sin(i * 1.7 + hand) * 0.62 + sin(i * 0.77) * 0.31
					LapSpy_dwarven_hall.lap("dwarven_hall:343")
					bend = across * swing * drift
				else:
					LapSpy_dwarven_hall.lap("dwarven_hall:345")
					bend = -bend
				LapSpy_dwarven_hall.lap("dwarven_hall:346")
				var high := centre + bend + Vector3.UP * (start + rise * (i + 1))
				LapSpy_dwarven_hall.lap("dwarven_hall:347")
				var ridge := normal * 0.012
				LapSpy_dwarven_hall.lap("dwarven_hall:348")
				for side: float in [-1.0, 1.0]:
					LapSpy_dwarven_hall.lap("dwarven_hall:349")
					var edge := across * side * 0.021 - normal * 0.002
					LapSpy_dwarven_hall.lap("dwarven_hall:350")
					var facing := (edge - ridge).cross(high - low).normalized() * side
					LapSpy_dwarven_hall.lap("dwarven_hall:351")
					var left := edge if side < 0 else ridge
					LapSpy_dwarven_hall.lap("dwarven_hall:352")
					var right := ridge if side < 0 else edge
					LapSpy_dwarven_hall.lap("dwarven_hall:353")
					HouseKitCrown.emit_quad(tool, low + left, low + right, high + right, high + left, facing)
				LapSpy_dwarven_hall.lap("dwarven_hall:354")
				low = high
	LapSpy_dwarven_hall.lap("dwarven_hall:355")
	var metal := MaterialLibrary.standard(Color.WHITE, 0.23, 0, 0.72)
	LapSpy_dwarven_hall.lap("dwarven_hall:356")
	var surface := mesh.get_surface_count()
	LapSpy_dwarven_hall.lap("dwarven_hall:357")
	GpuReadback.made(tool, mesh)
	LapSpy_dwarven_hall.lap("dwarven_hall:358")
	mesh.surface_set_material(surface, Palette.shade(metal, Color.WHITE))


static func column(height: float, finish: int = Finish.STONE) -> Mesh:
	LapSpy_dwarven_hall.lap("dwarven_hall:362")
	var key := Vector2i(roundi(height * 100.0), finish)
	LapSpy_dwarven_hall.lap("dwarven_hall:363")
	return MaterialLibrary.shapes().built("hall_shaft|%d|%d" % [key.x, key.y], func() -> Mesh:
		var tall := key.x * 0.01
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		support(tool, Vector3.ZERO, tall, SHAFT_WIDTH, SHAFT_WIDTH, false)
		var mesh := GpuReadback.made(tool)
		mesh.surface_set_material(0, polished(finish) if finish in [Finish.MARBLE, Finish.OBSIDIAN] else stone())
		if finish in [Finish.THREADED, Finish.OBSIDIAN]:
			inlay(mesh, tall, finish)
		Palette.loosen(mesh)
		return mesh
	)
