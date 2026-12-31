class_name KitStair
extends RefCounted

const TABLE: String = "res://data/house_kit/dwarven_stairs.json"
const FILE: String = "res://assets/house_parts/%s/%s.glb"
const OWN: String = "dwarven"
const PARTS: Array[String] = ["step", "cheek", "newel"]
const KIT: String = "stair_kit"
const BROKEN: String = "broken_stair"
const LID_CLEARANCE := 1.8

static func table() -> Dictionary:
	return TypedRead.dict_of(JsonFile.fixed(TABLE))

static func number(row: String, name: String) -> float:
	return TypedRead.num(TypedRead.dict(table(), row), name)

static func set_of(people: String) -> Dictionary:
	return table() if people == OWN else TypedRead.dict(table(), people)

static func people_of(kit: String) -> String:
	if TypedRead.arr(table(), "kits").has(kit):
		return OWN
	var elven := set_of("elven")
	return "elven" if TypedRead.arr(elven, "kits").has(kit) or WallKits.people(kit) == TypedRead.text(elven, "people") else ""

static func kit_for(wall_kit: String, culture: String) -> String:
	var elven := set_of("elven")
	if culture == TypedRead.text(elven, "people") and TypedRead.arr(elven, "stone_of_theirs").has(wall_kit):
		return TypedRead.text_of(TypedRead.arr(elven, "kits").front())
	return wall_kit

static func has_kit(kit: String) -> bool:
	return not people_of(kit).is_empty()

static func words_keep_model(kit: String) -> bool:
	return TypedRead.flag(set_of(people_of(kit)), "words_keep_model", true)

static func called_fine(anchor: Dictionary) -> bool:
	if anchor.get("way_origin") != "words":
		return false
	var fine := TypedRead.dict(table(), "fine")
	var pattern := "\\b(%s)( [\\w-]+){0,%d} %s\\b" % ["|".join(TypedRead.strings(fine, "words")), TypedRead.int_of(fine, "between"), TypedRead.text(fine, "stair")]
	return WordLists.compiled(pattern).search(TypedRead.text(anchor, "way_evidence").to_lower()) != null

static func files(kit: String) -> Array[String]:
	var people := people_of(kit)
	var found: Array[String] = []
	for part: String in PARTS if not people.is_empty() else []:
		found.append(FILE % [people, TypedRead.text(TypedRead.dict(set_of(people), "parts"), part)])
	return found

static func all_files() -> Array[String]:
	var found: Array[String] = []
	for people: String in [OWN, "elven"]:
		var kit := TypedRead.text_of(TypedRead.arr(set_of(people), "kits").front())
		found.append_array(files(kit))
		if not broken_file(kit).is_empty():
			found.append(broken_file(kit))
	return found

static func broken_at(id: String, direction: String) -> bool:
	return TypedRead.dict(TypedRead.dict(table(), "broken"), "rows").has("%s %s" % [id, direction])

static func broken_kerb() -> Array:
	return TypedRead.arr(TypedRead.dict(table(), "broken"), "kerb")

static func broken_file(kit: String) -> String:
	var people := people_of(kit)
	var parts := TypedRead.dict(set_of(people), "parts")
	return "" if people.is_empty() or not parts.has("broken") else FILE % [people, TypedRead.text(parts, "broken")]

static func broken_part(kit: String) -> Mesh:
	var path := broken_file(kit)
	return null if path.is_empty() else CaveKit.loaded("%s/%s" % [kit, path.get_file().get_basename()], path)

static func broken_tread(i: int, count: int, up: bool) -> bool:
	var rule := TypedRead.dict(table(), "broken")
	return posmod(i if up else count - 2 - i, int(TypedRead.num(rule, "every"))) == int(TypedRead.num(rule, "from"))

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
	var step: Mesh = step_of(view.stair_kit())
	return view.kit_material(step) if has_kit(view.stair_kit()) else Palette.as_colour(step, 0, stone_of(view))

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

static func ledge_kit(catalogue: MapCatalogue, id: String, direction: String, kit: String, size: Vector2) -> String:
	var rule := TypedRead.dict(table(), "ledge")
	if catalogue == null or catalogue.layout == null or not TypedRead.arr(rule, "kits").has(kit) or not room_for_sides(size):
		return ""
	var low := id if direction == "up" else KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	if low.is_empty() or BakedRooms.look_sky(catalogue, low) != BakedRooms.OPEN or StoreyRead.standing_hill(catalogue.layout, low).is_empty():
		return ""
	return TypedRead.text(rule, "parts")

static func closed_sides(size: Vector2, up: bool) -> bool:
	return up and room_for_sides(size)

static func room_for_sides(size: Vector2) -> bool:
	return size.x - 2.0 * number("cheek", "wide") >= number("in_rooms", "least_clear")

static func engraved_edges(kit: String, size: Vector2) -> bool:
	return kit == OWN and size.x - 2.0 * number("cheek", "wide") >= 2.0 * number("in_rooms", "least_clear")

static func returns_at(id: String, direction: String) -> bool:
	return TypedRead.dict(TypedRead.dict(table(), "returns"), "rows").has("%s %s" % [id, direction])

