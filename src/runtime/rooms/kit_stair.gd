class_name KitStair
extends RefCounted

const TABLE: String = "res://data/house_kit/dwarven_stairs.json"
const FILE: String = "res://assets/house_parts/%s/%s.glb"
const OWN: String = "dwarven"
const PARTS: Array[String] = ["step", "cheek", "newel"]
const KIT: String = "stair_kit"

static func table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(TABLE))

static func number(row: String, name: String) -> float:
	return TypedRead.num(TypedRead.dict(table(), row), name)

static func set_of(people: String) -> Dictionary:
	return table() if people == OWN else TypedRead.dict(table(), people)

static func people_of(kit: String) -> String:
	for people: String in [OWN, "elven"]:
		if TypedRead.arr(set_of(people), "kits").has(kit):
			return people
	return ""

static func has_kit(kit: String) -> bool:
	return not people_of(kit).is_empty()

static func words_keep_model(kit: String) -> bool:
	return TypedRead.flag(set_of(people_of(kit)), "words_keep_model", true)

static func files(kit: String) -> Array[String]:
	var people := people_of(kit)
	var found: Array[String] = []
	for part: String in PARTS if not people.is_empty() else []:
		found.append(FILE % [people, TypedRead.text(TypedRead.dict(set_of(people), "parts"), part)])
	return found

static func all_files() -> Array[String]:
	var found: Array[String] = []
	for people: String in [OWN, "elven"]:
		found.append_array(files(TypedRead.text_of(TypedRead.arr(set_of(people), "kits").front())))
	return found

static func parts_of(kit: String) -> Array[Mesh]:
	var found: Array[Mesh] = []
	for path: String in files(kit):
		var part: Mesh = CaveKit.loaded("%s/%s" % [kit, path.get_file().get_basename()], path)
		if part != null:
			found.append(part)
	return found

static func step_of(kit: String) -> Mesh:
	return parts_of(kit if has_kit(kit) else TypedRead.text_of(TypedRead.arr(table(), "kits")[0]))[0]

static func stone_of(view: MapRoomView) -> Color:
	return view.wall_rock(view.masonry if WallKits.packs().has(view.masonry) else "worked")

static func material(view: MapRoomView) -> Material:
	var step: Mesh = step_of(view.wall_kit)
	return view.kit_material(step) if has_kit(view.wall_kit) else Palette.as_colour(step, 0, stone_of(view))

static func draws(kit: String, kind: String, material: String, finish: String, reach: float, size: Vector2, up: bool) -> bool:
	return kind == "stairs" and material == "stone" and finish == WayShape.FINISHED and has_kit(kit) \
		and steps(reach, run_of(size, up)) > 0 and files(kit).all(func(path: String) -> bool: return ResourceLoader.exists(path))

static func start_of(size: Vector2, up: bool) -> float:
	return -size.y / 2.0 + (0.0 if up else 0.3)

static func run_of(size: Vector2, up: bool) -> float:
	return size.y / 2.0 - start_of(size, up)

static func steps(reach: float, run: float) -> int:
	var count := mini(roundi(reach / number("step", "rise")), floori(run / number("in_rooms", "least_tread") + 0.001))
	return count if count > 0 and reach / count <= number("in_rooms", "most_rise") else 0

static func solid_under(m: RoomWaysBuilder.Mesher, up: bool, size: Vector2) -> void:
	var run := run_of(size, up)
	var count := steps(m.height, run)
	var tread := run / count
	var rise := m.height / count
	if up:
		m.steps += count
		return
	var wide := size.x - 0.2 - 0.06
	for i: int in count:
		var top := -(i + 1) * rise
		var high := top + m.height - rise * 0.9
		if high > 0.0:
			m.box(Vector3(0.0, top - rise * 0.9 - high / 2.0, start_of(size, up) + (i + 0.5) * tread), Vector3(wide, high, tread + 0.01), "stone")
	m.steps += count

static func closed_sides(size: Vector2, up: bool) -> bool:
	return up and size.x - 2.0 * number("cheek", "wide") >= number("in_rooms", "least_clear")

