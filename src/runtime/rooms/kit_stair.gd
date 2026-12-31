class_name KitStair
extends RefCounted
const LapSpy_kit_stair = preload("res://tools/lap_spy.gd")

const TABLE: String = "res://data/house_kit/dwarven_stairs.json"
const FILE: String = "res://assets/house_parts/%s/%s.glb"
const OWN: String = "dwarven"
const PARTS: Array[String] = ["step", "cheek", "newel"]
const KIT: String = "stair_kit"
const BROKEN: String = "broken_stair"
const LID_CLEARANCE := 1.8

static func table() -> Dictionary:
	LapSpy_kit_stair.lap("kit_stair:13")
	return TypedRead.dict_of(JsonFile.fixed(TABLE))

static func number(row: String, name: String) -> float:
	LapSpy_kit_stair.lap("kit_stair:16")
	return TypedRead.num(TypedRead.dict(table(), row), name)

static func set_of(people: String) -> Dictionary:
	LapSpy_kit_stair.lap("kit_stair:19")
	return table() if people == OWN else TypedRead.dict(table(), people)

static func people_of(kit: String) -> String:
	LapSpy_kit_stair.lap("kit_stair:22")
	if TypedRead.arr(table(), "kits").has(kit):
		LapSpy_kit_stair.lap("kit_stair:23")
		return OWN
	LapSpy_kit_stair.lap("kit_stair:24")
	var elven := set_of("elven")
	LapSpy_kit_stair.lap("kit_stair:25")
	return "elven" if TypedRead.arr(elven, "kits").has(kit) or WallKits.people(kit) == TypedRead.text(elven, "people") else ""

static func kit_for(wall_kit: String, culture: String) -> String:
	LapSpy_kit_stair.lap("kit_stair:28")
	var elven := set_of("elven")
	LapSpy_kit_stair.lap("kit_stair:29")
	if culture == TypedRead.text(elven, "people") and TypedRead.arr(elven, "stone_of_theirs").has(wall_kit):
		LapSpy_kit_stair.lap("kit_stair:30")
		return TypedRead.text_of(TypedRead.arr(elven, "kits").front())
	LapSpy_kit_stair.lap("kit_stair:31")
	return wall_kit

static func has_kit(kit: String) -> bool:
	LapSpy_kit_stair.lap("kit_stair:34")
	return not people_of(kit).is_empty()

static func words_keep_model(kit: String) -> bool:
	LapSpy_kit_stair.lap("kit_stair:37")
	return TypedRead.flag(set_of(people_of(kit)), "words_keep_model", true)

static func called_fine(anchor: Dictionary) -> bool:
	LapSpy_kit_stair.lap("kit_stair:40")
	if anchor.get("way_origin") != "words":
		LapSpy_kit_stair.lap("kit_stair:41")
		return false
	LapSpy_kit_stair.lap("kit_stair:42")
	var fine := TypedRead.dict(table(), "fine")
	LapSpy_kit_stair.lap("kit_stair:43")
	var pattern := "\\b(%s)( [\\w-]+){0,%d} %s\\b" % ["|".join(TypedRead.strings(fine, "words")), TypedRead.int_of(fine, "between"), TypedRead.text(fine, "stair")]
	LapSpy_kit_stair.lap("kit_stair:44")
	return WordLists.compiled(pattern).search(TypedRead.text(anchor, "way_evidence").to_lower()) != null

static func files(kit: String) -> Array[String]:
	LapSpy_kit_stair.lap("kit_stair:47")
	var people := people_of(kit)
	LapSpy_kit_stair.lap("kit_stair:48")
	var found: Array[String] = []
	LapSpy_kit_stair.lap("kit_stair:49")
	for part: String in PARTS if not people.is_empty() else []:
		LapSpy_kit_stair.lap("kit_stair:50")
		found.append(FILE % [people, TypedRead.text(TypedRead.dict(set_of(people), "parts"), part)])
	LapSpy_kit_stair.lap("kit_stair:51")
	return found

static func all_files() -> Array[String]:
	LapSpy_kit_stair.lap("kit_stair:54")
	var found: Array[String] = []
	LapSpy_kit_stair.lap("kit_stair:55")
	for people: String in [OWN, "elven"]:
		LapSpy_kit_stair.lap("kit_stair:56")
		var kit := TypedRead.text_of(TypedRead.arr(set_of(people), "kits").front())
		LapSpy_kit_stair.lap("kit_stair:57")
		found.append_array(files(kit))
		LapSpy_kit_stair.lap("kit_stair:58")
		if not broken_file(kit).is_empty():
			LapSpy_kit_stair.lap("kit_stair:59")
			found.append(broken_file(kit))
	LapSpy_kit_stair.lap("kit_stair:60")
	return found

static func broken_at(id: String, direction: String) -> bool:
	LapSpy_kit_stair.lap("kit_stair:63")
	return TypedRead.dict(TypedRead.dict(table(), "broken"), "rows").has("%s %s" % [id, direction])

static func broken_kerb() -> Array:
	LapSpy_kit_stair.lap("kit_stair:66")
	return TypedRead.arr(TypedRead.dict(table(), "broken"), "kerb")

static func broken_file(kit: String) -> String:
	LapSpy_kit_stair.lap("kit_stair:69")
	var people := people_of(kit)
	LapSpy_kit_stair.lap("kit_stair:70")
	var parts := TypedRead.dict(set_of(people), "parts")
	LapSpy_kit_stair.lap("kit_stair:71")
	return "" if people.is_empty() or not parts.has("broken") else FILE % [people, TypedRead.text(parts, "broken")]

static func broken_part(kit: String) -> Mesh:
	LapSpy_kit_stair.lap("kit_stair:74")
	var path := broken_file(kit)
	LapSpy_kit_stair.lap("kit_stair:75")
	return null if path.is_empty() else CaveKit.loaded("%s/%s" % [kit, path.get_file().get_basename()], path)

static func broken_tread(i: int, count: int, up: bool) -> bool:
	LapSpy_kit_stair.lap("kit_stair:78")
	var rule := TypedRead.dict(table(), "broken")
	LapSpy_kit_stair.lap("kit_stair:79")
	return posmod(i if up else count - 2 - i, int(TypedRead.num(rule, "every"))) == int(TypedRead.num(rule, "from"))

static func parts_of(kit: String) -> Array[Mesh]:
	LapSpy_kit_stair.lap("kit_stair:82")
	var found: Array[Mesh] = []
	LapSpy_kit_stair.lap("kit_stair:83")
	for path: String in files(kit):
		LapSpy_kit_stair.lap("kit_stair:84")
		var part: Mesh = CaveKit.loaded("%s/%s" % [kit, path.get_file().get_basename()], path)
		LapSpy_kit_stair.lap("kit_stair:85")
		if part != null:
			LapSpy_kit_stair.lap("kit_stair:86")
			found.append(part)
	LapSpy_kit_stair.lap("kit_stair:87")
	return found

static func step_of(kit: String) -> Mesh:
	LapSpy_kit_stair.lap("kit_stair:90")
	return parts_of(kit if has_kit(kit) else TypedRead.text_of(TypedRead.arr(table(), "kits")[0]))[0]

static func stone_of(view: MapRoomView) -> Color:
	LapSpy_kit_stair.lap("kit_stair:93")
	return view.wall_rock(view.masonry if WallKits.packs().has(view.masonry) else "worked")

static func material(view: MapRoomView) -> Material:
	LapSpy_kit_stair.lap("kit_stair:96")
	var step: Mesh = step_of(view.stair_kit())
	LapSpy_kit_stair.lap("kit_stair:97")
	return view.kit_material(step) if has_kit(view.stair_kit()) else Palette.as_colour(step, 0, stone_of(view))

static func draws(kit: String, kind: String, material: String, finish: String, reach: float, size: Vector2, up: bool) -> bool:
	LapSpy_kit_stair.lap("kit_stair:100")
	return kind == "stairs" and material == "stone" and finish == WayShape.FINISHED and has_kit(kit) \
		and steps(reach, run_of(size, up)) > 0 and files(kit).all(func(path: String) -> bool: return ResourceLoader.exists(path))

static func start_of(size: Vector2, up: bool) -> float:
	LapSpy_kit_stair.lap("kit_stair:104")
	return -size.y / 2.0 + (0.0 if up else 0.3)

static func run_of(size: Vector2, up: bool) -> float:
	LapSpy_kit_stair.lap("kit_stair:107")
	return size.y / 2.0 - start_of(size, up)

static func steps(reach: float, run: float) -> int:
	LapSpy_kit_stair.lap("kit_stair:110")
	var count := mini(roundi(reach / number("step", "rise")), floori(run / number("in_rooms", "least_tread") + 0.001))
	LapSpy_kit_stair.lap("kit_stair:111")
	return count if count > 0 and reach / count <= number("in_rooms", "most_rise") else 0