static func has_return(kit: String, size: Vector2, id: String, direction: String, anchor: Dictionary) -> bool:
	return direction == "up" and engraved_edges(kit, size) and anchor.get("placed_by") == "hand" and returns_at(id, direction)

static func return_landing(m: RoomWaysBuilder.Mesher, size: Vector2) -> void:
	var half := size.x * 0.5
	var head := size.y * 0.5
	var depth := 2.45
	var mid := head + depth * 0.5
	var back := head + depth
	var floor_y := m.height
	var high := 1.94
	var wall := number("cheek", "wide")
	var inner := half - wall
	var cap := floor_y + high
	var joint := head - (start_of(size, true) + core_run(size))
	m.box(Vector3(0.0, (floor_y - 0.22) * 0.5, mid - joint * 0.5), Vector3(core_width(size), floor_y - 0.22, depth + joint), "stone")
	m.box(Vector3(0.0, floor_y - 0.11, mid), Vector3(size.x, 0.22, depth), "stone")
	m.box(Vector3(0.0, floor_y + high * 0.5, back - wall * 0.5), Vector3(2.0 * inner, high, wall), "stone")
	m.box(Vector3(0.0, cap + 0.07, mid), Vector3(size.x, 0.14, depth), "stone")
	for side: float in [-1.0, 1.0]:
		var x := side * (half - wall * 0.5)
		m.box(Vector3(x, floor_y + high * 0.5, mid + 0.055), Vector3(wall, high, depth - 0.11), "stone")
		m.box(Vector3(x, floor_y + 0.13, head - 0.04), Vector3(wall + 0.12, 0.26, 0.30), "stone")
		m.box(Vector3(x, floor_y + 0.88, head), Vector3(wall, 1.24, 0.22), "stone")
		for course: int in 2:
			var over := 0.12 * (course + 1)
			var corbel := Vector3(x - side * over * 0.5, floor_y + 1.61 + course * 0.22, head - 0.05 - over * 0.5)
			m.box(corbel, Vector3(wall + over, 0.22, 0.32 + over), "stone")
	m.box(Vector3(0.0, cap + 0.07, head - 0.225), Vector3(size.x, 0.14, 0.45), "stone")
	var near := head + 0.31
	var far := back - wall - 0.01
	var west := -inner + 0.01
	var east := inner - 0.01
	var base := floor_y + 0.01
	var top := cap - 0.01
	m.shaft_stuff = "stone"
	m.shaft_quad(Vector3(west, base, near), Vector3(east, base, near), Vector3(east, base, far), Vector3(west, base, far), Vector3.UP, 0.0, 0.72)
	m.shaft_quad(Vector3(west, top, near), Vector3(west, base, near), Vector3(west, base, far), Vector3(west, top, far), Vector3.RIGHT, 0.0, 0.72)
	m.shaft_quad(Vector3(west, top, near), Vector3(east, top, near), Vector3(east, top, far), Vector3(west, top, far), Vector3.DOWN, 0.0, 0.72)
	m.shaft_quad(Vector3(west, top, far), Vector3(west, base, far), Vector3(east, base, far), Vector3(east, top, far), Vector3.FORWARD, 0.72, 1.0)
	m.dark_quad(Vector3(east, base, near), Vector3(east, top, near), Vector3(east, top, far), Vector3(east, base, far))

static func laid(kit: String, up: bool, reach: float, size: Vector2, with_core: bool = true, ledge: bool = false, broken: bool = false) -> ArrayMesh:
	var parts := parts_of(kit)
	if parts.size() != PARTS.size():
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fallen: Mesh = broken_part(kit) if broken else null
	lay_steps(tool, parts[0], up, reach, size, fallen)
	if fallen != null and up:
		lay_loose(tool, parts[0], size)
		lay_fallen(tool, parts[1], size)
	if ledge:
		lay_ledge(tool, kit, parts[1], up, reach, size)
	elif closed_sides(size, up):
		if fallen == null:
			lay_cheeks(tool, parts[1], reach, size)
		lay_piers(tool, parts[0], parts[1], reach, size)
		lay_newels(tool, parts[2], size)
		if fallen != null:
			lay_faces(tool, broken_cheeks(parts[1], reach, size))
	if up and with_core:
		lay_faces(tool, core_faces(kit, reach, size, fallen != null))
	var engraved := engraved_edges(kit, size)
	if fallen == null and with_core and not ledge and (engraved or has_tracery(kit, size, up)):
		if not up:
			tool.deindex()
		if not engraved:
			lay_tracery(tool, reach, size, up, up)
		tread_inlays(tool, parts[0], reach, size, up, engraved)
	return GpuReadback.made(tool)

static func has_tracery(kit: String, size: Vector2, up: bool) -> bool:
	return people_of(kit) == "elven" and not kit.ends_with("_ruined") and room_for_sides(size) and run_of(size, up) >= 1.0

const LIGHT_STONE := Vector2(0.223, 0.036)
const JOINT := Vector2(93.5, 47.5) / 512.0
const CAP := 0.17

