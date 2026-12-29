extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const WALLS := ["wall", "wall-half", "wall-half-column", "wall-course", "wall-half-course"]
const STATIONS: Array[float] = [-4.0, 4.0]
const PIER_FACE := Grid.SIZE * 0.5 - 1.18
const PILASTER_WIDTH := 1.05
const SHAFT_WIDTH := 1.74
const CORE := 0.82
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


static func return_wall(tool: SurfaceTool, ends: Array[Vector3], bottom: float, top: float) -> void:
	var along := ends[1] - ends[0]
	var across := ends[2]
	var centre := (ends[0] + ends[1]) * 0.5
	var tall := top - bottom
	block(tool, centre + Vector3.UP * (bottom + tall * 0.5), along.abs() + Vector3.UP * tall + across.abs() * 0.52, 0.82)
	for level: float in [bottom + 0.32, top - 0.28]:
		block(tool, centre + Vector3.UP * level, along.abs() + Vector3.UP * 0.44 + across.abs() * 0.81, 0.94)
	if along.length() > 2.4:
		for end: Vector3 in [ends[0], ends[1]]:
			var foot := end.move_toward(centre, 0.61) - across * 0.33 + Vector3.UP * bottom
			support(tool, foot, tall, 0.74, 0.48, true, -across)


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
	block(tool, Vector3(x, y + bed + field * 0.5, back - depth * 0.45), Vector3(size.x, field, depth * 0.9), 0.68)
	var course := field / 4.0
	for row: int in 4:
		var low := y + bed + (row + 0.5) * course
		var cut := size.x * (0.34 if row % 2 == 0 else 0.66)
		for span: Vector2 in [Vector2(0, cut), Vector2(cut, size.x)]:
			var centre := bounds.position.x + (span.x + span.y) * 0.5
			var tone := 0.88 + 0.09 * sin(row * 2.4 + span.x)
			block(tool, Vector3(centre, low, front + depth * 0.1), Vector3(span.y - span.x - 0.025, course - 0.024, depth * 0.15), tone)
	block(tool, Vector3(x, y + bed * 0.5, back - depth * 0.5), Vector3(size.x, bed, depth), 0.79)
	for step: int in 3:
		var reach := depth * (0.94 if step == 1 else 1.0)
		var level := bounds.end.y - (step + 0.5) * crown / 3.0
		block(tool, Vector3(x, level, back - reach * 0.5), Vector3(size.x, crown / 3.0, reach), 0.77 if step == 1 else 1.0)
	var frieze := Vector3(x, bounds.end.y - crown * 0.5, back - depth * 0.94)
	var repeats := roundi(size.x / 0.5)
	for i: int in repeats:
		var along := size.x * ((i + 0.5) / repeats - 0.5)
		if not pilaster or absf(along) > PILASTER_WIDTH * 0.5 + crown / 6.0:
			lozenge(tool, frieze + Vector3.RIGHT * along, Vector3.FORWARD, crown / 3.0)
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
	var middle := foot + Vector3.UP * height * 0.5
	var core := 0.72 if attached else CORE
	block(tool, middle, Vector3(width * core, shaft, depth * core), 0.78)
	var faces: Array[Vector3] = [facing]
	if not attached:
		faces.append_array([Vector3.BACK, Vector3.LEFT, Vector3.RIGHT])
	for normal: Vector3 in faces:
		var frame := Basis(Vector3.UP.cross(normal), Vector3.UP, normal)
		var radius := (depth if normal.x == 0.0 else width) * core * 0.5
		for hand: float in [-1.0, 1.0]:
			var rail := middle + normal * (radius + 0.014) + frame.x * width * hand * (0.25 if attached else 0.18)
			tool.set_color(Color(0.96, 0.91, 0.8))
			HouseKitCrown.append_box(tool, Vector3(width * (0.09 if attached else 0.04), shaft, 0.04), Transform3D(frame, rail))
	for hand: float in [1.0, -1.0]:
		var origin := foot if hand > 0 else foot + Vector3.UP * height
		var at := 0.0
		var collar := Vector3(0.34, 0.8 if attached else 0.86, 0.62)
		for course: Vector3 in [Vector3(0.32, 1.0, 0.81), Vector3(0.19, 0.91, 0.97), collar, Vector3(0.15, 0.86 if attached else 0.91, 1.0)]:
			var centre := origin + Vector3.UP * (hand * end * (at + course.x * 0.5))
			var size := Vector3(width * course.y, end * course.x, depth * course.y)
			block(tool, centre, size, course.z)
			if course == collar:
				for normal: Vector3 in faces:
					lozenge(tool, centre + normal * size * 0.5, normal, size.y)
			at += course.x


static func jambs(plan: Dictionary, side: int) -> bool:
	if not bool(plan.get("dwarven", false)) or side not in [1, 3]:
		return false
	if bool(plan.get("domed", false)) or bool(plan.get("unseen", false)) or (plan["hole"] as Rect2).has_area():
		return false
	return plan["sides"][side] == "wall" and (int(plan.get("dwarven_openings", 0)) & (1 << side)) == 0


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
	if jambs(plan, local) and full_piers(plan):
		for rib: float in interior_ribs(plan):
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