static func solid_under(m: RoomWaysBuilder.Mesher, up: bool, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:114")
	var run := run_of(size, up)
	LapSpy_kit_stair.lap("kit_stair:115")
	var count := steps(m.height, run)
	LapSpy_kit_stair.lap("kit_stair:116")
	var tread := run / count
	LapSpy_kit_stair.lap("kit_stair:117")
	var rise := m.height / count
	LapSpy_kit_stair.lap("kit_stair:118")
	if up:
		LapSpy_kit_stair.lap("kit_stair:119")
		m.steps += count
		LapSpy_kit_stair.lap("kit_stair:120")
		return
	LapSpy_kit_stair.lap("kit_stair:121")
	var wide := size.x - 0.2 - 0.06
	LapSpy_kit_stair.lap("kit_stair:122")
	for i: int in count:
		LapSpy_kit_stair.lap("kit_stair:123")
		var top := -(i + 1) * rise
		LapSpy_kit_stair.lap("kit_stair:124")
		var high := top + m.height - rise * 0.9
		LapSpy_kit_stair.lap("kit_stair:125")
		if high > 0.0:
			LapSpy_kit_stair.lap("kit_stair:126")
			m.box(Vector3(0.0, top - rise * 0.9 - high / 2.0, start_of(size, up) + (i + 0.5) * tread), Vector3(wide, high, tread + 0.01), "stone")
	LapSpy_kit_stair.lap("kit_stair:127")
	m.steps += count

static func ledge_kit(catalogue: MapCatalogue, id: String, direction: String, kit: String, size: Vector2) -> String:
	LapSpy_kit_stair.lap("kit_stair:130")
	var rule := TypedRead.dict(table(), "ledge")
	LapSpy_kit_stair.lap("kit_stair:131")
	if catalogue == null or catalogue.layout == null or not TypedRead.arr(rule, "kits").has(kit) or not room_for_sides(size):
		LapSpy_kit_stair.lap("kit_stair:132")
		return ""
	LapSpy_kit_stair.lap("kit_stair:133")
	var low := id if direction == "up" else KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	LapSpy_kit_stair.lap("kit_stair:134")
	if low.is_empty() or BakedRooms.look_sky(catalogue, low) != BakedRooms.OPEN or StoreyRead.standing_hill(catalogue.layout, low).is_empty():
		LapSpy_kit_stair.lap("kit_stair:135")
		return ""
	LapSpy_kit_stair.lap("kit_stair:136")
	return TypedRead.text(rule, "parts")

static func closed_sides(size: Vector2, up: bool) -> bool:
	LapSpy_kit_stair.lap("kit_stair:139")
	return up and room_for_sides(size)

static func room_for_sides(size: Vector2) -> bool:
	LapSpy_kit_stair.lap("kit_stair:142")
	return size.x - 2.0 * number("cheek", "wide") >= number("in_rooms", "least_clear")

static func engraved_edges(kit: String, size: Vector2) -> bool:
	LapSpy_kit_stair.lap("kit_stair:145")
	return kit == OWN and size.x - 2.0 * number("cheek", "wide") >= 2.0 * number("in_rooms", "least_clear")

static func returns_at(id: String, direction: String) -> bool:
	LapSpy_kit_stair.lap("kit_stair:148")
	return TypedRead.dict(TypedRead.dict(table(), "returns"), "rows").has("%s %s" % [id, direction])

static func has_return(kit: String, size: Vector2, id: String, direction: String, anchor: Dictionary) -> bool:
	LapSpy_kit_stair.lap("kit_stair:151")
	return direction == "up" and engraved_edges(kit, size) and anchor.get("placed_by") == "hand" and returns_at(id, direction)

static func return_landing(m: RoomWaysBuilder.Mesher, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:154")
	var half := size.x * 0.5
	LapSpy_kit_stair.lap("kit_stair:155")
	var head := size.y * 0.5
	LapSpy_kit_stair.lap("kit_stair:156")
	var depth := 2.45
	LapSpy_kit_stair.lap("kit_stair:157")
	var mid := head + depth * 0.5
	LapSpy_kit_stair.lap("kit_stair:158")
	var back := head + depth
	LapSpy_kit_stair.lap("kit_stair:159")
	var floor_y := m.height
	LapSpy_kit_stair.lap("kit_stair:160")
	var high := 1.94
	LapSpy_kit_stair.lap("kit_stair:161")
	var wall := number("cheek", "wide")
	LapSpy_kit_stair.lap("kit_stair:162")
	var inner := half - wall
	LapSpy_kit_stair.lap("kit_stair:163")
	var cap := floor_y + high
	LapSpy_kit_stair.lap("kit_stair:164")
	var joint := head - (start_of(size, true) + core_run(size))
	LapSpy_kit_stair.lap("kit_stair:165")
	m.box(Vector3(0.0, (floor_y - 0.22) * 0.5, mid - joint * 0.5), Vector3(core_width(size), floor_y - 0.22, depth + joint), "stone")
	LapSpy_kit_stair.lap("kit_stair:166")
	m.box(Vector3(0.0, floor_y - 0.11, mid), Vector3(size.x, 0.22, depth), "stone")
	LapSpy_kit_stair.lap("kit_stair:167")
	m.box(Vector3(0.0, floor_y + high * 0.5, back - wall * 0.5), Vector3(2.0 * inner, high, wall), "stone")
	LapSpy_kit_stair.lap("kit_stair:168")
	m.box(Vector3(0.0, cap + 0.07, mid), Vector3(size.x, 0.14, depth), "stone")
	LapSpy_kit_stair.lap("kit_stair:169")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:170")
		var x := side * (half - wall * 0.5)
		LapSpy_kit_stair.lap("kit_stair:171")
		m.box(Vector3(x, floor_y + high * 0.5, mid + 0.055), Vector3(wall, high, depth - 0.11), "stone")
		LapSpy_kit_stair.lap("kit_stair:172")
		m.box(Vector3(x, floor_y + 0.13, head - 0.04), Vector3(wall + 0.12, 0.26, 0.30), "stone")
		LapSpy_kit_stair.lap("kit_stair:173")
		m.box(Vector3(x, floor_y + 0.88, head), Vector3(wall, 1.24, 0.22), "stone")
		LapSpy_kit_stair.lap("kit_stair:174")
		for course: int in 2:
			LapSpy_kit_stair.lap("kit_stair:175")
			var over := 0.12 * (course + 1)
			LapSpy_kit_stair.lap("kit_stair:176")
			var corbel := Vector3(x - side * over * 0.5, floor_y + 1.61 + course * 0.22, head - 0.05 - over * 0.5)
			LapSpy_kit_stair.lap("kit_stair:177")
			m.box(corbel, Vector3(wall + over, 0.22, 0.32 + over), "stone")
	LapSpy_kit_stair.lap("kit_stair:178")
	m.box(Vector3(0.0, cap + 0.07, head - 0.225), Vector3(size.x, 0.14, 0.45), "stone")
	LapSpy_kit_stair.lap("kit_stair:179")
	var near := head + 0.31
	LapSpy_kit_stair.lap("kit_stair:180")
	var far := back - wall - 0.01
	LapSpy_kit_stair.lap("kit_stair:181")
	var west := -inner + 0.01
	LapSpy_kit_stair.lap("kit_stair:182")
	var east := inner - 0.01
	LapSpy_kit_stair.lap("kit_stair:183")
	var base := floor_y + 0.01
	LapSpy_kit_stair.lap("kit_stair:184")
	var top := cap - 0.01
	LapSpy_kit_stair.lap("kit_stair:185")
	m.shaft_stuff = "stone"
	LapSpy_kit_stair.lap("kit_stair:186")
	m.shaft_quad(Vector3(west, base, near), Vector3(east, base, near), Vector3(east, base, far), Vector3(west, base, far), Vector3.UP, 0.0, 0.72)
	LapSpy_kit_stair.lap("kit_stair:187")
	m.shaft_quad(Vector3(west, top, near), Vector3(west, base, near), Vector3(west, base, far), Vector3(west, top, far), Vector3.RIGHT, 0.0, 0.72)
	LapSpy_kit_stair.lap("kit_stair:188")
	m.shaft_quad(Vector3(west, top, near), Vector3(east, top, near), Vector3(east, top, far), Vector3(west, top, far), Vector3.DOWN, 0.0, 0.72)
	LapSpy_kit_stair.lap("kit_stair:189")
	m.shaft_quad(Vector3(west, top, far), Vector3(west, base, far), Vector3(east, base, far), Vector3(east, top, far), Vector3.FORWARD, 0.72, 1.0)
	LapSpy_kit_stair.lap("kit_stair:190")
	m.dark_quad(Vector3(east, base, near), Vector3(east, top, near), Vector3(east, top, far), Vector3(east, base, far))

static func laid(kit: String, up: bool, reach: float, size: Vector2, with_core: bool = true, ledge: bool = false, broken: bool = false) -> ArrayMesh:
	LapSpy_kit_stair.lap("kit_stair:193")
	var parts := parts_of(kit)
	LapSpy_kit_stair.lap("kit_stair:194")
	if parts.size() != PARTS.size():
		LapSpy_kit_stair.lap("kit_stair:195")
		return null
	LapSpy_kit_stair.lap("kit_stair:196")
	var tool := SurfaceTool.new()
	LapSpy_kit_stair.lap("kit_stair:197")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_kit_stair.lap("kit_stair:198")
	var fallen: Mesh = broken_part(kit) if broken else null
	LapSpy_kit_stair.lap("kit_stair:199")
	lay_steps(tool, parts[0], up, reach, size, fallen)
	LapSpy_kit_stair.lap("kit_stair:200")
	if fallen != null and up:
		LapSpy_kit_stair.lap("kit_stair:201")
		lay_loose(tool, parts[0], size)
		LapSpy_kit_stair.lap("kit_stair:202")
		lay_fallen(tool, parts[1], size)
	LapSpy_kit_stair.lap("kit_stair:203")
	if ledge:
		LapSpy_kit_stair.lap("kit_stair:204")
		lay_ledge(tool, kit, parts[1], up, reach, size)
	elif closed_sides(size, up):
		LapSpy_kit_stair.lap("kit_stair:206")
		if fallen == null:
			LapSpy_kit_stair.lap("kit_stair:207")
			lay_cheeks(tool, parts[1], reach, size)
		LapSpy_kit_stair.lap("kit_stair:208")
		lay_piers(tool, parts[0], parts[1], reach, size)
		LapSpy_kit_stair.lap("kit_stair:209")
		lay_newels(tool, parts[2], size)
		LapSpy_kit_stair.lap("kit_stair:210")
		if fallen != null:
			LapSpy_kit_stair.lap("kit_stair:211")
			lay_faces(tool, broken_cheeks(parts[1], reach, size))
	LapSpy_kit_stair.lap("kit_stair:212")
	if up and with_core:
		LapSpy_kit_stair.lap("kit_stair:213")
		lay_faces(tool, core_faces(kit, reach, size, fallen != null))
	LapSpy_kit_stair.lap("kit_stair:214")
	var engraved := engraved_edges(kit, size)
	LapSpy_kit_stair.lap("kit_stair:215")
	if fallen == null and with_core and not ledge and (engraved or has_tracery(kit, size, up)):
		LapSpy_kit_stair.lap("kit_stair:216")
		if not up:
			LapSpy_kit_stair.lap("kit_stair:217")
			tool.deindex()
		LapSpy_kit_stair.lap("kit_stair:218")
		if not engraved:
			LapSpy_kit_stair.lap("kit_stair:219")
			lay_tracery(tool, reach, size, up, up)
		LapSpy_kit_stair.lap("kit_stair:220")
		tread_inlays(tool, parts[0], reach, size, up, engraved)
	LapSpy_kit_stair.lap("kit_stair:221")
	return GpuReadback.made(tool)

static func has_tracery(kit: String, size: Vector2, up: bool) -> bool:
	LapSpy_kit_stair.lap("kit_stair:224")
	return people_of(kit) == "elven" and not kit.ends_with("_ruined") and room_for_sides(size) and run_of(size, up) >= 1.0

const LIGHT_STONE := Vector2(0.223, 0.036)
const JOINT := Vector2(93.5, 47.5) / 512.0

static func facet(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:230")
	tool.set_normal((d - b).cross(c - a).normalized())
	LapSpy_kit_stair.lap("kit_stair:231")
	tool.set_uv(uv)
	LapSpy_kit_stair.lap("kit_stair:232")
	for point: Vector3 in [a, b, c, a, c, d]:
		LapSpy_kit_stair.lap("kit_stair:233")
		tool.add_vertex(point)

static func moulding(tool: SurfaceTool, path: Array[Vector3], radii: Array[float], uv: Vector2, axis := Vector3.RIGHT, radial := false) -> void:
	LapSpy_kit_stair.lap("kit_stair:236")
	var previous: Array[Vector3] = []
	LapSpy_kit_stair.lap("kit_stair:237")
	for i: int in path.size():
		LapSpy_kit_stair.lap("kit_stair:238")
		var at := path[i]
		LapSpy_kit_stair.lap("kit_stair:239")
		var along := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		LapSpy_kit_stair.lap("kit_stair:240")
		var radius := radii[i]
		LapSpy_kit_stair.lap("kit_stair:241")
		var normal := Vector3(at.x, 0.0, at.z).normalized() if radial else axis
		LapSpy_kit_stair.lap("kit_stair:242")
		var side := normal * radius
		LapSpy_kit_stair.lap("kit_stair:243")
		var edge := normal.cross(along.normalized()) * radius
		LapSpy_kit_stair.lap("kit_stair:244")
		var ring: Array[Vector3] = [at + side, at + edge, at - side, at - edge]
		LapSpy_kit_stair.lap("kit_stair:245")
		if i == 0:
			LapSpy_kit_stair.lap("kit_stair:246")
			facet(tool, ring[3], ring[2], ring[1], ring[0], uv)
		else:
			LapSpy_kit_stair.lap("kit_stair:248")
			for k: int in 4:
				LapSpy_kit_stair.lap("kit_stair:249")
				var next := (k + 1) % 4
				LapSpy_kit_stair.lap("kit_stair:250")
				facet(tool, previous[k], previous[next], ring[next], ring[k], uv)
		LapSpy_kit_stair.lap("kit_stair:251")
		previous = ring
	LapSpy_kit_stair.lap("kit_stair:252")
	facet(tool, previous[0], previous[1], previous[2], previous[3], uv)

static func leaf_post(tool: SurfaceTool, root: Vector3, crown: Vector3) -> void:
	LapSpy_kit_stair.lap("kit_stair:255")
	var neck := crown - Vector3.UP * 0.15
	LapSpy_kit_stair.lap("kit_stair:256")
	var tip := crown + Vector3.UP * 0.17
	LapSpy_kit_stair.lap("kit_stair:257")
	moulding(tool, [root, root + Vector3.UP * 0.12, neck, crown, crown + Vector3.UP * 0.07, tip], [0.105, 0.087, 0.063, 0.11, 0.078, 0.006], LIGHT_STONE)
	LapSpy_kit_stair.lap("kit_stair:258")
	moulding(tool, [neck, neck + Vector3.UP * 0.055, neck + Vector3.UP * 0.09], [0.063, 0.105, 0.085], JOINT)
	LapSpy_kit_stair.lap("kit_stair:259")
	for sign_: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:260")
		var out := Vector3.BACK * sign_
		LapSpy_kit_stair.lap("kit_stair:261")
		moulding(tool, [crown, crown + out * 0.108 + Vector3.UP * 0.05, tip - Vector3.UP * 0.02], [0.026, 0.021, 0.012], LIGHT_STONE)

static func leaf_panel(tool: SurfaceTool, a: Vector3, b: Vector3, depth: float, axis := Vector3.RIGHT) -> void:
	LapSpy_kit_stair.lap("kit_stair:264")
	var stem := (a + b) * 0.5
	LapSpy_kit_stair.lap("kit_stair:265")
	var down := Vector3.DOWN * depth
	LapSpy_kit_stair.lap("kit_stair:266")
	var root := stem + down
	LapSpy_kit_stair.lap("kit_stair:267")
	moulding(tool, [root, stem + down * 0.63, stem], [0.046, 0.022, 0.016], LIGHT_STONE, axis)
	LapSpy_kit_stair.lap("kit_stair:268")
	for end: Vector3 in [a, b]:
		LapSpy_kit_stair.lap("kit_stair:269")
		var arm := end - stem
		LapSpy_kit_stair.lap("kit_stair:270")
		moulding(tool, [root, stem + arm * 0.13 + down * 0.70, stem + arm * 0.42 + down * 0.37, end], [0.03, 0.025, 0.023, 0.035], LIGHT_STONE, axis)
		LapSpy_kit_stair.lap("kit_stair:271")
		moulding(tool, [stem + arm * 0.30 + down * 0.49, stem + arm * 0.29 + down * 0.28, stem], [0.021, 0.016, 0.013], LIGHT_STONE, axis)

static func carved_rail(kit: String, kind: String, material: String, size: Vector2, up: bool, words: String, reach: float, door: bool) -> bool:
	LapSpy_kit_stair.lap("kit_stair:274")
	if reach <= 0.0 or not has_tracery(kit, size, up):
		LapSpy_kit_stair.lap("kit_stair:275")
		return false
	LapSpy_kit_stair.lap("kit_stair:276")
	var carved := TypedRead.arr(set_of("elven"), "carved_houses").has(kit)
	LapSpy_kit_stair.lap("kit_stair:277")
	if kind == "winding":
		LapSpy_kit_stair.lap("kit_stair:278")
		var full := WayShape.size(kind)
		LapSpy_kit_stair.lap("kit_stair:279")
		return carved and not door and material in ["stone", "wood"] and size.x >= full.x and size.y >= full.y
	LapSpy_kit_stair.lap("kit_stair:280")
	return kind == "stairs" and material == "wood" and (carved or words.contains("ornate stair")) and rail_run(size, up, reach, door) >= 1.0

static func spiral_balustrade(up: bool, reach: float, scale: float = 1.0) -> ArrayMesh:
	LapSpy_kit_stair.lap("kit_stair:283")
	var tool := SurfaceTool.new()
	LapSpy_kit_stair.lap("kit_stair:284")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_kit_stair.lap("kit_stair:285")
	var count := WayShape.winding_steps()
	LapSpy_kit_stair.lap("kit_stair:286")
	var turn := 1.0 if up else -1.0
	LapSpy_kit_stair.lap("kit_stair:287")
	var lift := Vector3.UP * 1.02 * scale
	LapSpy_kit_stair.lap("kit_stair:288")
	var shoes: Array[Vector3] = []
	LapSpy_kit_stair.lap("kit_stair:289")
	var crowns: Array[Vector3] = []
	LapSpy_kit_stair.lap("kit_stair:290")
	var widths: Array[float] = []
	LapSpy_kit_stair.lap("kit_stair:291")
	for i: int in range(1, count - 1):
		LapSpy_kit_stair.lap("kit_stair:292")
		var angle := (i + 0.5) * TAU / count
		LapSpy_kit_stair.lap("kit_stair:293")
		var tread := Vector3(turn * sin(angle), 0.0, -cos(angle)) * 1.4 + Vector3.UP * (turn * (i + 1) * reach / count)
		LapSpy_kit_stair.lap("kit_stair:294")
		if i == 1 or i == count - 2 or (i - 1) % 3 == 0:
			LapSpy_kit_stair.lap("kit_stair:295")
			leaf_post(tool, tread - Vector3.UP * 0.02, tread + lift)
		LapSpy_kit_stair.lap("kit_stair:296")
		if i > 1:
			LapSpy_kit_stair.lap("kit_stair:297")
			var axis := Vector3.UP.cross(tread - shoes[-1]).normalized()
			LapSpy_kit_stair.lap("kit_stair:298")
			leaf_panel(tool, crowns[-1], tread + lift, lift.y, axis)
		LapSpy_kit_stair.lap("kit_stair:299")
		shoes.append(tread)
		LapSpy_kit_stair.lap("kit_stair:300")
		crowns.append(tread + lift)
		LapSpy_kit_stair.lap("kit_stair:301")
		widths.append(0.065)
	LapSpy_kit_stair.lap("kit_stair:302")
	moulding(tool, shoes, widths, LIGHT_STONE, Vector3.RIGHT, true)
	LapSpy_kit_stair.lap("kit_stair:303")
	moulding(tool, crowns, widths, LIGHT_STONE, Vector3.RIGHT, true)
	LapSpy_kit_stair.lap("kit_stair:304")
	return GpuReadback.made(tool)

static func rail_run(size: Vector2, up: bool, reach: float, under_lid: bool) -> float:
	LapSpy_kit_stair.lap("kit_stair:307")
	var run := run_of(size, up)
	LapSpy_kit_stair.lap("kit_stair:308")
	if not under_lid:
		LapSpy_kit_stair.lap("kit_stair:309")
		return run
	LapSpy_kit_stair.lap("kit_stair:310")
	return run * (1.0 - LID_CLEARANCE / reach) if up and reach > LID_CLEARANCE else 0.0

static func balustrade(up: bool, reach: float, size: Vector2, under_lid := false, scale: float = 1.0) -> ArrayMesh:
	LapSpy_kit_stair.lap("kit_stair:313")
	if not room_for_sides(size) or rail_run(size, up, reach, under_lid) < 1.0:
		LapSpy_kit_stair.lap("kit_stair:314")
		return null
	LapSpy_kit_stair.lap("kit_stair:315")
	var tool := SurfaceTool.new()
	LapSpy_kit_stair.lap("kit_stair:316")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_kit_stair.lap("kit_stair:317")
	lay_tracery(tool, reach, size, up, false, under_lid, scale)
	LapSpy_kit_stair.lap("kit_stair:318")
	return GpuReadback.made(tool)

static func lay_tracery(tool: SurfaceTool, reach: float, size: Vector2, up: bool, cheeks: bool, under_lid := false, scale: float = 1.0) -> void:
	LapSpy_kit_stair.lap("kit_stair:321")
	var run := run_of(size, up)
	LapSpy_kit_stair.lap("kit_stair:322")
	var foot := Vector3(0.0, 0.0 if up else -reach, -size.y * 0.5 if up else size.y * 0.5)
	LapSpy_kit_stair.lap("kit_stair:323")
	var along := Vector3(0.0, reach / run, 1.0 if up else -1.0)
	LapSpy_kit_stair.lap("kit_stair:324")
	var span := rail_run(size, up, reach, under_lid) - 0.32
	LapSpy_kit_stair.lap("kit_stair:325")
	var panels := clampi(roundi(span / 0.68), 2, 10)
	LapSpy_kit_stair.lap("kit_stair:326")
	var half := (size.x - number("cheek", "wide")) * 0.5
	LapSpy_kit_stair.lap("kit_stair:327")
	var height := 1.02 * scale
	LapSpy_kit_stair.lap("kit_stair:328")
	var shoe := Vector3.UP * (number("cheek", "over") if cheeks else 0.0)
	LapSpy_kit_stair.lap("kit_stair:329")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:330")
		var start := foot + Vector3.RIGHT * half * side + along * 0.16
		LapSpy_kit_stair.lap("kit_stair:331")
		var end := start + along * span
		LapSpy_kit_stair.lap("kit_stair:332")
		var points: Array[Vector3] = []
		LapSpy_kit_stair.lap("kit_stair:333")
		var widths: Array[float] = []
		LapSpy_kit_stair.lap("kit_stair:334")
		for i: int in panels + 1:
			LapSpy_kit_stair.lap("kit_stair:335")
			var t := float(i) / panels
			LapSpy_kit_stair.lap("kit_stair:336")
			var sweep := 1.0 - 4.0 * t * (1.0 - t)
			LapSpy_kit_stair.lap("kit_stair:337")
			var at := start.lerp(end, t) + Vector3.UP * (height + sweep * 0.07)
			LapSpy_kit_stair.lap("kit_stair:338")
			points.append(at)
			LapSpy_kit_stair.lap("kit_stair:339")
			widths.append(0.055 + sweep * 0.02)
			LapSpy_kit_stair.lap("kit_stair:340")
			if i > 0:
				LapSpy_kit_stair.lap("kit_stair:341")
				leaf_panel(tool, points[i - 1], at, height - shoe.y + 0.07)
		LapSpy_kit_stair.lap("kit_stair:342")
		moulding(tool, points, widths, LIGHT_STONE)
		LapSpy_kit_stair.lap("kit_stair:343")
		leaf_post(tool, start - Vector3.UP * (0.16 * along.y), points[0])
		LapSpy_kit_stair.lap("kit_stair:344")
		leaf_post(tool, end - Vector3.UP * (0.16 * along.y), points[-1])
		LapSpy_kit_stair.lap("kit_stair:345")
		moulding(tool, [start + shoe, end + shoe], [minf(0.095, 0.16 * along.y + shoe.y), 0.095], LIGHT_STONE)

const GRANITE := Vector2(72.0, 72.0) / 1024.0

static func cut_lozenge(tool: SurfaceTool, centre: Vector3, across: Vector3, lift: Vector3, front: Vector3) -> void:
	LapSpy_kit_stair.lap("kit_stair:350")
	var corners: Array[Vector3] = [-across, -lift, across, lift]
	LapSpy_kit_stair.lap("kit_stair:351")
	for i: int in corners.size():
		LapSpy_kit_stair.lap("kit_stair:352")
		var a := corners[i]
		LapSpy_kit_stair.lap("kit_stair:353")
		var b := corners[(i + 1) % corners.size()]
		LapSpy_kit_stair.lap("kit_stair:354")
		var root := centre - front * 0.002
		LapSpy_kit_stair.lap("kit_stair:355")
		facet(tool, centre + a, centre + b, root + b * 0.84, root + a * 0.84, GRANITE)
		LapSpy_kit_stair.lap("kit_stair:356")
		facet(tool, root + a * 0.84, root + b * 0.84, centre + b * 0.68, centre + a * 0.68, GRANITE)
	LapSpy_kit_stair.lap("kit_stair:357")
	facet(tool, centre - across * 0.34, centre - lift * 0.34, centre + across * 0.34, centre + lift * 0.34, GRANITE)

static func tread_inlays(tool: SurfaceTool, step: Mesh, reach: float, size: Vector2, up: bool, engraved: bool) -> void:
	LapSpy_kit_stair.lap("kit_stair:360")
	var run := run_of(size, up)
	LapSpy_kit_stair.lap("kit_stair:361")
	var count := steps(reach, run)
	LapSpy_kit_stair.lap("kit_stair:362")
	var tread := run / count
	LapSpy_kit_stair.lap("kit_stair:363")
	var rise := reach / count
	LapSpy_kit_stair.lap("kit_stair:364")
	var front := Vector3.FORWARD if up else Vector3.BACK
	LapSpy_kit_stair.lap("kit_stair:365")
	var part := step.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:366")
	var nose := tread * number("in_rooms", "nose") / (part.size.z - number("in_rooms", "nose"))
	LapSpy_kit_stair.lap("kit_stair:367")
	var shoulder := size.x * 0.5 - number("cheek", "wide") - 0.07
	LapSpy_kit_stair.lap("kit_stair:368")
	for i: int in count if up else count - 1:
		LapSpy_kit_stair.lap("kit_stair:369")
		var edge := start_of(size, up) + (i if up else i + 1) * tread
		LapSpy_kit_stair.lap("kit_stair:370")
		var at := Vector3(0.0, rise * (i + 1) * (1.0 if up else -1.0), edge)
		LapSpy_kit_stair.lap("kit_stair:371")
		var face := at + front * (nose + 0.003) - Vector3.UP * (rise * 0.59)
		LapSpy_kit_stair.lap("kit_stair:372")
		var across := Vector3.RIGHT if up else Vector3.LEFT
		LapSpy_kit_stair.lap("kit_stair:373")
		if engraved:
			LapSpy_kit_stair.lap("kit_stair:374")
			for side: float in [-1.0, 1.0]:
				LapSpy_kit_stair.lap("kit_stair:375")
				var mark := at + across * (side * (shoulder - 0.15)) + Vector3.UP * 0.003 - front * (tread * 0.44)
				LapSpy_kit_stair.lap("kit_stair:376")
				var point := Vector3.BACK * (tread * 0.24)
				LapSpy_kit_stair.lap("kit_stair:377")
				facet(tool, mark - Vector3.RIGHT * 0.045, mark - point, mark + Vector3.RIGHT * 0.045, mark + point, Vector2(80.0, 80.0) / 1024.0)
				LapSpy_kit_stair.lap("kit_stair:378")
				for offset: float in [0.075, 0.225]:
					LapSpy_kit_stair.lap("kit_stair:379")
					cut_lozenge(tool, face + across * (side * (shoulder - offset)), across * 0.075, Vector3.UP * (rise * 0.28), front)
			LapSpy_kit_stair.lap("kit_stair:380")
			continue
		LapSpy_kit_stair.lap("kit_stair:381")
		var leaf := Vector3.UP * (rise * 0.21)
		LapSpy_kit_stair.lap("kit_stair:382")
		facet(tool, face - across * 0.075, face - leaf, face + across * 0.075, face + leaf, JOINT)
		LapSpy_kit_stair.lap("kit_stair:383")
		for side: float in [-1.0, 1.0]:
			LapSpy_kit_stair.lap("kit_stair:384")
			var mid := face + across * (side * (shoulder + 0.085) * 0.5)
			LapSpy_kit_stair.lap("kit_stair:385")
			var wing := across * ((shoulder - 0.085) * 0.5)
			LapSpy_kit_stair.lap("kit_stair:386")
			facet(tool, mid - wing, mid - leaf * 0.35, mid + wing, mid + leaf * 0.35, JOINT)
			LapSpy_kit_stair.lap("kit_stair:387")
			var top := at + Vector3.RIGHT * (side * shoulder) + Vector3.UP * 0.003 - front * (tread * 0.44)
			LapSpy_kit_stair.lap("kit_stair:388")
			var tip := Vector3.BACK * (tread * 0.31)
			LapSpy_kit_stair.lap("kit_stair:389")
			facet(tool, top - Vector3.RIGHT * 0.04, top - tip, top + Vector3.RIGHT * 0.04, top + tip, JOINT)

static func core_width(size: Vector2) -> float:
	LapSpy_kit_stair.lap("kit_stair:392")
	return size.x - 0.12 if closed_sides(size, true) else size.x - 0.26

static func core_run(size: Vector2) -> float:
	LapSpy_kit_stair.lap("kit_stair:395")
	return run_of(size, true) - 0.02

static func core_patch(kit: String) -> Dictionary:
	LapSpy_kit_stair.lap("kit_stair:398")
	var row := TypedRead.dict(set_of(people_of(kit)), "core")
	LapSpy_kit_stair.lap("kit_stair:399")
	var side := TypedRead.num(row, "side")
	LapSpy_kit_stair.lap("kit_stair:400")
	var metre := TypedRead.num(row, "metre")
	LapSpy_kit_stair.lap("kit_stair:401")
	var patches := TypedRead.arr(row, "patches")
	LapSpy_kit_stair.lap("kit_stair:402")
	var found: Array[Vector2] = []
	LapSpy_kit_stair.lap("kit_stair:403")
	for patch: Variant in patches:
		LapSpy_kit_stair.lap("kit_stair:404")
		found.append(Vector2(float((patch as Array)[0]), float((patch as Array)[1])) / side)
	LapSpy_kit_stair.lap("kit_stair:405")
	var first: Array = patches[0]
	LapSpy_kit_stair.lap("kit_stair:406")
	var wide := float(first[2]) / metre
	LapSpy_kit_stair.lap("kit_stair:407")
	var high := float(first[3]) / metre
	LapSpy_kit_stair.lap("kit_stair:408")
	var block := Vector2(wide, high)
	LapSpy_kit_stair.lap("kit_stair:409")
	var given := TypedRead.arr(row, "block")
	LapSpy_kit_stair.lap("kit_stair:410")
	if given.size() == 2:
		LapSpy_kit_stair.lap("kit_stair:411")
		block = Vector2(float(given[0]), float(given[1]))
	LapSpy_kit_stair.lap("kit_stair:412")
	var joint := TypedRead.dict(row, "joint")
	LapSpy_kit_stair.lap("kit_stair:413")
	var mortar: Array = TypedRead.arr(joint, "patch")
	LapSpy_kit_stair.lap("kit_stair:414")
	var joints := {}
	LapSpy_kit_stair.lap("kit_stair:415")
	if mortar.size() == 4:
		LapSpy_kit_stair.lap("kit_stair:416")
		var at: Array[Vector2] = [Vector2(float(mortar[0]), float(mortar[1])) / side]
		LapSpy_kit_stair.lap("kit_stair:417")
		joints = {"from": at, "spread": Vector2(float(mortar[2]), float(mortar[3])) / side, "wide": TypedRead.num(joint, "wide")}
	LapSpy_kit_stair.lap("kit_stair:418")
	return {"from": found, "spread": Vector2(wide, high) * metre / side, "size": block, "joint": joints}

static func core_cells(kit: String, reach: float, size: Vector2) -> Array[Dictionary]:
	LapSpy_kit_stair.lap("kit_stair:421")
	var cell: Vector2 = core_patch(kit)["size"]
	LapSpy_kit_stair.lap("kit_stair:422")
	var start := start_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:423")
	var end := start + core_run(size)
	LapSpy_kit_stair.lap("kit_stair:424")
	var slope := reach / run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:425")
	var found: Array[Dictionary] = []
	LapSpy_kit_stair.lap("kit_stair:426")
	for course: int in ceili(slope * core_run(size) / cell.y - 0.001):
		LapSpy_kit_stair.lap("kit_stair:427")
		var y0 := course * cell.y
		LapSpy_kit_stair.lap("kit_stair:428")
		var shift := cell.x * 0.5 if course % 2 == 1 else 0.0
		LapSpy_kit_stair.lap("kit_stair:429")
		for column: int in ceili((end - start + shift) / cell.x - 0.001):
			LapSpy_kit_stair.lap("kit_stair:430")
			var z0 := start - shift + column * cell.x
			LapSpy_kit_stair.lap("kit_stair:431")
			var shape := clipped([Vector2(maxf(z0, start), y0), Vector2(minf(z0 + cell.x, end), y0), Vector2(minf(z0 + cell.x, end), y0 + cell.y), Vector2(maxf(z0, start), y0 + cell.y)], start, slope)
			LapSpy_kit_stair.lap("kit_stair:432")
			if shape.size() >= 3:
				LapSpy_kit_stair.lap("kit_stair:433")
				found.append({"shape": shape, "z": z0, "y": y0, "index": column + course * 2})
	LapSpy_kit_stair.lap("kit_stair:434")
	return found

static func clipped(shape: Array[Vector2], start: float, slope: float) -> Array[Vector2]:
	LapSpy_kit_stair.lap("kit_stair:437")
	var kept: Array[Vector2] = []
	LapSpy_kit_stair.lap("kit_stair:438")
	for i: int in shape.size():
		LapSpy_kit_stair.lap("kit_stair:439")
		var a := shape[i]
		LapSpy_kit_stair.lap("kit_stair:440")
		var b := shape[(i + 1) % shape.size()]
		LapSpy_kit_stair.lap("kit_stair:441")
		var in_a := slope * (a.x - start) - a.y
		LapSpy_kit_stair.lap("kit_stair:442")
		var in_b := slope * (b.x - start) - b.y
		LapSpy_kit_stair.lap("kit_stair:443")
		if in_a >= 0.0:
			LapSpy_kit_stair.lap("kit_stair:444")
			kept.append(a)
		LapSpy_kit_stair.lap("kit_stair:445")
		if (in_a >= 0.0) != (in_b >= 0.0):
			LapSpy_kit_stair.lap("kit_stair:446")
			kept.append(a.lerp(b, in_a / (in_a - in_b)))
	LapSpy_kit_stair.lap("kit_stair:447")
	var area := 0.0
	LapSpy_kit_stair.lap("kit_stair:448")
	for i: int in kept.size():
		LapSpy_kit_stair.lap("kit_stair:449")
		area += kept[i].x * kept[(i + 1) % kept.size()].y - kept[(i + 1) % kept.size()].x * kept[i].y
	LapSpy_kit_stair.lap("kit_stair:450")
	return kept if absf(area) > 0.0002 else ([] as Array[Vector2])

static func core_faces(kit: String, reach: float, size: Vector2, chipped: bool = false) -> Dictionary:
	LapSpy_kit_stair.lap("kit_stair:453")
	var patch := core_patch(kit)
	LapSpy_kit_stair.lap("kit_stair:454")
	var cell: Vector2 = patch["size"]
	LapSpy_kit_stair.lap("kit_stair:455")
	var held := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "order": PackedInt32Array(), "joints_from": 0}
	LapSpy_kit_stair.lap("kit_stair:456")
	var half := core_width(size) / 2.0
	LapSpy_kit_stair.lap("kit_stair:457")
	var start := start_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:458")
	var deep := core_run(size)
	LapSpy_kit_stair.lap("kit_stair:459")
	var slope := reach / run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:460")
	var top := slope * deep
	LapSpy_kit_stair.lap("kit_stair:461")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:462")
		for one: Dictionary in core_cells(kit, reach, size):
			LapSpy_kit_stair.lap("kit_stair:463")
			var shape: Array[Vector2] = one["shape"]
			LapSpy_kit_stair.lap("kit_stair:464")
			var corners: Array[Vector3] = []
			LapSpy_kit_stair.lap("kit_stair:465")
			var coords: Array[Vector2] = []
			LapSpy_kit_stair.lap("kit_stair:466")
			for at: Vector2 in shape:
				LapSpy_kit_stair.lap("kit_stair:467")
				corners.append(Vector3(side * half, at.y, at.x))
				LapSpy_kit_stair.lap("kit_stair:468")
				coords.append(Vector2((at.x - float(one["z"])) / cell.x, (at.y - float(one["y"])) / cell.y))
			LapSpy_kit_stair.lap("kit_stair:469")
			if chipped and chips(int(one["index"]), side):
				LapSpy_kit_stair.lap("kit_stair:470")
				lay_chip(held, patch, corners, coords, side, int(one["index"]))
			else:
				LapSpy_kit_stair.lap("kit_stair:472")
				put_face(held, patch, corners, coords, Vector3(side, 0.0, 0.0), int(one["index"]))
	LapSpy_kit_stair.lap("kit_stair:473")
	var length := Vector2(deep, top).length()
	LapSpy_kit_stair.lap("kit_stair:474")
	var lean := Vector3(0.0, top, deep) / length
	LapSpy_kit_stair.lap("kit_stair:475")
	var lift := Vector3(0.0, deep, -top) / length
	LapSpy_kit_stair.lap("kit_stair:476")
	for column: int in ceili(length / cell.x - 0.001):
		LapSpy_kit_stair.lap("kit_stair:477")
		var u0 := column * cell.x
		LapSpy_kit_stair.lap("kit_stair:478")
		var u1 := minf(u0 + cell.x, length)
		LapSpy_kit_stair.lap("kit_stair:479")
		for strip: int in ceili(half * 2.0 / cell.y - 0.001):
			LapSpy_kit_stair.lap("kit_stair:480")
			var w0 := -half + strip * cell.y
			LapSpy_kit_stair.lap("kit_stair:481")
			var w1 := minf(w0 + cell.y, half)
			LapSpy_kit_stair.lap("kit_stair:482")
			var corners: Array[Vector3] = []
			LapSpy_kit_stair.lap("kit_stair:483")
			var coords: Array[Vector2] = []
			LapSpy_kit_stair.lap("kit_stair:484")
			for at: Vector2 in [Vector2(u0, w0), Vector2(u1, w0), Vector2(u1, w1), Vector2(u0, w1)]:
				LapSpy_kit_stair.lap("kit_stair:485")
				corners.append(Vector3(at.y, 0.0, start) + lean * at.x)
				LapSpy_kit_stair.lap("kit_stair:486")
				coords.append(Vector2((at.x - u0) / cell.x, (at.y - w0) / cell.y))
			LapSpy_kit_stair.lap("kit_stair:487")
			put_face(held, patch, corners, coords, lift, column + strip * 2)
	LapSpy_kit_stair.lap("kit_stair:488")
	wall_face(held, patch, Vector3(-half, 0.0, start + deep), Vector3.RIGHT, half * 2.0, top, Vector3.BACK)
	LapSpy_kit_stair.lap("kit_stair:489")
	held["joints_from"] = (held["order"] as PackedInt32Array).size()
	LapSpy_kit_stair.lap("kit_stair:490")
	var joint: Dictionary = patch["joint"]
	LapSpy_kit_stair.lap("kit_stair:491")
	if not joint.is_empty():
		LapSpy_kit_stair.lap("kit_stair:492")
		lay_joints(held, joint, cell, half, start, deep, slope)
	LapSpy_kit_stair.lap("kit_stair:493")
	return held

static func chips(index: int, side: float) -> bool:
	LapSpy_kit_stair.lap("kit_stair:496")
	var rule := TypedRead.dict(TypedRead.dict(table(), "broken"), "chip")
	LapSpy_kit_stair.lap("kit_stair:497")
	return posmod(index + (0 if side < 0.0 else 2), int(TypedRead.num(rule, "every"))) == int(TypedRead.num(rule, "from"))

static func lay_chip(held: Dictionary, patch: Dictionary, corners: Array[Vector3], coords: Array[Vector2], side: float, index: int) -> void:
	LapSpy_kit_stair.lap("kit_stair:500")
	var deep := Vector3(side * TypedRead.num(TypedRead.dict(TypedRead.dict(table(), "broken"), "chip"), "deep"), 0.0, 0.0)
	LapSpy_kit_stair.lap("kit_stair:501")
	var sunk: Array[Vector3] = []
	LapSpy_kit_stair.lap("kit_stair:502")
	var middle := Vector3.ZERO
	LapSpy_kit_stair.lap("kit_stair:503")
	for corner: Vector3 in corners:
		LapSpy_kit_stair.lap("kit_stair:504")
		sunk.append(corner - deep)
		LapSpy_kit_stair.lap("kit_stair:505")
		middle += corner / corners.size()
	LapSpy_kit_stair.lap("kit_stair:506")
	put_face(held, patch, sunk, coords, Vector3(side, 0.0, 0.0), index)
	LapSpy_kit_stair.lap("kit_stair:507")
	for i: int in corners.size():
		LapSpy_kit_stair.lap("kit_stair:508")
		var a := corners[i]
		LapSpy_kit_stair.lap("kit_stair:509")
		var b := corners[(i + 1) % corners.size()]
		LapSpy_kit_stair.lap("kit_stair:510")
		var across := Vector3.RIGHT.cross(b - a).normalized()
		LapSpy_kit_stair.lap("kit_stair:511")
		if across.dot(middle - a) < 0.0:
			LapSpy_kit_stair.lap("kit_stair:512")
			across = -across
		LapSpy_kit_stair.lap("kit_stair:513")
		var rim: Array[Vector3] = [a, b, b - deep, a - deep]
		LapSpy_kit_stair.lap("kit_stair:514")
		var lip: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 0.25), Vector2(0.0, 0.25)]
		LapSpy_kit_stair.lap("kit_stair:515")
		put_face(held, patch, rim, lip, across, index + 1)