static func facet(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Vector2) -> void:
	tool.set_normal((d - b).cross(c - a).normalized())
	tool.set_uv(uv)
	for point: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(point)

static func moulding(tool: SurfaceTool, path: Array[Vector3], radii: Array[float], uv: Vector2, axis := Vector3.RIGHT, radial := false) -> void:
	var previous: Array[Vector3] = []
	for i: int in path.size():
		var at := path[i]
		var along := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var radius := radii[i]
		var normal := Vector3(at.x, 0.0, at.z).normalized() if radial else axis
		var side := normal * radius
		var edge := normal.cross(along.normalized()) * radius
		var ring: Array[Vector3] = [at + side, at + edge, at - side, at - edge]
		if i == 0:
			facet(tool, ring[3], ring[2], ring[1], ring[0], uv)
		else:
			for k: int in 4:
				var next := (k + 1) % 4
				facet(tool, previous[k], previous[next], ring[next], ring[k], uv)
		previous = ring
	facet(tool, previous[0], previous[1], previous[2], previous[3], uv)

static func capped_post(tool: SurfaceTool, root: Vector3, crown: Vector3) -> void:
	var neck := crown - Vector3.UP * 0.15
	var tip := crown + Vector3.UP * CAP
	moulding(tool, [root, root + Vector3.UP * 0.12, neck, crown, crown + Vector3.UP * 0.07, tip], [0.105, 0.087, 0.063, 0.11, 0.078, 0.006], LIGHT_STONE)
	moulding(tool, [neck, neck + Vector3.UP * 0.055, neck + Vector3.UP * 0.09], [0.063, 0.105, 0.085], JOINT)

static func leaf_post(tool: SurfaceTool, root: Vector3, crown: Vector3) -> void:
	capped_post(tool, root, crown)
	for sign_: float in [-1.0, 1.0]:
		var out := Vector3.BACK * sign_
		moulding(tool, [crown, crown + out * 0.108 + Vector3.UP * 0.05, crown + Vector3.UP * (CAP - 0.02)], [0.026, 0.021, 0.012], LIGHT_STONE)

static func leaf_panel(tool: SurfaceTool, a: Vector3, b: Vector3, depth: float, axis := Vector3.RIGHT) -> void:
	var stem := (a + b) * 0.5
	var down := Vector3.DOWN * depth
	var root := stem + down
	moulding(tool, [root, stem + down * 0.63, stem], [0.046, 0.022, 0.016], LIGHT_STONE, axis)
	for end: Vector3 in [a, b]:
		var arm := end - stem
		moulding(tool, [root, stem + arm * 0.13 + down * 0.70, stem + arm * 0.42 + down * 0.37, end], [0.03, 0.025, 0.023, 0.035], LIGHT_STONE, axis)
		moulding(tool, [stem + arm * 0.30 + down * 0.49, stem + arm * 0.29 + down * 0.28, stem], [0.021, 0.016, 0.013], LIGHT_STONE, axis)

static func carved_rail(kit: String, kind: String, material: String, size: Vector2, up: bool, words: String, reach: float, door: bool) -> bool:
	if reach <= 0.0 or not has_tracery(kit, size, up):
		return false
	var carved := TypedRead.arr(set_of("elven"), "carved_houses").has(kit)
	if kind == "winding":
		var full := WayShape.size(kind)
		return carved and not door and material in ["stone", "wood"] and size.x >= full.x and size.y >= full.y
	return kind == "stairs" and material == "wood" and (carved or words.contains("ornate stair")) and rail_run(size, up, reach, door) >= 1.0