static func laid(kit: String, up: bool, reach: float, size: Vector2, with_core: bool = true) -> ArrayMesh:
	var parts := parts_of(kit)
	if parts.size() != PARTS.size():
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	lay_steps(tool, parts[0], up, reach, size)
	if up and with_core:
		lay_core(tool, kit, reach, size)
	if closed_sides(size, up):
		lay_cheeks(tool, parts[1], reach, size)
		lay_piers(tool, parts[0], parts[1], reach, size)
		lay_newels(tool, parts[2], size)
	return GpuReadback.made(tool)

static func core_width(size: Vector2) -> float:
	return size.x - 0.02 if closed_sides(size, true) else size.x - 0.26

static func core_patch(kit: String) -> Dictionary:
	var row := TypedRead.dict(set_of(people_of(kit)), "core")
	var side := TypedRead.num(row, "side")
	var metre := TypedRead.num(row, "metre")
	var patch := TypedRead.arr(row, "patch")
	var wide := float(patch[2]) / metre
	var high := float(patch[3]) / metre
	return {"from": Vector2(float(patch[0]), float(patch[1])) / side, "spread": Vector2(wide, high) * metre / side, "size": Vector2(wide, high)}

static func core_cells(kit: String, reach: float, size: Vector2) -> Array[Dictionary]:
	var patch := core_patch(kit)
	var cell: Vector2 = patch["size"]
	var start := start_of(size, true)
	var run := run_of(size, true)
	var slope := reach / run
	var found: Array[Dictionary] = []
	for column: int in ceili(run / cell.x - 0.001):
		var z0 := start + column * cell.x
		var z1 := minf(z0 + cell.x, start + run)
		for course: int in ceili(reach / cell.y - 0.001):
			var y0 := course * cell.y
			var shape := clipped([Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y0 + cell.y), Vector2(z0, y0 + cell.y)], start, slope)
			if shape.size() >= 3:
				found.append({"shape": shape, "z": z0, "y": y0, "flip": (column + course) % 2 == 1})
	return found

static func clipped(shape: Array[Vector2], start: float, slope: float) -> Array[Vector2]:
	var kept: Array[Vector2] = []
	for i: int in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var in_a := slope * (a.x - start) - a.y
		var in_b := slope * (b.x - start) - b.y
		if in_a >= 0.0:
			kept.append(a)
		if (in_a >= 0.0) != (in_b >= 0.0):
			kept.append(a.lerp(b, in_a / (in_a - in_b)))
	var area := 0.0
	for i: int in kept.size():
		area += kept[i].x * kept[(i + 1) % kept.size()].y - kept[(i + 1) % kept.size()].x * kept[i].y
	return kept if absf(area) > 0.0002 else ([] as Array[Vector2])

static func core_mesh(kit: String, reach: float, size: Vector2) -> ArrayMesh:
	var patch := core_patch(kit)
	var cell: Vector2 = patch["size"]
	var from: Vector2 = patch["from"]
	var spread: Vector2 = patch["spread"]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	var half := core_width(size) / 2.0
	for side: float in [-1.0, 1.0]:
		for held: Dictionary in core_cells(kit, reach, size):
			var shape: Array[Vector2] = held["shape"]
			var base := points.size()
			for at: Vector2 in shape:
				var across: float = (at.x - float(held["z"])) / cell.x
				var along: float = (at.y - float(held["y"])) / cell.y
				points.append(Vector3(side * half, at.y, at.x))
				normals.append(Vector3(side, 0.0, 0.0))
				uvs.append(Vector2(from.x + (1.0 - across if held["flip"] else across) * spread.x, from.y + spread.y - along * spread.y))
			for k: int in range(1, shape.size() - 1):
				var tri := [base, base + k, base + k + 1]
				var turned := (points[tri[1]] - points[tri[0]]).cross(points[tri[2]] - points[tri[0]]).x * side > 0.0
				if turned:
					tri.reverse()
				order.append_array(PackedInt32Array(tri))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	if not points.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func lay_core(tool: SurfaceTool, kit: String, reach: float, size: Vector2) -> void:
	var mesh := core_mesh(kit, reach, size)
	if mesh.get_surface_count() > 0:
		GpuReadback.append(tool, mesh, 0, Transform3D.IDENTITY)