static func wall_face(held: Dictionary, patch: Dictionary, origin: Vector3, across: Vector3, length: float, top: float, normal: Vector3) -> void:
	LapSpy_kit_stair.lap("kit_stair:518")
	var cell: Vector2 = patch["size"]
	LapSpy_kit_stair.lap("kit_stair:519")
	for column: int in ceili(length / cell.x - 0.001):
		LapSpy_kit_stair.lap("kit_stair:520")
		var x0 := column * cell.x
		LapSpy_kit_stair.lap("kit_stair:521")
		var x1 := minf(x0 + cell.x, length)
		LapSpy_kit_stair.lap("kit_stair:522")
		for course: int in ceili(top / cell.y - 0.001):
			LapSpy_kit_stair.lap("kit_stair:523")
			var y0 := course * cell.y
			LapSpy_kit_stair.lap("kit_stair:524")
			var y1 := minf(y0 + cell.y, top)
			LapSpy_kit_stair.lap("kit_stair:525")
			var corners: Array[Vector3] = []
			LapSpy_kit_stair.lap("kit_stair:526")
			var coords: Array[Vector2] = []
			LapSpy_kit_stair.lap("kit_stair:527")
			for at: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
				LapSpy_kit_stair.lap("kit_stair:528")
				corners.append(origin + across * at.x + Vector3.UP * at.y)
				LapSpy_kit_stair.lap("kit_stair:529")
				coords.append(Vector2((at.x - x0) / cell.x, (at.y - y0) / cell.y))
			LapSpy_kit_stair.lap("kit_stair:530")
			put_face(held, patch, corners, coords, normal, column + course)