static func spiral_balustrade(up: bool, reach: float, scale: float = 1.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := WayShape.winding_steps()
	var turn := 1.0 if up else -1.0
	var lift := Vector3.UP * 1.02 * scale
	var shoes: Array[Vector3] = []
	var crowns: Array[Vector3] = []
	var widths: Array[float] = []
	for i: int in range(1, count - 1):
		var angle := (i + 0.5) * TAU / count
		var tread := Vector3(turn * sin(angle), 0.0, -cos(angle)) * 1.4 + Vector3.UP * (turn * (i + 1) * reach / count)
		if i == 1 or i == count - 2 or (i - 1) % 3 == 0:
			leaf_post(tool, tread - Vector3.UP * 0.02, tread + lift)
		if i > 1:
			var axis := Vector3.UP.cross(tread - shoes[-1]).normalized()
			leaf_panel(tool, crowns[-1], tread + lift, lift.y, axis)
		shoes.append(tread)
		crowns.append(tread + lift)
		widths.append(0.065)
	moulding(tool, shoes, widths, LIGHT_STONE, Vector3.RIGHT, true)
	moulding(tool, crowns, widths, LIGHT_STONE, Vector3.RIGHT, true)
	return GpuReadback.made(tool)

static func rail_run(size: Vector2, up: bool, reach: float, under_lid: bool) -> float:
	var run := run_of(size, up)
	if not under_lid:
		return run
	return run * (1.0 - LID_CLEARANCE / reach) if up and reach > LID_CLEARANCE else 0.0

static func balustrade(up: bool, reach: float, size: Vector2, under_lid := false, scale: float = 1.0) -> ArrayMesh:
	if not room_for_sides(size) or rail_run(size, up, reach, under_lid) < 1.0:
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	lay_tracery(tool, reach, size, up, false, under_lid, scale)
	return GpuReadback.made(tool)

static func lay_tracery(tool: SurfaceTool, reach: float, size: Vector2, up: bool, cheeks: bool, under_lid := false, scale: float = 1.0) -> void:
	var run := run_of(size, up)
	var foot := Vector3(0.0, 0.0 if up else -reach, -size.y * 0.5 if up else size.y * 0.5)
	var along := Vector3(0.0, reach / run, 1.0 if up else -1.0)
	var span := rail_run(size, up, reach, under_lid) - 0.32
	var panels := clampi(roundi(span / 0.68), 2, 10)
	var half := (size.x - number("cheek", "wide")) * 0.5
	var height := 1.02 * scale
	var shoe := Vector3.UP * (number("cheek", "over") if cheeks else 0.0)
	for side: float in [-1.0, 1.0]:
		var start := foot + Vector3.RIGHT * half * side + along * 0.16
		var end := start + along * span
		var points: Array[Vector3] = []
		var widths: Array[float] = []
		for i: int in panels + 1:
			var t := float(i) / panels
			var sweep := 1.0 - 4.0 * t * (1.0 - t)
			var at := start.lerp(end, t) + Vector3.UP * (height + sweep * 0.07)
			points.append(at)
			widths.append(0.055 + sweep * 0.02)
			if i > 0:
				leaf_panel(tool, points[i - 1], at, height - shoe.y + 0.07)
		moulding(tool, points, widths, LIGHT_STONE)
		leaf_post(tool, start - Vector3.UP * (0.16 * along.y), points[0])
		leaf_post(tool, end - Vector3.UP * (0.16 * along.y), points[-1])
		moulding(tool, [start + shoe, end + shoe], [minf(0.095, 0.16 * along.y + shoe.y), 0.095], LIGHT_STONE)

const GRANITE := Vector2(72.0, 72.0) / 1024.0

static func cut_lozenge(tool: SurfaceTool, centre: Vector3, across: Vector3, lift: Vector3, front: Vector3) -> void:
	var corners: Array[Vector3] = [-across, -lift, across, lift]
	for i: int in corners.size():
		var a := corners[i]
		var b := corners[(i + 1) % corners.size()]
		var root := centre - front * 0.002
		facet(tool, centre + a, centre + b, root + b * 0.84, root + a * 0.84, GRANITE)
		facet(tool, root + a * 0.84, root + b * 0.84, centre + b * 0.68, centre + a * 0.68, GRANITE)
	facet(tool, centre - across * 0.34, centre - lift * 0.34, centre + across * 0.34, centre + lift * 0.34, GRANITE)

static func tread_inlays(tool: SurfaceTool, step: Mesh, reach: float, size: Vector2, up: bool, engraved: bool) -> void:
	var run := run_of(size, up)
	var count := steps(reach, run)
	var tread := run / count
	var rise := reach / count
	var front := Vector3.FORWARD if up else Vector3.BACK
	var part := step.get_aabb()
	var nose := tread * number("in_rooms", "nose") / (part.size.z - number("in_rooms", "nose"))
	var shoulder := size.x * 0.5 - number("cheek", "wide") - 0.07
	for i: int in count if up else count - 1:
		var edge := start_of(size, up) + (i if up else i + 1) * tread
		var at := Vector3(0.0, rise * (i + 1) * (1.0 if up else -1.0), edge)
		var face := at + front * (nose + 0.003) - Vector3.UP * (rise * 0.59)
		var across := Vector3.RIGHT if up else Vector3.LEFT
		if engraved:
			for side: float in [-1.0, 1.0]:
				var mark := at + across * (side * (shoulder - 0.15)) + Vector3.UP * 0.003 - front * (tread * 0.44)
				var point := Vector3.BACK * (tread * 0.24)
				facet(tool, mark - Vector3.RIGHT * 0.045, mark - point, mark + Vector3.RIGHT * 0.045, mark + point, Vector2(80.0, 80.0) / 1024.0)
				for offset: float in [0.075, 0.225]:
					cut_lozenge(tool, face + across * (side * (shoulder - offset)), across * 0.075, Vector3.UP * (rise * 0.28), front)
			continue
		var leaf := Vector3.UP * (rise * 0.21)
		facet(tool, face - across * 0.075, face - leaf, face + across * 0.075, face + leaf, JOINT)
		for side: float in [-1.0, 1.0]:
			var mid := face + across * (side * (shoulder + 0.085) * 0.5)
			var wing := across * ((shoulder - 0.085) * 0.5)
			facet(tool, mid - wing, mid - leaf * 0.35, mid + wing, mid + leaf * 0.35, JOINT)
			var top := at + Vector3.RIGHT * (side * shoulder) + Vector3.UP * 0.003 - front * (tread * 0.44)
			var tip := Vector3.BACK * (tread * 0.31)
			facet(tool, top - Vector3.RIGHT * 0.04, top - tip, top + Vector3.RIGHT * 0.04, top + tip, JOINT)

static func core_width(size: Vector2) -> float:
	return size.x - 0.12 if closed_sides(size, true) else size.x - 0.26

static func core_run(size: Vector2) -> float:
	return run_of(size, true) - 0.02

static func core_patch(kit: String) -> Dictionary:
	var row := TypedRead.dict(set_of(people_of(kit)), "core")
	var side := TypedRead.num(row, "side")
	var metre := TypedRead.num(row, "metre")
	var patches := TypedRead.arr(row, "patches")
	var found: Array[Vector2] = []
	for patch: Variant in patches:
		found.append(Vector2(float((patch as Array)[0]), float((patch as Array)[1])) / side)
	var first: Array = patches[0]
	var wide := float(first[2]) / metre
	var high := float(first[3]) / metre
	var block := Vector2(wide, high)
	var given := TypedRead.arr(row, "block")
	if given.size() == 2:
		block = Vector2(float(given[0]), float(given[1]))
	var joint := TypedRead.dict(row, "joint")
	var mortar: Array = TypedRead.arr(joint, "patch")
	var joints := {}
	if mortar.size() == 4:
		var at: Array[Vector2] = [Vector2(float(mortar[0]), float(mortar[1])) / side]
		joints = {"from": at, "spread": Vector2(float(mortar[2]), float(mortar[3])) / side, "wide": TypedRead.num(joint, "wide")}
	return {"from": found, "spread": Vector2(wide, high) * metre / side, "size": block, "joint": joints}

static func core_cells(kit: String, reach: float, size: Vector2) -> Array[Dictionary]:
	var cell: Vector2 = core_patch(kit)["size"]
	var start := start_of(size, true)
	var end := start + core_run(size)
	var slope := reach / run_of(size, true)
	var found: Array[Dictionary] = []
	for course: int in ceili(slope * core_run(size) / cell.y - 0.001):
		var y0 := course * cell.y
		var shift := cell.x * 0.5 if course % 2 == 1 else 0.0
		for column: int in ceili((end - start + shift) / cell.x - 0.001):
			var z0 := start - shift + column * cell.x
			var shape := clipped([Vector2(maxf(z0, start), y0), Vector2(minf(z0 + cell.x, end), y0), Vector2(minf(z0 + cell.x, end), y0 + cell.y), Vector2(maxf(z0, start), y0 + cell.y)], start, slope)
			if shape.size() >= 3:
				found.append({"shape": shape, "z": z0, "y": y0, "index": column + course * 2})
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

static func core_faces(kit: String, reach: float, size: Vector2, chipped: bool = false) -> Dictionary:
	var patch := core_patch(kit)
	var cell: Vector2 = patch["size"]
	var held := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "order": PackedInt32Array(), "joints_from": 0}
	var half := core_width(size) / 2.0
	var start := start_of(size, true)
	var deep := core_run(size)
	var slope := reach / run_of(size, true)
	var top := slope * deep
	for side: float in [-1.0, 1.0]:
		for one: Dictionary in core_cells(kit, reach, size):
			var shape: Array[Vector2] = one["shape"]
			var corners: Array[Vector3] = []
			var coords: Array[Vector2] = []
			for at: Vector2 in shape:
				corners.append(Vector3(side * half, at.y, at.x))
				coords.append(Vector2((at.x - float(one["z"])) / cell.x, (at.y - float(one["y"])) / cell.y))
			if chipped and chips(int(one["index"]), side):
				lay_chip(held, patch, corners, coords, side, int(one["index"]))
			else:
				put_face(held, patch, corners, coords, Vector3(side, 0.0, 0.0), int(one["index"]))
	var length := Vector2(deep, top).length()
	var lean := Vector3(0.0, top, deep) / length
	var lift := Vector3(0.0, deep, -top) / length
	for column: int in ceili(length / cell.x - 0.001):
		var u0 := column * cell.x
		var u1 := minf(u0 + cell.x, length)
		for strip: int in ceili(half * 2.0 / cell.y - 0.001):
			var w0 := -half + strip * cell.y
			var w1 := minf(w0 + cell.y, half)
			var corners: Array[Vector3] = []
			var coords: Array[Vector2] = []
			for at: Vector2 in [Vector2(u0, w0), Vector2(u1, w0), Vector2(u1, w1), Vector2(u0, w1)]:
				corners.append(Vector3(at.y, 0.0, start) + lean * at.x)
				coords.append(Vector2((at.x - u0) / cell.x, (at.y - w0) / cell.y))
			put_face(held, patch, corners, coords, lift, column + strip * 2)
	wall_face(held, patch, Vector3(-half, 0.0, start + deep), Vector3.RIGHT, half * 2.0, top, Vector3.BACK)
	held["joints_from"] = (held["order"] as PackedInt32Array).size()
	var joint: Dictionary = patch["joint"]
	if not joint.is_empty():
		lay_joints(held, joint, cell, half, start, deep, slope)
	return held