static func lay_steps(tool: SurfaceTool, part: Mesh, up: bool, reach: float, size: Vector2) -> void:
	var run := run_of(size, up)
	var count := steps(reach, run)
	var tread := run / count
	var rise := reach / count
	var box := part.get_aabb()
	var nose := number("in_rooms", "nose")
	var deep := tread / (box.size.z - nose)
	var stretch := Basis.from_scale(Vector3((size.x - 0.2) / box.size.x, rise / box.size.y, deep))
	var facing := Basis(Vector3.UP, PI) if up else Basis.IDENTITY
	var front := (box.end.z - nose) * deep
	for i: int in count if up else count - 1:
		var edge := start_of(size, up) + (i if up else i + 1) * tread
		var at := Vector3(0.0, (i + 1) * rise if up else -(i + 1) * rise, edge + (front if up else -front))
		GpuReadback.append(tool, part, 0, Transform3D(facing * stretch, at))

static func lay_cheeks(tool: SurfaceTool, part: Mesh, reach: float, size: Vector2) -> void:
	var run := run_of(size, true)
	var slope := Vector2(run, reach).normalized()
	var over := number("cheek", "over")
	var first := number("newel", "scale") * 0.2
	var box := part.get_aabb()
	var last := minf(run * (1.0 - (over + box.end.y / slope.x) / reach), run + box.position.y * slope.y)
	if last <= first:
		return
	var length := (last - first) / slope.x
	var count := maxi(1, ceili(length / (number("cheek", "unit") * 1.1) - 0.001))
	var along := Vector3(0.0, slope.y, slope.x)
	var turned := Basis(along * (length / count), Vector3(0.0, slope.x, -slope.y), Vector3.LEFT)
	for side: float in [-1.0, 1.0]:
		for i: int in count:
			var z := first + (last - first) * (i + 0.5) / count
			GpuReadback.append(tool, part, 0, Transform3D(turned, Vector3(side * (size.x - number("cheek", "wide")) / 2.0, z * reach / run + over, start_of(size, true) + z)))

static func lay_piers(tool: SurfaceTool, part: Mesh, cheek: Mesh, reach: float, size: Vector2) -> void:
	var run := run_of(size, true)
	var slope := Vector2(run, reach).normalized()
	var first := number("newel", "scale") * 0.2
	var box := cheek.get_aabb()
	var length := first - box.position.y * slope.y + 0.05
	var top := first * reach / run + number("cheek", "over") + box.end.y * slope.x + 0.02
	for side: float in [-1.0, 1.0]:
		var low := minf(side * size.x * 0.5, side * (size.x * 0.5 - number("cheek", "wide")))
		var space := AABB(Vector3(low, 0.0, start_of(size, true)), Vector3(number("cheek", "wide"), top, length))
		lay_block(tool, part, space)

static func lay_newels(tool: SurfaceTool, part: Mesh, size: Vector2) -> void:
	var scale := number("newel", "scale")
	var half := part.get_aabb().end * scale
	for side: float in [-1.0, 1.0]:
		GpuReadback.append(tool, part, 0, Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(side * (size.x / 2.0 - half.x), 0.0, start_of(size, true) + half.z)))

static func solid_flight(part: Mesh, reach: float, size: Vector2, landing: float, courses: int, under: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := steps(reach, size.y)
	var tread := size.y / count
	var rise := reach / count
	var past := ceili(landing / tread)
	var nose := 0.0 if under else number("in_rooms", "nose")
	for column: int in count + past:
		var from := column * tread if column < count else size.y + (column - count) * landing / past
		var deep := tread if column < count else landing / past
		var highest := mini(column, count - 1)
		for course: int in range(-courses, highest + 1):
			var low := rise * 0.1 if under and course == highest and column < count else 0.0
			var out := nose if course == highest and column < count else 0.0
			lay_block(tool, part, AABB(Vector3(-size.x / 2.0, course * rise, from - out), Vector3(size.x, rise - low, deep + out)))
	return GpuReadback.made(tool)

static func lay_block(tool: SurfaceTool, part: Mesh, space: AABB) -> void:
	var box := part.get_aabb()
	var basis := Basis(Vector3.UP, PI) * Basis.from_scale(space.size / box.size)
	GpuReadback.append(tool, part, 0, Transform3D(basis, space.get_center() - basis * box.get_center()))