static func lay_ledge(tool: SurfaceTool, kit: String, cheek: Mesh, up: bool, reach: float, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:533")
	var patch := core_patch(kit)
	LapSpy_kit_stair.lap("kit_stair:534")
	var held := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "order": PackedInt32Array()}
	LapSpy_kit_stair.lap("kit_stair:535")
	var base := 0.0 if up else -reach
	LapSpy_kit_stair.lap("kit_stair:536")
	var cap := base + reach + number("ledge", "balustrade") - cheek.get_aabb().end.y
	LapSpy_kit_stair.lap("kit_stair:537")
	var height := cap + cheek.get_aabb().position.y - base
	LapSpy_kit_stair.lap("kit_stair:538")
	var start := start_of(size, up) + 0.01
	LapSpy_kit_stair.lap("kit_stair:539")
	var run := run_of(size, up) - 0.02
	LapSpy_kit_stair.lap("kit_stair:540")
	var wide := number("ledge", "body")
	LapSpy_kit_stair.lap("kit_stair:541")
	var count := ceili(run / number("cheek", "unit"))
	LapSpy_kit_stair.lap("kit_stair:542")
	var turned := Basis(Vector3.BACK * (run / count), Vector3.UP, Vector3.LEFT)
	LapSpy_kit_stair.lap("kit_stair:543")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:544")
		var x := side * (size.x - number("cheek", "wide")) / 2.0
		LapSpy_kit_stair.lap("kit_stair:545")
		for i: int in count:
			LapSpy_kit_stair.lap("kit_stair:546")
			GpuReadback.append(tool, cheek, 0, Transform3D(turned, Vector3(x, cap, start + run * (i + 0.5) / count)))
		LapSpy_kit_stair.lap("kit_stair:547")
		var foot := Vector3(x - wide / 2.0, base, start)
		LapSpy_kit_stair.lap("kit_stair:548")
		wall_face(held, patch, foot, Vector3.BACK, run, height, Vector3.LEFT)
		LapSpy_kit_stair.lap("kit_stair:549")
		wall_face(held, patch, foot + Vector3.RIGHT * wide, Vector3.BACK, run, height, Vector3.RIGHT)
		LapSpy_kit_stair.lap("kit_stair:550")
		wall_face(held, patch, foot, Vector3.RIGHT, wide, height, Vector3.FORWARD)
		LapSpy_kit_stair.lap("kit_stair:551")
		wall_face(held, patch, foot + Vector3.BACK * run, Vector3.RIGHT, wide, height, Vector3.BACK)
	LapSpy_kit_stair.lap("kit_stair:552")
	lay_faces(tool, held)