static func chips(index: int, side: float) -> bool:
	var rule := TypedRead.dict(TypedRead.dict(table(), "broken"), "chip")
	return posmod(index + (0 if side < 0.0 else 2), int(TypedRead.num(rule, "every"))) == int(TypedRead.num(rule, "from"))

static func lay_chip(held: Dictionary, patch: Dictionary, corners: Array[Vector3], coords: Array[Vector2], side: float, index: int) -> void:
	var deep := Vector3(side * TypedRead.num(TypedRead.dict(TypedRead.dict(table(), "broken"), "chip"), "deep"), 0.0, 0.0)
	var sunk: Array[Vector3] = []
	var middle := Vector3.ZERO
	for corner: Vector3 in corners:
		sunk.append(corner - deep)
		middle += corner / corners.size()
	put_face(held, patch, sunk, coords, Vector3(side, 0.0, 0.0), index)
	for i: int in corners.size():
		var a := corners[i]
		var b := corners[(i + 1) % corners.size()]
		var across := Vector3.RIGHT.cross(b - a).normalized()
		if across.dot(middle - a) < 0.0:
			across = -across
		var rim: Array[Vector3] = [a, b, b - deep, a - deep]
		var lip: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 0.25), Vector2(0.0, 0.25)]
		put_face(held, patch, rim, lip, across, index + 1)

