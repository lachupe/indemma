extends RefCounted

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
	var drawn: Array[Dictionary] = []
	for finish: int in Finish.values():
		var shaft := MeshInstance3D.new()
		shaft.mesh = column(RoomCeiling.standard_edge(), finish)
		drawn.append({"piece": shaft})
	return drawn


static func selected(catalogue: MapCatalogue, id: String, kit: Dictionary) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	var space := str(catalogue.layout.space_of(id))
	if space in TypedRead.arr(kit, "fitted_halls"):
		return true
	var rooms := TypedRead.dict(kit, "fitted_rooms")
	if not rooms.has(space):
		return false
	var keys := RoomKey.every_key(catalogue, id)
	for key: String in TypedRead.arr(rooms, space):
		if key in keys:
			return true
	return false


static func fitted_edge(catalogue: MapCatalogue, rooms: PackedStringArray) -> bool:
	var kit := WallKits.row("dwarven")
	for id: String in rooms:
		if not selected(catalogue, id, kit):
			return false
	return not rooms.is_empty()


static func fitted(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	return room != null and room.masonry == "worked" and room.wall_kit in ["dwarven", "dwarven_ruined", "dwarven_hall", "dwarven_hall_ruined"] \
			and selected(catalogue, room.id, WallKits.row("dwarven"))


static func panel_kind(path: String) -> String:
	if path.get_base_dir() != "res://assets/wallkits/dwarven":
		return ""
	var part := path.get_file().get_basename()
	return part if part in WALLS else ""


static func stone() -> ShaderMaterial:
	return Palette.shade(null, Color(0.54, 0.53, 0.51), 0.0, 0.0, Palette.DETAIL_ROCK)


static func block(tool: SurfaceTool, centre: Vector3, size: Vector3, shade: float) -> void:
	tool.set_color(Color(shade, shade, shade))
	HouseKitCrown.append_box(tool, size, Transform3D(Basis.IDENTITY, centre))


static func return_depth(stretch: float) -> float:
	return maxf(RETURN_DEPTH, COLUMN_DEPTH / stretch) if RETURN_DEPTH * stretch >= PANEL_DEPTH else RETURN_DEPTH


static func return_wall(tool: SurfaceTool, ends: Array[Vector3], bottom: float, top: float, depth: float = RETURN_DEPTH) -> void:
	var along := ends[1] - ends[0]
	var across := ends[2]
	var centre := (ends[0] + ends[1]) * 0.5
	var tall := top - bottom
	block(tool, centre + Vector3.UP * (bottom + tall * 0.5), along.abs() + Vector3.UP * tall + across.abs() * depth * 2.0, 0.82)
	for level: float in [bottom + 0.32, top - 0.28]:
		block(tool, centre + Vector3.UP * level, along.abs() + Vector3.UP * 0.44 + across.abs() * (depth * 2.0 + 0.29), 0.94)
	if along.length() > 2.4:
		for end: Vector3 in [ends[0], ends[1]]:
			var foot := end.move_toward(centre, 0.61) - across * (depth + 0.07) + Vector3.UP * bottom
			support(tool, foot, tall, 0.74, 0.48, true, -across)


static func landing_arch(tool: SurfaceTool, ends: Array[Vector3], runs: Array, head: float, uv: Vector2) -> void:
	var half := Grid.SIZE * 0.5
	var low := -half
	var high := half
	for run: Vector3 in runs:
		if run.z >= 0.0:
			return
		if is_equal_approx(run.x, -half):
			low = run.y
		elif is_equal_approx(run.y, half):
			high = run.x
		else:
			return
	var span := high - low
	var cut := minf(span * 0.21, head - 3.75)
	if runs.is_empty() or span < 4.0 or cut < 0.7:
		return
	var along := (ends[1] - ends[0]) / Grid.SIZE
	var inward := -ends[2]
	var centre := (ends[0] + ends[1]) * 0.5 + Vector3.UP * head
	tool.set_uv(uv)
	block(tool, centre + along * ((low + high) * 0.5) + inward * 0.24, along.abs() * (span + 0.36) + inward.abs() * 0.72 + Vector3.UP * 0.38, 0.94)
	for left: bool in [true, false]:
		var shoulder := centre + along * (low if left else high)
		var toward := along if left else -along
		var front := shoulder + inward * 0.54
		var foot := front - Vector3.UP * cut
		var tip := front + toward * cut
		var back := inward * 0.64
		RoomCeiling.triangle(tool, front, foot, tip, inward, Color(0.82, 0.82, 0.82), uv)
		RoomCeiling.triangle(tool, front - back, foot - back, tip - back, -inward, Color(0.76, 0.76, 0.76), uv)
		RoomCeiling.quad(tool, foot, tip, tip - back, foot - back, toward - Vector3.UP, Color(0.66, 0.66, 0.66), uv)
		block(tool, foot - back * 0.5, along.abs() * 0.56 + inward.abs() * 0.8 + Vector3.UP * 0.26, 0.9)


static func panel(bounds: AABB, pilaster: bool) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := bounds.size
	var y := bounds.position.y
	var x := bounds.get_center().x
	var depth := minf(1.0, size.z)
	var back := bounds.end.z
	var front := back - depth
	var bed := size.y * 0.12
	var crown := size.y * 0.15
	var field := size.y - bed - crown
	block(tool, Vector3(x, y + bed + field * 0.5, back - depth * 0.46), Vector3(size.x, field, depth * 0.92), 0.89)
	block(tool, Vector3(x, y + bed * 0.5, back - depth * 0.5), Vector3(size.x, bed, depth), 0.79)
	for step: int in 3:
		var reach := depth * (0.94 if step == 1 else 1.0)
		var level := bounds.end.y - (step + 0.5) * crown / 3.0
		block(tool, Vector3(x, level, back - reach * 0.5), Vector3(size.x, crown / 3.0, reach), 0.77 if step == 1 else 1.0)
	if pilaster:
		support(tool, Vector3(x, y, front + 0.08), size.y, PILASTER_WIDTH, 2.0 * (size.z - depth + 0.08), true)
	return GpuReadback.made(tool)


static func lozenge(tool: SurfaceTool, face: Vector3, normal: Vector3, band: float) -> void:
	var basis := Basis(normal, PI * 0.25) * Basis(Vector3.UP.cross(normal), Vector3.UP, normal)
	var side := band * 0.55
	tool.set_color(Color(1.0, 0.82, 0.51))
	HouseKitCrown.append_box(tool, Vector3(side, side, 0.02), Transform3D(basis, face + normal * 0.006))
	tool.set_color(Color(0.39, 0.46, 0.55))
	HouseKitCrown.append_box(tool, Vector3(side * 0.58, side * 0.58, 0.012), Transform3D(basis, face + normal * 0.018))


static func support(tool: SurfaceTool, foot: Vector3, height: float, width: float, depth: float, attached: bool, facing: Vector3 = Vector3.FORWARD) -> void:
	var end := end_height(height, attached)
	var shaft := height - end * 2.0
	var core := 0.72 if attached else CORE
	var bottom := foot + Vector3.UP * end
	var span := Vector3(width, 0.0, depth) * core
	var bevel := minf(span.x, span.z) * 0.11
	for normal: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		var across := Vector3.UP.cross(normal)
		var half := span.dot(across.abs()) * 0.5
		var face := bottom + normal * span.dot(normal.abs()) * 0.5
		var a := face - across * (half - bevel)
		var b := face + across * (half - bevel)
		if not attached or normal == facing:
			channel_face(tool, face, across, normal, half, bevel, shaft)
		else:
			shaft_face(tool, a, b, shaft, 0.78)
		shaft_face(tool, b, b + (across - normal) * bevel, shaft, 0.93)
	for top: bool in [false, true]:
		var base := foot + Vector3.UP * (height if top else 0.0)
		var at := 0.0
		var portions := Vector3(0.42, 0.33, 0.25) if top else Vector3(0.62, 0.13, 0.25)
		for step: int in 3:
			var rise := end * portions[step]
			var centre := base + Vector3.UP * (at + rise * 0.5) * (-1.0 if top else 1.0)
			var scale := lerpf(1.0, core, step / 3.0)
			block(tool, centre, Vector3(width * scale, rise, depth * scale), 0.97 - step * 0.11)
			at += rise


static func channel_face(tool: SurfaceTool, face: Vector3, across: Vector3, normal: Vector3, half: float, bevel: float, height: float) -> void:
	var last := face - across * (half - bevel)
	for sign_x: float in [-1.0, 1.0]:
		var axis := face + across * (half * 0.55 * sign_x)
		var edge := across * half * 0.065
		var recess := normal * bevel * 0.34
		shaft_face(tool, last, axis - edge, height, 0.82)
		shaft_face(tool, axis - edge, axis - edge - recess, height, 0.64)
		shaft_face(tool, axis - edge - recess, axis + edge - recess, height, 0.46)
		shaft_face(tool, axis + edge - recess, axis + edge, height, 0.64)
		last = axis + edge
	shaft_face(tool, last, face + across * (half - bevel), height, 0.82)


static func shaft_face(tool: SurfaceTool, a: Vector3, b: Vector3, height: float, shade: float) -> void:
	var rise := Vector3.UP * height
	tool.set_color(Color(shade, shade, shade))
	HouseKitCrown.emit_quad(tool, a, b, b + rise, a + rise, (b - a).cross(Vector3.UP).normalized())


static func jambs(plan: Dictionary, side: int) -> bool:
	if not bool(plan.get("dwarven", false)) or side not in [1, 3]:
		return false
	if bool(plan.get("domed", false)) or bool(plan.get("unseen", false)) or (plan["hole"] as Rect2).has_area():
		return false
	return plan["sides"][side] == "wall" and (int(plan.get("dwarven_openings", 0)) & (1 << side)) == 0


static func bears(plan: Dictionary, side: int) -> bool:
	return GradedHall.springs(plan, side) if plan.has("grade") else jambs(plan, side)


static func pier_foot(plan: Dictionary, side: int, rib: float) -> float:
	if plan.has("grade"):
		return GradedHall.foot_of(plan, side, rib)
	return 0.0 if jambs(plan, side) and full_piers(plan) else NAN


static func full_piers(plan: Dictionary) -> bool:
	return not TypedRead.flag(plan, "brackets_only") and not TypedRead.flag(plan, "painted") and not TypedRead.flag(plan, "loose_columns")


static func seam(tool: SurfaceTool, start: Vector3, finish: Vector3, normal: Vector3, width: float) -> void:
	var along := finish - start
	var across := along.normalized().cross(normal) * width * 0.5
	var rim := normal * 0.005
	tool.set_color(Color(0.94, 0.59, 0.26))
	HouseKitCrown.emit_quad(tool, start - across + rim, start + across + rim, finish + across + rim, finish - across + rim, normal)
	var count := clampi(roundi(along.length() / (width * 1.65)), 1, 24)
	var step := along / count
	for i: int in count:
		var low := start + step * i + normal * 0.009
		var high := low + step
		var ridge := normal * 0.007
		var edge := across * 0.72
		tool.set_color(Color(0.54, 0.075, 0.13) if i % 2 == 0 else Color(0.37, 0.048, 0.094))
		HouseKitCrown.emit_quad(tool, low - edge, low + ridge, high + ridge, high - edge, normal)
		tool.set_color(Color(0.28, 0.032, 0.066) if i % 2 == 0 else Color(0.48, 0.06, 0.105))
		HouseKitCrown.emit_quad(tool, low + ridge, low + edge, high + edge, high + ridge, normal)


static func ruby(tool: SurfaceTool, at: Vector3, normal: Vector3, height: float, width: float) -> void:
	var across := Vector3.UP.cross(normal)
	var band := width * 0.19
	seam(tool, at, at + Vector3.UP * height, normal, band)
	var count := clampi(roundi(height / 1.2), 1, 6)
	for i: int in count:
		var base := at + Vector3.UP * (height * (i + 0.44) / count - width * 0.15)
		for hand: float in [-1.0, 1.0]:
			var arm := across * hand
			seam(tool, base + arm * (band * 0.61), base + arm * (width * 0.46) + Vector3.UP * width * 0.34, normal, band * 0.56)


static func loose_column(item: Dictionary) -> bool:
	return not item.has("pieces") and not item.has("at") and PropNames.kind_of(TypedRead.text(item, "prop")) == "column"


static func column_stations(items: Array[Dictionary], turn: int, placed: Array[Vector3] = []) -> Array[float]:
	var stations: Array[float] = []
	var seats := placed.duplicate()
	for item: Dictionary in items:
		if item.has("pieces") or PropNames.kind_of(TypedRead.text(item, "prop")) != "column":
			continue
		var at := TypedRead.arr(item, "at")
		if at.size() >= 2:
			seats.append(Vector3(TypedRead.num_of(at[0]), 0.0, -TypedRead.num_of(at[1])))
	for seat: Vector3 in seats:
		var along := seat.x if turn % 2 == 0 else -seat.z
		var station := snappedf(along if turn < 2 else -along, 0.0001)
		if station not in stations:
			stations.append(station)
	stations.sort()
	return stations


static func interior_ribs(plan: Dictionary) -> Array[float]:
	var stations: Array[float] = []
	if plan.has("column_stations"):
		stations = plan["column_stations"]
	if not stations.is_empty() or TypedRead.flag(plan, "painted"):
		return stations
	return STATIONS


static func piers(plan: Dictionary, side: int) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var local := posmod(side + TypedRead.int_of(plan, "turn"), 4)
	for rib: float in interior_ribs(plan):
		if not is_nan(pier_foot(plan, local, rib)):
			var station := rib if local == 1 else -rib
			parts.append({"from": station - PILASTER_WIDTH * 0.5, "to": station + PILASTER_WIDTH * 0.5,
				"face": PIER_FACE, "kind": "pier"})
	return parts


static func finish_of(text: String) -> int:
	if WordLists.rx("dwarven_hall.THREADED").search(text) != null:
		return Finish.THREADED
	if WordLists.rx("dwarven_hall.MARBLE").search(text) != null:
		return Finish.MARBLE
	if WordLists.rx("dwarven_hall.OBSIDIAN").search(text) != null:
		return Finish.OBSIDIAN
	return Finish.STONE


static func end_height(height: float, attached: bool = true) -> float:
	return minf(height * 0.24, 0.85 if attached else 1.25)


static func polished(finish: int) -> ShaderMaterial:
	var source := MaterialLibrary.standard(Color.WHITE, 0.24 if finish == Finish.OBSIDIAN else 0.4)
	var tone := Color(0.17, 0.15, 0.22) if finish == Finish.OBSIDIAN else Color(0.87, 0.86, 0.82)
	return Palette.shade(source, tone, 0.0, 0.0, Palette.DETAIL_ROCK)


static func inlay(mesh: ArrayMesh, height: float, finish: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start := end_height(height, false)
	var shaft := height - start * 2.0
	var steps := 2 * maxi(1, roundi(shaft / 1.4))
	var rise := shaft / steps
	var swing := SHAFT_WIDTH * 0.05
	for normal: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var across := Vector3.UP.cross(normal)
		for hand: float in [-1.0, 1.0]:
			tool.set_color(Color(1.0, 0.74, 0.33) if finish == Finish.OBSIDIAN and hand > 0 else Color(0.87, 0.93, 1.0))
			var centre := across * hand * SHAFT_WIDTH * 0.07 + normal * SHAFT_WIDTH * CORE * 0.5
			var bend := across * swing * (hand if finish == Finish.OBSIDIAN else 1.0)
			var low := centre + bend + Vector3.UP * start
			for i: int in steps:
				if finish == Finish.OBSIDIAN:
					var drift := sin(i * 1.7 + hand) * 0.62 + sin(i * 0.77) * 0.31
					bend = across * swing * drift
				else:
					bend = -bend
				var high := centre + bend + Vector3.UP * (start + rise * (i + 1))
				var ridge := normal * 0.012
				for side: float in [-1.0, 1.0]:
					var edge := across * side * 0.021 - normal * 0.002
					var facing := (edge - ridge).cross(high - low).normalized() * side
					var left := edge if side < 0 else ridge
					var right := ridge if side < 0 else edge
					HouseKitCrown.emit_quad(tool, low + left, low + right, high + right, high + left, facing)
				low = high
	var metal := MaterialLibrary.standard(Color.WHITE, 0.23, 0, 0.72)
	var surface := mesh.get_surface_count()
	GpuReadback.made(tool, mesh)
	mesh.surface_set_material(surface, Palette.shade(metal, Color.WHITE))


static func column(height: float, finish: int = Finish.STONE) -> Mesh:
	var key := Vector2i(roundi(height * 100.0), finish)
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