static func lay_joints(held: Dictionary, joint: Dictionary, cell: Vector2, half: float, start: float, deep: float, slope: float) -> void:
	LapSpy_kit_stair.lap("kit_stair:555")
	var wide: float = joint["wide"]
	LapSpy_kit_stair.lap("kit_stair:556")
	var mortar := {"from": joint["from"], "spread": joint["spread"]}
	LapSpy_kit_stair.lap("kit_stair:557")
	var strips: Array[Rect2] = []
	LapSpy_kit_stair.lap("kit_stair:558")
	for course: int in ceili(slope * deep / cell.y - 0.001):
		LapSpy_kit_stair.lap("kit_stair:559")
		var y0 := course * cell.y
		LapSpy_kit_stair.lap("kit_stair:560")
		if course > 0:
			LapSpy_kit_stair.lap("kit_stair:561")
			strips.append(Rect2(start, y0 - wide / 2.0, deep, wide))
		LapSpy_kit_stair.lap("kit_stair:562")
		var shift := cell.x * 0.5 if course % 2 == 1 else 0.0
		LapSpy_kit_stair.lap("kit_stair:563")
		for column: int in range(1, ceili((deep + shift) / cell.x - 0.001) + 1):
			LapSpy_kit_stair.lap("kit_stair:564")
			var at := column * cell.x - shift
			LapSpy_kit_stair.lap("kit_stair:565")
			if at > wide and at < deep - wide:
				LapSpy_kit_stair.lap("kit_stair:566")
				strips.append(Rect2(start + at - wide / 2.0, y0, wide, cell.y))
	LapSpy_kit_stair.lap("kit_stair:567")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:568")
		for strip: Rect2 in strips:
			LapSpy_kit_stair.lap("kit_stair:569")
			var shape := clipped([strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)], start, slope)
			LapSpy_kit_stair.lap("kit_stair:570")
			if shape.size() < 3:
				LapSpy_kit_stair.lap("kit_stair:571")
				continue
			LapSpy_kit_stair.lap("kit_stair:572")
			var corners: Array[Vector3] = []
			LapSpy_kit_stair.lap("kit_stair:573")
			var coords: Array[Vector2] = []
			LapSpy_kit_stair.lap("kit_stair:574")
			for at: Vector2 in shape:
				LapSpy_kit_stair.lap("kit_stair:575")
				corners.append(Vector3(side * (half + 0.004), at.y, at.x))
				LapSpy_kit_stair.lap("kit_stair:576")
				coords.append(Vector2(0.5, 0.5))
			LapSpy_kit_stair.lap("kit_stair:577")
			put_face(held, mortar, corners, coords, Vector3(side, 0.0, 0.0), 0)