static func wall_face(held: Dictionary, patch: Dictionary, origin: Vector3, across: Vector3, length: float, top: float, normal: Vector3) -> void:
	var cell: Vector2 = patch["size"]
	for column: int in ceili(length / cell.x - 0.001):
		var x0 := column * cell.x
		var x1 := minf(x0 + cell.x, length)
		for course: int in ceili(top / cell.y - 0.001):
			var y0 := course * cell.y
			var y1 := minf(y0 + cell.y, top)
			var corners: Array[Vector3] = []
			var coords: Array[Vector2] = []
			for at: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
				corners.append(origin + across * at.x + Vector3.UP * at.y)
				coords.append(Vector2((at.x - x0) / cell.x, (at.y - y0) / cell.y))
			put_face(held, patch, corners, coords, normal, column + course)

static func lay_ledge(tool: SurfaceTool, kit: String, cheek: Mesh, up: bool, reach: float, size: Vector2) -> void:
	var patch := core_patch(kit)
	var held := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "order": PackedInt32Array()}
	var base := 0.0 if up else -reach
	var cap := base + reach + number("ledge", "balustrade") - cheek.get_aabb().end.y
	var height := cap + cheek.get_aabb().position.y - base
	var start := start_of(size, up) + 0.01
	var run := run_of(size, up) - 0.02
	var wide := number("ledge", "body")
	var count := ceili(run / number("cheek", "unit"))
	var turned := Basis(Vector3.BACK * (run / count), Vector3.UP, Vector3.LEFT)
	for side: float in [-1.0, 1.0]:
		var x := side * (size.x - number("cheek", "wide")) / 2.0
		for i: int in count:
			GpuReadback.append(tool, cheek, 0, Transform3D(turned, Vector3(x, cap, start + run * (i + 0.5) / count)))
		var foot := Vector3(x - wide / 2.0, base, start)
		wall_face(held, patch, foot, Vector3.BACK, run, height, Vector3.LEFT)
		wall_face(held, patch, foot + Vector3.RIGHT * wide, Vector3.BACK, run, height, Vector3.RIGHT)
		wall_face(held, patch, foot, Vector3.RIGHT, wide, height, Vector3.FORWARD)
		wall_face(held, patch, foot + Vector3.BACK * run, Vector3.RIGHT, wide, height, Vector3.BACK)
	lay_faces(tool, held)

static func lay_joints(held: Dictionary, joint: Dictionary, cell: Vector2, half: float, start: float, deep: float, slope: float) -> void:
	var wide: float = joint["wide"]
	var mortar := {"from": joint["from"], "spread": joint["spread"]}
	var strips: Array[Rect2] = []
	for course: int in ceili(slope * deep / cell.y - 0.001):
		var y0 := course * cell.y
		if course > 0:
			strips.append(Rect2(start, y0 - wide / 2.0, deep, wide))
		var shift := cell.x * 0.5 if course % 2 == 1 else 0.0
		for column: int in range(1, ceili((deep + shift) / cell.x - 0.001) + 1):
			var at := column * cell.x - shift
			if at > wide and at < deep - wide:
				strips.append(Rect2(start + at - wide / 2.0, y0, wide, cell.y))
	for side: float in [-1.0, 1.0]:
		for strip: Rect2 in strips:
			var shape := clipped([strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)], start, slope)
			if shape.size() < 3:
				continue
			var corners: Array[Vector3] = []
			var coords: Array[Vector2] = []
			for at: Vector2 in shape:
				corners.append(Vector3(side * (half + 0.004), at.y, at.x))
				coords.append(Vector2(0.5, 0.5))
			put_face(held, mortar, corners, coords, Vector3(side, 0.0, 0.0), 0)