static func put_face(held: Dictionary, patch: Dictionary, corners: Array[Vector3], coords: Array[Vector2], normal: Vector3, index: int) -> void:
	LapSpy_kit_stair.lap("kit_stair:580")
	var points: PackedVector3Array = held["points"]
	LapSpy_kit_stair.lap("kit_stair:581")
	var normals: PackedVector3Array = held["normals"]
	LapSpy_kit_stair.lap("kit_stair:582")
	var uvs: PackedVector2Array = held["uvs"]
	LapSpy_kit_stair.lap("kit_stair:583")
	var order: PackedInt32Array = held["order"]
	LapSpy_kit_stair.lap("kit_stair:584")
	var rects: Array[Vector2] = patch["from"]
	LapSpy_kit_stair.lap("kit_stair:585")
	var from: Vector2 = rects[index % rects.size()]
	LapSpy_kit_stair.lap("kit_stair:586")
	var spread: Vector2 = patch["spread"]
	LapSpy_kit_stair.lap("kit_stair:587")
	var flip := floori(float(index) / rects.size()) % 2 == 1
	LapSpy_kit_stair.lap("kit_stair:588")
	var base := points.size()
	LapSpy_kit_stair.lap("kit_stair:589")
	for k: int in corners.size():
		LapSpy_kit_stair.lap("kit_stair:590")
		points.append(corners[k])
		LapSpy_kit_stair.lap("kit_stair:591")
		normals.append(normal)
		LapSpy_kit_stair.lap("kit_stair:592")
		uvs.append(Vector2(from.x + (1.0 - coords[k].x if flip else coords[k].x) * spread.x, from.y + spread.y - coords[k].y * spread.y))
	LapSpy_kit_stair.lap("kit_stair:593")
	for k: int in range(1, corners.size() - 1):
		LapSpy_kit_stair.lap("kit_stair:594")
		var tri := [base, base + k, base + k + 1]
		LapSpy_kit_stair.lap("kit_stair:595")
		if (points[tri[1]] - points[tri[0]]).cross(points[tri[2]] - points[tri[0]]).dot(normal) > 0.0:
			LapSpy_kit_stair.lap("kit_stair:596")
			tri.reverse()
		LapSpy_kit_stair.lap("kit_stair:597")
		order.append_array(PackedInt32Array(tri))
	LapSpy_kit_stair.lap("kit_stair:598")
	held["points"] = points
	LapSpy_kit_stair.lap("kit_stair:599")
	held["normals"] = normals
	LapSpy_kit_stair.lap("kit_stair:600")
	held["uvs"] = uvs
	LapSpy_kit_stair.lap("kit_stair:601")
	held["order"] = order

static func lay_faces(tool: SurfaceTool, held: Dictionary) -> void:
	LapSpy_kit_stair.lap("kit_stair:604")
	var points: PackedVector3Array = held["points"]
	LapSpy_kit_stair.lap("kit_stair:605")
	var normals: PackedVector3Array = held["normals"]
	LapSpy_kit_stair.lap("kit_stair:606")
	var uvs: PackedVector2Array = held["uvs"]
	LapSpy_kit_stair.lap("kit_stair:607")
	tool.deindex()
	LapSpy_kit_stair.lap("kit_stair:608")
	for at: int in held["order"]:
		LapSpy_kit_stair.lap("kit_stair:609")
		tool.set_normal(normals[at])
		LapSpy_kit_stair.lap("kit_stair:610")
		tool.set_uv(uvs[at])
		LapSpy_kit_stair.lap("kit_stair:611")
		tool.add_vertex(points[at])

static func lay_steps(tool: SurfaceTool, part: Mesh, up: bool, reach: float, size: Vector2, fallen: Mesh = null) -> void:
	LapSpy_kit_stair.lap("kit_stair:614")
	var run := run_of(size, up)
	LapSpy_kit_stair.lap("kit_stair:615")
	var count := steps(reach, run)
	LapSpy_kit_stair.lap("kit_stair:616")
	var tread := run / count
	LapSpy_kit_stair.lap("kit_stair:617")
	var rise := reach / count
	LapSpy_kit_stair.lap("kit_stair:618")
	var box := part.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:619")
	var nose := number("in_rooms", "nose")
	LapSpy_kit_stair.lap("kit_stair:620")
	var deep := tread / (box.size.z - nose)
	LapSpy_kit_stair.lap("kit_stair:621")
	var stretch := Basis.from_scale(Vector3((size.x - 0.2) / box.size.x, rise / box.size.y, deep))
	LapSpy_kit_stair.lap("kit_stair:622")
	var facing := Basis(Vector3.UP, PI) if up else Basis.IDENTITY
	LapSpy_kit_stair.lap("kit_stair:623")
	var front := (box.end.z - nose) * deep
	LapSpy_kit_stair.lap("kit_stair:624")
	for i: int in count if up else count - 1:
		LapSpy_kit_stair.lap("kit_stair:625")
		var edge := start_of(size, up) + (i if up else i + 1) * tread
		LapSpy_kit_stair.lap("kit_stair:626")
		var at := Vector3(0.0, (i + 1) * rise if up else -(i + 1) * rise, edge + (front if up else -front))
		LapSpy_kit_stair.lap("kit_stair:627")
		GpuReadback.append(tool, fallen if fallen != null and broken_tread(i, count, up) else part, 0, Transform3D(facing * stretch, at))

static func lay_loose(tool: SurfaceTool, part: Mesh, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:630")
	var box := part.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:631")
	for stone: Array in TypedRead.arr(TypedRead.dict(table(), "broken"), "stones"):
		LapSpy_kit_stair.lap("kit_stair:632")
		var held := Vector3(TypedRead.num_of(stone[2]), TypedRead.num_of(stone[3]), TypedRead.num_of(stone[4]))
		LapSpy_kit_stair.lap("kit_stair:633")
		var basis := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(stone[5]))) * Basis.from_scale(held / box.size)
		LapSpy_kit_stair.lap("kit_stair:634")
		var at := Vector3(TypedRead.num_of(stone[0]), held.y / 2.0, start_of(size, true) + TypedRead.num_of(stone[1]))
		LapSpy_kit_stair.lap("kit_stair:635")
		GpuReadback.append(tool, part, 0, Transform3D(basis, at - basis * box.get_center()))

static func cheek_span(part: Mesh, reach: float, size: Vector2) -> Vector2:
	LapSpy_kit_stair.lap("kit_stair:638")
	var run := run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:639")
	var slope := Vector2(run, reach).normalized()
	LapSpy_kit_stair.lap("kit_stair:640")
	var box := part.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:641")
	var first := number("newel", "scale") * 0.2
	LapSpy_kit_stair.lap("kit_stair:642")
	return Vector2(first, minf(run * (1.0 - (number("cheek", "over") + box.end.y / slope.x) / reach), run + box.position.y * slope.y))

static func cheek_places(part: Mesh, reach: float, size: Vector2, side: float) -> Array[Transform3D]:
	LapSpy_kit_stair.lap("kit_stair:645")
	var run := run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:646")
	var slope := Vector2(run, reach).normalized()
	LapSpy_kit_stair.lap("kit_stair:647")
	var span := cheek_span(part, reach, size)
	LapSpy_kit_stair.lap("kit_stair:648")
	var found: Array[Transform3D] = []
	LapSpy_kit_stair.lap("kit_stair:649")
	if span.y <= span.x:
		LapSpy_kit_stair.lap("kit_stair:650")
		return found
	LapSpy_kit_stair.lap("kit_stair:651")
	var length := (span.y - span.x) / slope.x
	LapSpy_kit_stair.lap("kit_stair:652")
	var count := maxi(1, ceili(length / (number("cheek", "unit") * 1.1) - 0.001))
	LapSpy_kit_stair.lap("kit_stair:653")
	var along := Vector3(0.0, slope.y, slope.x)
	LapSpy_kit_stair.lap("kit_stair:654")
	var turned := Basis(along * (length / count), Vector3(0.0, slope.x, -slope.y), Vector3.LEFT)
	LapSpy_kit_stair.lap("kit_stair:655")
	for i: int in count:
		LapSpy_kit_stair.lap("kit_stair:656")
		var z := span.x + (span.y - span.x) * (i + 0.5) / count
		LapSpy_kit_stair.lap("kit_stair:657")
		found.append(Transform3D(turned, Vector3(side * (size.x - number("cheek", "wide")) / 2.0, z * reach / run + number("cheek", "over"), start_of(size, true) + z)))
	LapSpy_kit_stair.lap("kit_stair:658")
	return found

static func lay_cheeks(tool: SurfaceTool, part: Mesh, reach: float, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:661")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:662")
		for place: Transform3D in cheek_places(part, reach, size, side):
			LapSpy_kit_stair.lap("kit_stair:663")
			GpuReadback.append(tool, part, 0, place)

static func parapet_gaps(part: Mesh, reach: float, size: Vector2, side: float) -> Array[Vector2]:
	LapSpy_kit_stair.lap("kit_stair:666")
	var run := run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:667")
	var count := steps(reach, run)
	LapSpy_kit_stair.lap("kit_stair:668")
	var widths := TypedRead.arr(TypedRead.dict(table(), "broken"), "gaps")
	LapSpy_kit_stair.lap("kit_stair:669")
	var span := cheek_span(part, reach, size)
	LapSpy_kit_stair.lap("kit_stair:670")
	var found: Array[Vector2] = []
	LapSpy_kit_stair.lap("kit_stair:671")
	var ordinal := 0 if side < 0.0 else 1
	LapSpy_kit_stair.lap("kit_stair:672")
	for i: int in count:
		LapSpy_kit_stair.lap("kit_stair:673")
		if not broken_tread(i, count, true):
			LapSpy_kit_stair.lap("kit_stair:674")
			continue
		LapSpy_kit_stair.lap("kit_stair:675")
		var half := TypedRead.num_of(widths[ordinal % widths.size()]) * run / count / 2.0
		LapSpy_kit_stair.lap("kit_stair:676")
		ordinal += 1
		LapSpy_kit_stair.lap("kit_stair:677")
		var at := (i + 0.5) * run / count
		LapSpy_kit_stair.lap("kit_stair:678")
		var gap := Vector2(maxf(at - half, span.x + 0.25), minf(at + half, span.y - 0.2))
		LapSpy_kit_stair.lap("kit_stair:679")
		if half > 0.0 and gap.y - gap.x > 0.15:
			LapSpy_kit_stair.lap("kit_stair:680")
			found.append(gap)
	LapSpy_kit_stair.lap("kit_stair:681")
	return found

static func broken_cheeks(part: Mesh, reach: float, size: Vector2) -> Dictionary:
	LapSpy_kit_stair.lap("kit_stair:684")
	var held := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array(), "order": PackedInt32Array()}
	LapSpy_kit_stair.lap("kit_stair:685")
	var arrays := GpuReadback.arrays(part, 0)
	LapSpy_kit_stair.lap("kit_stair:686")
	var grade := reach / run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:687")
	var base := Vector2(start_of(size, true), number("cheek", "over"))
	LapSpy_kit_stair.lap("kit_stair:688")
	var lean := TypedRead.num(TypedRead.dict(table(), "broken"), "lean")
	LapSpy_kit_stair.lap("kit_stair:689")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:690")
		var places := cheek_places(part, reach, size, side)
		LapSpy_kit_stair.lap("kit_stair:691")
		if places.is_empty():
			LapSpy_kit_stair.lap("kit_stair:692")
			continue
		LapSpy_kit_stair.lap("kit_stair:693")
		var cuts: Array[Vector2] = []
		LapSpy_kit_stair.lap("kit_stair:694")
		for gap: Vector2 in parapet_gaps(part, reach, size, side):
			LapSpy_kit_stair.lap("kit_stair:695")
			for edge: float in [gap.x, gap.y]:
				LapSpy_kit_stair.lap("kit_stair:696")
				cuts.append(Vector2(edge, lean if posmod(cuts.size() + int(side > 0.0), 3) == 0 else -lean))
		LapSpy_kit_stair.lap("kit_stair:697")
		for i: int in range(0, cuts.size() + 1, 2):
			LapSpy_kit_stair.lap("kit_stair:698")
			var low := cuts[i - 1] if i > 0 else Vector2(-100.0, 0.0)
			LapSpy_kit_stair.lap("kit_stair:699")
			var high := cuts[i] if i < cuts.size() else Vector2(100.0, 0.0)
			LapSpy_kit_stair.lap("kit_stair:700")
			for place: Transform3D in places:
				LapSpy_kit_stair.lap("kit_stair:701")
				lay_cut(held, arrays, place, low, high, base, grade)
			LapSpy_kit_stair.lap("kit_stair:702")
			if i > 0:
				LapSpy_kit_stair.lap("kit_stair:703")
				lay_break(held, arrays, places[0], low, -1.0, base, grade)
			LapSpy_kit_stair.lap("kit_stair:704")
			if i < cuts.size():
				LapSpy_kit_stair.lap("kit_stair:705")
				lay_break(held, arrays, places[0], high, 1.0, base, grade)
	LapSpy_kit_stair.lap("kit_stair:706")
	return held

static func past_cut(point: Vector3, cut: Vector2, base: Vector2, grade: float) -> float:
	LapSpy_kit_stair.lap("kit_stair:709")
	var along := point.z - base.x
	LapSpy_kit_stair.lap("kit_stair:710")
	return along - cut.y * (point.y - along * grade - base.y) - cut.x