static func put_face(held: Dictionary, patch: Dictionary, corners: Array[Vector3], coords: Array[Vector2], normal: Vector3, index: int) -> void:
	var points: PackedVector3Array = held["points"]
	var normals: PackedVector3Array = held["normals"]
	var uvs: PackedVector2Array = held["uvs"]
	var order: PackedInt32Array = held["order"]
	var rects: Array[Vector2] = patch["from"]
	var from: Vector2 = rects[index % rects.size()]
	var spread: Vector2 = patch["spread"]
	var flip := floori(float(index) / rects.size()) % 2 == 1
	var base := points.size()
	for k: int in corners.size():
		points.append(corners[k])
		normals.append(normal)
		uvs.append(Vector2(from.x + (1.0 - coords[k].x if flip else coords[k].x) * spread.x, from.y + spread.y - coords[k].y * spread.y))
	for k: int in range(1, corners.size() - 1):
		var tri := [base, base + k, base + k + 1]
		if (points[tri[1]] - points[tri[0]]).cross(points[tri[2]] - points[tri[0]]).dot(normal) > 0.0:
			tri.reverse()
		order.append_array(PackedInt32Array(tri))
	held["points"] = points
	held["normals"] = normals
	held["uvs"] = uvs
	held["order"] = order

static func lay_faces(tool: SurfaceTool, held: Dictionary) -> void:
	var points: PackedVector3Array = held["points"]
	var normals: PackedVector3Array = held["normals"]
	var uvs: PackedVector2Array = held["uvs"]
	tool.deindex()
	for at: int in held["order"]:
		tool.set_normal(normals[at])
		tool.set_uv(uvs[at])
		tool.add_vertex(points[at])

static func lay_steps(tool: SurfaceTool, part: Mesh, up: bool, reach: float, size: Vector2, fallen: Mesh = null) -> void:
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
		GpuReadback.append(tool, fallen if fallen != null and broken_tread(i, count, up) else part, 0, Transform3D(facing * stretch, at))

static func lay_loose(tool: SurfaceTool, part: Mesh, size: Vector2) -> void:
	var box := part.get_aabb()
	for stone: Array in TypedRead.arr(TypedRead.dict(table(), "broken"), "stones"):
		var held := Vector3(TypedRead.num_of(stone[2]), TypedRead.num_of(stone[3]), TypedRead.num_of(stone[4]))
		var basis := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(stone[5]))) * Basis.from_scale(held / box.size)
		var at := Vector3(TypedRead.num_of(stone[0]), held.y / 2.0, start_of(size, true) + TypedRead.num_of(stone[1]))
		GpuReadback.append(tool, part, 0, Transform3D(basis, at - basis * box.get_center()))

static func cheek_span(part: Mesh, reach: float, size: Vector2) -> Vector2:
	var run := run_of(size, true)
	var slope := Vector2(run, reach).normalized()
	var box := part.get_aabb()
	var first := number("newel", "scale") * 0.2
	return Vector2(first, minf(run * (1.0 - (number("cheek", "over") + box.end.y / slope.x) / reach), run + box.position.y * slope.y))

static func cheek_places(part: Mesh, reach: float, size: Vector2, side: float) -> Array[Transform3D]:
	var run := run_of(size, true)
	var slope := Vector2(run, reach).normalized()
	var span := cheek_span(part, reach, size)
	var found: Array[Transform3D] = []
	if span.y <= span.x:
		return found
	var length := (span.y - span.x) / slope.x
	var count := maxi(1, ceili(length / (number("cheek", "unit") * 1.1) - 0.001))
	var along := Vector3(0.0, slope.y, slope.x)
	var turned := Basis(along * (length / count), Vector3(0.0, slope.x, -slope.y), Vector3.LEFT)
	for i: int in count:
		var z := span.x + (span.y - span.x) * (i + 0.5) / count
		found.append(Transform3D(turned, Vector3(side * (size.x - number("cheek", "wide")) / 2.0, z * reach / run + number("cheek", "over"), start_of(size, true) + z)))
	return found

static func lay_cheeks(tool: SurfaceTool, part: Mesh, reach: float, size: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		for place: Transform3D in cheek_places(part, reach, size, side):
			GpuReadback.append(tool, part, 0, place)

static func parapet_gaps(part: Mesh, reach: float, size: Vector2, side: float) -> Array[Vector2]:
	var run := run_of(size, true)
	var count := steps(reach, run)
	var widths := TypedRead.arr(TypedRead.dict(table(), "broken"), "gaps")
	var span := cheek_span(part, reach, size)
	var found: Array[Vector2] = []
	var ordinal := 0 if side < 0.0 else 1
	for i: int in count:
		if not broken_tread(i, count, true):
			continue
		var half := TypedRead.num_of(widths[ordinal % widths.size()]) * run / count / 2.0
		ordinal += 1
		var at := (i + 0.5) * run / count
		var gap := Vector2(maxf(at - half, span.x + 0.25), minf(at + half, span.y - 0.2))
		if half > 0.0 and gap.y - gap.x > 0.15:
			found.append(gap)
	return found

static func broken_cheeks(part: Mesh, reach: float, size: Vector2) -> Dictionary:
	var held := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "order": PackedInt32Array()}
	var arrays := GpuReadback.arrays(part, 0)
	var grade := reach / run_of(size, true)
	var base := Vector2(start_of(size, true), number("cheek", "over"))
	var lean := TypedRead.num(TypedRead.dict(table(), "broken"), "lean")
	for side: float in [-1.0, 1.0]:
		var places := cheek_places(part, reach, size, side)
		if places.is_empty():
			continue
		var cuts: Array[Vector2] = []
		for gap: Vector2 in parapet_gaps(part, reach, size, side):
			for edge: float in [gap.x, gap.y]:
				cuts.append(Vector2(edge, lean if posmod(cuts.size() + int(side > 0.0), 3) == 0 else -lean))
		for i: int in range(0, cuts.size() + 1, 2):
			var low := cuts[i - 1] if i > 0 else Vector2(-100.0, 0.0)
			var high := cuts[i] if i < cuts.size() else Vector2(100.0, 0.0)
			for place: Transform3D in places:
				lay_cut(held, arrays, place, low, high, base, grade)
			if i > 0:
				lay_break(held, arrays, places[0], low, -1.0, base, grade)
			if i < cuts.size():
				lay_break(held, arrays, places[0], high, 1.0, base, grade)
	return held

static func past_cut(point: Vector3, cut: Vector2, base: Vector2, grade: float) -> float:
	var along := point.z - base.x
	return along - cut.y * (point.y - along * grade - base.y) - cut.x

static func lay_cut(held: Dictionary, arrays: Array, place: Transform3D, low: Vector2, high: Vector2, base: Vector2, grade: float) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var turn := place.basis.inverse().transposed()
	for t: int in range(0, order.size(), 3):
		var shape: Array[Vector3] = []
		var coords: Array[Vector2] = []
		for k: int in 3:
			shape.append(place * points[order[t + k]])
			coords.append(uvs[order[t + k]])
		for end: Array in [[low, 1.0], [high, -1.0]]:
			var cut: Vector2 = end[0]
			var kept: Array[Vector3] = []
			var kept_coords: Array[Vector2] = []
			for k: int in shape.size():
				var next := (k + 1) % shape.size()
				var a := past_cut(shape[k], cut, base, grade) * float(end[1])
				var b := past_cut(shape[next], cut, base, grade) * float(end[1])
				if a >= 0.0:
					kept.append(shape[k])
					kept_coords.append(coords[k])
				if (a >= 0.0) != (b >= 0.0):
					kept.append(shape[k].lerp(shape[next], a / (a - b)))
					kept_coords.append(coords[k].lerp(coords[next], a / (a - b)))
			shape = kept
			coords = kept_coords
		add_polygon(held, shape, coords, (turn * normals[order[t]]).normalized())

static func lay_break(held: Dictionary, arrays: Array, place: Transform3D, cut: Vector2, outward: float, base: Vector2, grade: float) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normal := Vector3(0.0, -cut.y, 1.0 + cut.y * grade).normalized() * outward
	for t: int in range(0, order.size(), 3):
		var shape: Array[Vector3] = []
		var coords: Array[Vector2] = []
		for k: int in 3:
			var at := points[order[t + k]]
			if not is_equal_approx(at.x * outward, 0.5):
				break
			var from := place * Vector3(0.0, at.y, at.z)
			var to := place * Vector3(1.0, at.y, at.z)
			var a := past_cut(from, cut, base, grade)
			shape.append(from.lerp(to, a / (a - past_cut(to, cut, base, grade))))
			coords.append(uvs[order[t + k]])
		if shape.size() == 3:
			add_polygon(held, shape, coords, normal)

static func add_polygon(held: Dictionary, shape: Array[Vector3], coords: Array[Vector2], normal: Vector3) -> void:
	var points: PackedVector3Array = held["points"]
	var normals: PackedVector3Array = held["normals"]
	var uvs: PackedVector2Array = held["uvs"]
	var order: PackedInt32Array = held["order"]
	var base := points.size()
	for k: int in shape.size():
		points.append(shape[k])
		normals.append(normal)
		uvs.append(coords[k])
	for k: int in range(1, shape.size() - 1):
		order.append_array(PackedInt32Array([base, base + k, base + k + 1]))
	held["points"] = points
	held["normals"] = normals
	held["uvs"] = uvs
	held["order"] = order

static func lay_fallen(tool: SurfaceTool, part: Mesh, size: Vector2) -> void:
	var box := part.get_aabb()
	for piece: Array in TypedRead.arr(TypedRead.dict(table(), "broken"), "fallen"):
		var flat := Basis.from_scale(Vector3(TypedRead.num_of(piece[2]) / box.size.x, 0.7, 1.0))
		var basis := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(piece[3]))) * Basis(Vector3.RIGHT, PI / 2.0) * flat
		var at := Vector3(TypedRead.num_of(piece[0]), box.size.z / 2.0, start_of(size, true) + TypedRead.num_of(piece[1]))
		GpuReadback.append(tool, part, 0, Transform3D(basis, at - basis * box.get_center()))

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