static func lay_cut(held: Dictionary, arrays: Array, place: Transform3D, low: Vector2, high: Vector2, base: Vector2, grade: float) -> void:
	LapSpy_kit_stair.lap("kit_stair:713")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_kit_stair.lap("kit_stair:714")
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	LapSpy_kit_stair.lap("kit_stair:715")
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	LapSpy_kit_stair.lap("kit_stair:716")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	LapSpy_kit_stair.lap("kit_stair:717")
	var turn := place.basis.inverse().transposed()
	LapSpy_kit_stair.lap("kit_stair:718")
	for t: int in range(0, order.size(), 3):
		LapSpy_kit_stair.lap("kit_stair:719")
		var shape: Array[Vector3] = []
		LapSpy_kit_stair.lap("kit_stair:720")
		var coords: Array[Vector2] = []
		LapSpy_kit_stair.lap("kit_stair:721")
		for k: int in 3:
			LapSpy_kit_stair.lap("kit_stair:722")
			shape.append(place * points[order[t + k]])
			LapSpy_kit_stair.lap("kit_stair:723")
			coords.append(uvs[order[t + k]])
		LapSpy_kit_stair.lap("kit_stair:724")
		for end: Array in [[low, 1.0], [high, -1.0]]:
			LapSpy_kit_stair.lap("kit_stair:725")
			var cut: Vector2 = end[0]
			LapSpy_kit_stair.lap("kit_stair:726")
			var kept: Array[Vector3] = []
			LapSpy_kit_stair.lap("kit_stair:727")
			var kept_coords: Array[Vector2] = []
			LapSpy_kit_stair.lap("kit_stair:728")
			for k: int in shape.size():
				LapSpy_kit_stair.lap("kit_stair:729")
				var next := (k + 1) % shape.size()
				LapSpy_kit_stair.lap("kit_stair:730")
				var a := past_cut(shape[k], cut, base, grade) * float(end[1])
				LapSpy_kit_stair.lap("kit_stair:731")
				var b := past_cut(shape[next], cut, base, grade) * float(end[1])
				LapSpy_kit_stair.lap("kit_stair:732")
				if a >= 0.0:
					LapSpy_kit_stair.lap("kit_stair:733")
					kept.append(shape[k])
					LapSpy_kit_stair.lap("kit_stair:734")
					kept_coords.append(coords[k])
				LapSpy_kit_stair.lap("kit_stair:735")
				if (a >= 0.0) != (b >= 0.0):
					LapSpy_kit_stair.lap("kit_stair:736")
					kept.append(shape[k].lerp(shape[next], a / (a - b)))
					LapSpy_kit_stair.lap("kit_stair:737")
					kept_coords.append(coords[k].lerp(coords[next], a / (a - b)))
			LapSpy_kit_stair.lap("kit_stair:738")
			shape = kept
			LapSpy_kit_stair.lap("kit_stair:739")
			coords = kept_coords
		LapSpy_kit_stair.lap("kit_stair:740")
		add_polygon(held, shape, coords, (turn * normals[order[t]]).normalized())

static func lay_break(held: Dictionary, arrays: Array, place: Transform3D, cut: Vector2, outward: float, base: Vector2, grade: float) -> void:
	LapSpy_kit_stair.lap("kit_stair:743")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_kit_stair.lap("kit_stair:744")
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	LapSpy_kit_stair.lap("kit_stair:745")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	LapSpy_kit_stair.lap("kit_stair:746")
	var normal := Vector3(0.0, -cut.y, 1.0 + cut.y * grade).normalized() * outward
	LapSpy_kit_stair.lap("kit_stair:747")
	for t: int in range(0, order.size(), 3):
		LapSpy_kit_stair.lap("kit_stair:748")
		var shape: Array[Vector3] = []
		LapSpy_kit_stair.lap("kit_stair:749")
		var coords: Array[Vector2] = []
		LapSpy_kit_stair.lap("kit_stair:750")
		for k: int in 3:
			LapSpy_kit_stair.lap("kit_stair:751")
			var at := points[order[t + k]]
			LapSpy_kit_stair.lap("kit_stair:752")
			if not is_equal_approx(at.x * outward, 0.5):
				LapSpy_kit_stair.lap("kit_stair:753")
				break
			LapSpy_kit_stair.lap("kit_stair:754")
			var from := place * Vector3(0.0, at.y, at.z)
			LapSpy_kit_stair.lap("kit_stair:755")
			var to := place * Vector3(1.0, at.y, at.z)
			LapSpy_kit_stair.lap("kit_stair:756")
			var a := past_cut(from, cut, base, grade)
			LapSpy_kit_stair.lap("kit_stair:757")
			shape.append(from.lerp(to, a / (a - past_cut(to, cut, base, grade))))
			LapSpy_kit_stair.lap("kit_stair:758")
			coords.append(uvs[order[t + k]])
		LapSpy_kit_stair.lap("kit_stair:759")
		if shape.size() == 3:
			LapSpy_kit_stair.lap("kit_stair:760")
			add_polygon(held, shape, coords, normal)

static func add_polygon(held: Dictionary, shape: Array[Vector3], coords: Array[Vector2], normal: Vector3) -> void:
	LapSpy_kit_stair.lap("kit_stair:763")
	var points: PackedVector3Array = held["points"]
	LapSpy_kit_stair.lap("kit_stair:764")
	var normals: PackedVector3Array = held["normals"]
	LapSpy_kit_stair.lap("kit_stair:765")
	var uvs: PackedVector2Array = held["uvs"]
	LapSpy_kit_stair.lap("kit_stair:766")
	var order: PackedInt32Array = held["order"]
	LapSpy_kit_stair.lap("kit_stair:767")
	var base := points.size()
	LapSpy_kit_stair.lap("kit_stair:768")
	for k: int in shape.size():
		LapSpy_kit_stair.lap("kit_stair:769")
		points.append(shape[k])
		LapSpy_kit_stair.lap("kit_stair:770")
		normals.append(normal)
		LapSpy_kit_stair.lap("kit_stair:771")
		uvs.append(coords[k])
	LapSpy_kit_stair.lap("kit_stair:772")
	for k: int in range(1, shape.size() - 1):
		LapSpy_kit_stair.lap("kit_stair:773")
		order.append_array(PackedInt32Array([base, base + k, base + k + 1]))
	LapSpy_kit_stair.lap("kit_stair:774")
	held["points"] = points
	LapSpy_kit_stair.lap("kit_stair:775")
	held["normals"] = normals
	LapSpy_kit_stair.lap("kit_stair:776")
	held["uvs"] = uvs
	LapSpy_kit_stair.lap("kit_stair:777")
	held["order"] = order

static func lay_fallen(tool: SurfaceTool, part: Mesh, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:780")
	var box := part.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:781")
	for piece: Array in TypedRead.arr(TypedRead.dict(table(), "broken"), "fallen"):
		LapSpy_kit_stair.lap("kit_stair:782")
		var flat := Basis.from_scale(Vector3(TypedRead.num_of(piece[2]) / box.size.x, 0.7, 1.0))
		LapSpy_kit_stair.lap("kit_stair:783")
		var basis := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(piece[3]))) * Basis(Vector3.RIGHT, PI / 2.0) * flat
		LapSpy_kit_stair.lap("kit_stair:784")
		var at := Vector3(TypedRead.num_of(piece[0]), box.size.z / 2.0, start_of(size, true) + TypedRead.num_of(piece[1]))
		LapSpy_kit_stair.lap("kit_stair:785")
		GpuReadback.append(tool, part, 0, Transform3D(basis, at - basis * box.get_center()))

static func lay_piers(tool: SurfaceTool, part: Mesh, cheek: Mesh, reach: float, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:788")
	var run := run_of(size, true)
	LapSpy_kit_stair.lap("kit_stair:789")
	var slope := Vector2(run, reach).normalized()
	LapSpy_kit_stair.lap("kit_stair:790")
	var first := number("newel", "scale") * 0.2
	LapSpy_kit_stair.lap("kit_stair:791")
	var box := cheek.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:792")
	var length := first - box.position.y * slope.y + 0.05
	LapSpy_kit_stair.lap("kit_stair:793")
	var top := first * reach / run + number("cheek", "over") + box.end.y * slope.x + 0.02
	LapSpy_kit_stair.lap("kit_stair:794")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:795")
		var low := minf(side * size.x * 0.5, side * (size.x * 0.5 - number("cheek", "wide")))
		LapSpy_kit_stair.lap("kit_stair:796")
		var space := AABB(Vector3(low, 0.0, start_of(size, true)), Vector3(number("cheek", "wide"), top, length))
		LapSpy_kit_stair.lap("kit_stair:797")
		lay_block(tool, part, space)

static func lay_newels(tool: SurfaceTool, part: Mesh, size: Vector2) -> void:
	LapSpy_kit_stair.lap("kit_stair:800")
	var scale := number("newel", "scale")
	LapSpy_kit_stair.lap("kit_stair:801")
	var half := part.get_aabb().end * scale
	LapSpy_kit_stair.lap("kit_stair:802")
	for side: float in [-1.0, 1.0]:
		LapSpy_kit_stair.lap("kit_stair:803")
		GpuReadback.append(tool, part, 0, Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(side * (size.x / 2.0 - half.x), 0.0, start_of(size, true) + half.z)))

static func solid_flight(part: Mesh, reach: float, size: Vector2, landing: float, courses: int, under: bool) -> ArrayMesh:
	LapSpy_kit_stair.lap("kit_stair:806")
	var tool := SurfaceTool.new()
	LapSpy_kit_stair.lap("kit_stair:807")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_kit_stair.lap("kit_stair:808")
	var count := steps(reach, size.y)
	LapSpy_kit_stair.lap("kit_stair:809")
	var tread := size.y / count
	LapSpy_kit_stair.lap("kit_stair:810")
	var rise := reach / count
	LapSpy_kit_stair.lap("kit_stair:811")
	var past := ceili(landing / tread)
	LapSpy_kit_stair.lap("kit_stair:812")
	var nose := 0.0 if under else number("in_rooms", "nose")
	LapSpy_kit_stair.lap("kit_stair:813")
	for column: int in count + past:
		LapSpy_kit_stair.lap("kit_stair:814")
		var from := column * tread if column < count else size.y + (column - count) * landing / past
		LapSpy_kit_stair.lap("kit_stair:815")
		var deep := tread if column < count else landing / past
		LapSpy_kit_stair.lap("kit_stair:816")
		var highest := mini(column, count - 1)
		LapSpy_kit_stair.lap("kit_stair:817")
		for course: int in range(-courses, highest + 1):
			LapSpy_kit_stair.lap("kit_stair:818")
			var low := rise * 0.1 if under and course == highest and column < count else 0.0
			LapSpy_kit_stair.lap("kit_stair:819")
			var out := nose if course == highest and column < count else 0.0
			LapSpy_kit_stair.lap("kit_stair:820")
			lay_block(tool, part, AABB(Vector3(-size.x / 2.0, course * rise, from - out), Vector3(size.x, rise - low, deep + out)))
	LapSpy_kit_stair.lap("kit_stair:821")
	return GpuReadback.made(tool)

static func lay_block(tool: SurfaceTool, part: Mesh, space: AABB) -> void:
	LapSpy_kit_stair.lap("kit_stair:824")
	var box := part.get_aabb()
	LapSpy_kit_stair.lap("kit_stair:825")
	var basis := Basis(Vector3.UP, PI) * Basis.from_scale(space.size / box.size)
	LapSpy_kit_stair.lap("kit_stair:826")
	GpuReadback.append(tool, part, 0, Transform3D(basis, space.get_center() - basis * box.get_center()))
