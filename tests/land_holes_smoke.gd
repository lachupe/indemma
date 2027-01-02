# tier: fast
extends "res://tests/test_support.gd"

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

const CAVE: StringName = &"inst:cave"
const WAY_DOWN: Dictionary = {"way": "stairs", "at": [2.4, 4.2], "facing": 270.0, "size": [1.8, 3.4], "shell_cut": true}
const HALL_WAY_DOWN: Dictionary = {"way": "stairs", "at": [2.4, 4.2], "facing": 270.0, "size": [1.8, 3.4]}

var failed: bool = false

func near(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 0.001 and a.size.distance_to(b.size) < 0.001

func run() -> void:
	var view := MapRoomView.new()
	view.id = "1"
	view.position = Vector3(40.0, 2.0, -24.0)
	root.add_child(view)
	var anchor: Dictionary = {"way": "stairs"}
	var frame := Transform3D(Basis.IDENTITY, Vector3(1.0, 0.0, 2.0))
	LandHoles.mark(view, frame, anchor)
	var hole: Rect2 = WayShape.hole(anchor).grow(WayShape.opening_margin())
	var marked: Rect2 = LandHoles.opening_of(view)
	check(marked.has_area() and near(marked, Rect2(hole.position + Vector2(1.0, 2.0), hole.size)),
		"the opening marked is the way's hole cut the margin past, in the room's frame (%s, hole %s)" % [marked, hole])
	var gathered: Array[Rect2] = LandHoles.of_views({"1": view})
	check(gathered.size() == 1 and near(gathered[0], Rect2(marked.position + Vector2(40.0, -24.0), marked.size)),
		"gathered from the window's rooms, it stands at its place in the world: %s" % [gathered])

	var land: WorldTerrainScript = WorldTerrainScript.new()
	root.add_child(land)
	land.origin = Vector3i(100, 50, 0)
	land.position = Vector3(3.0, 0.0, 5.0)
	var plan: Rect2 = land.plan_of(gathered[0])
	check(near(land.global_of(plan), gathered[0]), "in plan units and back it is the same rectangle (%s)" % plan)
	check(plan.get_center().distance_to(Vector2(100.0, 50.0) + Vector2(37.0, 29.0) / MapRoomView.SIZE) < 1.0,
		"in plan units it stands where the land's origin says, north up (%s)" % plan)
	var plans: Array[Rect2] = [plan]
	land.set_cuts(&"ways", plans, true)
	var plate: Array[Rect2] = [Rect2(242.6, 7.0, 1.0, 1.0)]
	land.set_cuts(&"plates", plate)
	var shaded: LandCutGrid = land.cuts_for_shader()
	check(shaded.count == 2, "the land holds both cuts (%d)" % shaded.count)
	var at_way: Array[Array] = shaded.cuts_at(gathered[0].get_center())
	check(at_way.size() == 1 and near(at_way[0][0], gathered[0]) and float(at_way[0][1]) > 0.0,
		"the way's opening is cut where it stands, its corners rounded: %s" % [at_way])
	var sharp: Rect2 = land.global_of(plate[0])
	var at_plate: Array[Array] = shaded.cuts_at(sharp.get_center())
	check(at_plate.size() == 1 and near(at_plate[0][0], sharp) and float(at_plate[0][1]) == 0.0,
		"a plate's rectangle, off the cells, is cut sharp beside it: %s" % [at_plate])
	check(shaded.cuts_at(sharp.end + Vector2(1.0, 1.0)).is_empty(), "past a cut's edge the land stays whole")
	var many: Array[Rect2] = []
	for i: int in range(200):
		many.append(Rect2(200.0 + (i % 20) * 9.0, 7.0 + (i / 20) * 31.0, 1.0, 1.0))
	land.set_cuts(&"plates", many)
	var full: LandCutGrid = land.cuts_for_shader()
	var missed: Array[Rect2] = []
	for plan_rect: Rect2 in many:
		var world: Rect2 = land.global_of(plan_rect)
		var hits: Array[Array] = full.cuts_at(world.get_center())
		if hits.size() != 1 or not near(hits[0][0], world):
			missed.append(plan_rect)
	check(full.count == 201 and missed.is_empty(),
		"every cut is drawn however many there are, each found where it stands (%d cuts, missed %s)" % [full.count, missed])
	var spanning: Array[Rect2] = [land.plan_of(Rect2(-300.0, -300.0, 600.0, 600.0))]
	land.set_cuts(&"plates", spanning)
	var wide_grid: LandCutGrid = land.cuts_for_shader()
	var across: bool = true
	for corner: Vector2 in [Vector2(-299.0, -299.0), Vector2(299.0, 299.0), Vector2(0.0, 0.0), Vector2(-299.0, 299.0)]:
		across = across and wide_grid.cuts_at(corner).size() >= 1
	check(across, "a cut wider than a bucket is found in every bucket it covers")
	land.set_cuts(&"plates", [] as Array[Rect2])
	check(land.cuts_for_shader().count == 1 and land.cuts_of(&"plates").is_empty(), "an empty set drops that key's cuts alone")
	land.set_cuts(&"ways", [] as Array[Rect2])
	check(land.cuts_for_shader().count == 0 and land.cuts_for_shader().buckets.is_empty(), "no cuts: no grid")
	check_window(full)
	check_town_cuts()

	var hidden := MapRoomView.new()
	hidden.id = "2"
	root.add_child(hidden)
	var well := Node3D.new()
	well.visible = false
	hidden.add_child(well)
	var pieces := Node3D.new()
	well.add_child(pieces)
	hidden.stair_frames["down"] = pieces
	LandHoles.mark(hidden, Transform3D.IDENTITY, anchor)
	check(LandHoles.of_views({"1": view, "2": hidden}).size() == 1, "a hidden way down not found keeps its land whole")
	var plain := MapRoomView.new()
	plain.id = "3"
	root.add_child(plain)
	var other := MapRoomView.new()
	other.id = "4"
	root.add_child(other)
	var was: PackedStringArray = LandHoles.marked_ids({"1": view, "3": plain})
	var now: PackedStringArray = LandHoles.marked_ids({"3": plain, "4": other})
	check(was != now and LandHoles.of_views({"3": plain}).is_empty(),
		"a marked room leaving the window as an unmarked one joins changes what the land gathers on (%s -> %s), and its hole goes" % [was, now])
	plain.queue_free()
	other.queue_free()
	var before: int = LandHoles.version
	LandHoles.forget(view)
	check(LandHoles.version > before and not LandHoles.opening_of(view).has_area() and LandHoles.of_views({"1": view}).is_empty(),
		"a way down no longer covered drops its mark, and the land is gathered again")
	land.queue_free()
	view.queue_free()
	hidden.queue_free()
	check_shell_well()
	check_shell_wiring()
	check_floor_rule()
	check_court_cuts()
	check_chasm_bridge()
	end_test(1 if failed else 0)

func check_court_cuts() -> void:
	var courts := TypedRead.dict_of(JsonFile.fixed(RoomTown.COURTS))
	for room: String in courts:
		var view := MapRoomView.new()
		view.id = room
		view.surfaced = true
		view.set_meta(DrawnGround.WALKED_FLOOR, func(_point: Vector3) -> float: return 0.0)
		root.add_child(view)
		RoomTown.build_town(view)
		var court := TypedRead.dict(courts, room)
		var hole := LandHoles.opening_of(view)
		var crossing := court.has("cut")
		check(hole.has_area() == crossing and LandHoles.of_views({room: view}).size() == int(crossing), "the surfaced court %s opens its crossing in the land, and no other court cuts it" % room)
		var fading := 0
		for course: Dictionary in TypedRead.arr(court, "courses"):
			var side := Grid.SIDES.find(TypedRead.text(course, "side"))
			if side >= 0:
				var members := TypedRead.arr(view.side_followers, side)
				check(not members.is_empty(), "each curtain follows the camera fade of its own side")
				fading += members.size()
		check(not crossing or view.get_child_count() > fading, "the crossing stays under the traveller when both curtains fade")
		view.queue_free()

func cave_land() -> FrameLandFile:
	var land := FrameLandFile.new()
	var count: int = 128
	land.header = {"per": 4, "frames": {"space:cave": {"west": 0, "north": 0, "wide": 4, "deep": 2, "offset": 0, "count": count,
		"base": 0.0, "storeys": [0, 1], "bodies": []}}}
	land.body.resize(6 * count)
	for k: int in range(count):
		land.body[2 * count + k] = FrameLandFile.ROOM
		land.body[5 * count + k] = 2
	land.loaded = true
	return land

func land_over(land: FrameLandFile, rect: Rect2, voids: Array[Rect2]) -> int:
	var ground: Array = FrameLand.make(land, &"space:cave", Vector3i.ZERO, [Color.WHITE], 1, [], voids)["ground"]
	var points: PackedVector3Array = ground[0]
	var normals: PackedVector3Array = ground[1]
	var covered: int = 0
	for j: int in range(5):
		for i: int in range(5):
			var at: Vector2 = rect.position + rect.size * Vector2(i + 0.5, j + 0.5) / 5.0
			for k: int in range(0, points.size(), 3):
				if normals[k].y > 0.5 and Geometry2D.point_is_inside_triangle(at, Vector2(points[k].x, points[k].z),
						Vector2(points[k + 1].x, points[k + 1].z), Vector2(points[k + 2].x, points[k + 2].z)):
					covered += 1
					break
	return covered

func check_shell_well() -> void:
	var anchor: Dictionary = {"way": "stairs", "at": [2.4, 4.2], "facing": 270.0, "size": [1.8, 3.4], "shell_cut": true}
	var well: Rect2 = LandHoles.shell_well(anchor, Transform3D.IDENTITY)
	check(near(well, Rect2(0.4, -5.4, 3.7, 2.4)), "a shell way down's well is its opening, 3.7 by 2.4 for a 1.8 by 3.4 flight: %s" % [well])
	var moved: Rect2 = LandHoles.shell_well(anchor, Transform3D(Basis.IDENTITY, Vector3(16.0, 0.0, -32.0)))
	check(near(moved, Rect2(16.4, -37.4, 3.7, 2.4)), "it stands where its room stands: %s" % [moved])
	var land: FrameLandFile = cave_land()
	var none: Array[Rect2] = []
	var inside: Rect2 = LandHoles.shell_well(anchor, Transform3D(Basis.IDENTITY, Vector3(8.0, 0.0, 8.0)))
	var open: Array[Rect2] = [inside]
	check(land_over(land, inside, none) == 25, "the frame's land fills the opening of a shell room's way down unless it is cut (%d of 25)" % land_over(land, inside, none))
	check(land_over(land, inside, open) == 0, "the land is cut at the opening, so the way's lining and its top steps show (%d of 25 still covered)" % land_over(land, inside, open))
	var beside := Rect2(inside.end.x + 8.0, inside.position.y, 3.0, 2.0)
	var whole: int = land_over(land, beside, none)
	check(whole > 0, "there is land beside the opening to compare (%d of 25)" % whole)
	check(land_over(land, beside, open) == whole, "and stays as it was beside it (%d of 25 against %d)" % [land_over(land, beside, open), whole])

func check_window(grid: LandCutGrid) -> void:
	var side: int = LandWindow.SIDE
	var bytes := PackedByteArray()
	bytes.resize(side * side)
	for at: int in range(bytes.size()):
		bytes[at] = (at * 37 + at / side * 11) % 256
	var mask := Image.create_from_data(side, side, false, Image.FORMAT_R8, bytes)
	var window := LandWindow.new()
	window.set_detail(mask)
	window.set_cuts(grid)
	var differ: int = 0
	for y: int in range(side):
		for x: int in range(side):
			differ += 0 if window.image.get_pixel(x, y).r == mask.get_pixel(x, y).r else 1
	check(differ == 0, "the land's window holds the detail mask texel for texel as its own R8 texture had it (%d differ)" % differ)
	var cut_differ: int = 0
	for at: int in range(grid.buckets.size()):
		cut_differ += 0 if window.image.get_pixel(at / LandCutGrid.TEXEL % LandCutGrid.ROW, side + at / LandCutGrid.TEXEL / LandCutGrid.ROW)[at % LandCutGrid.TEXEL] == grid.buckets[at] else 1
	var below: int = side + grid.bucket_rows()
	for at: int in range(grid.records.size()):
		var record: int = at / LandCutGrid.ENTRY
		var part: int = at % LandCutGrid.ENTRY
		var texel: Color = window.image.get_pixel(record % LandCutGrid.RECORDS_A_ROW * LandCutGrid.ENTRY_TEXELS + part / LandCutGrid.TEXEL,
			below + record / LandCutGrid.RECORDS_A_ROW)
		cut_differ += 0 if texel[part % LandCutGrid.TEXEL] == grid.records[at] else 1
	check(window.image.get_height() == side + grid.rows_at(side) and cut_differ == 0,
		"below the mask, its rows hold the cut buckets and records float for float (%d differ)" % cut_differ)
	window.forget_detail()
	check(window.image.get_pixel(0, 0).r == 0.0 and window.image.get_height() == side + grid.rows_at(side), "a forgotten mask leaves the cuts")

func check_town_cuts() -> void:
	var cuts: Array = []
	var corner := Vector2(-200.0, 40.0)
	for row: int in range(8):
		for col: int in range(8):
			cuts.append([Rect2(corner + Vector2(col, row) * MapRoomView.SIZE, Vector2.ONE * MapRoomView.SIZE), 0.0])
	for rect: Rect2 in [Rect2(-194.0, 46.0, 20.0, 12.0), Rect2(-145.0, 95.0, 34.0, 34.0), Rect2(-80.0, 40.0, 7.0, 90.0), Rect2(260.0, 300.0, 16.0, 16.0)]:
		cuts.append([rect, WorldTerrainScript.HOLE_ROUND])
	var grid: LandCutGrid = LandCutGrid.of(cuts)
	var differ: Array[Vector2] = []
	for y: int in range(8, 85):
		for x: int in range(-54, 72):
			var at := Vector2(x, y) * 4.0
			var plain: Array[Array] = []
			for cut: Array in cuts:
				var rect: Rect2 = cut[0]
				if at.x > rect.position.x and at.y > rect.position.y and at.x < rect.end.x and at.y < rect.end.y:
					plain.append(cut)
			var found: Array[Array] = grid.cuts_at(at)
			var same: bool = found.size() == plain.size()
			for cut: Array in plain:
				same = same and found.any(func(hit: Array) -> bool: return near(hit[0], cut[0]) and is_equal_approx(float(hit[1]), float(cut[1])))
			if not same:
				differ.append(at)
	check(differ.is_empty(), "in a town of adjoining rooms the grid cuts the same points as a walk over every cut (differs at %s)" % [differ])
	var touching: PackedInt32Array = []
	touching.resize(grid.buckets.size())
	for cut: Array in cuts:
		var first: Vector2i = grid.bucket_of((cut[0] as Rect2).position)
		var last: Vector2i = grid.bucket_of((cut[0] as Rect2).end)
		for row: int in range(first.y, mini(last.y, grid.deep - 1) + 1):
			for col: int in range(first.x, mini(last.x, grid.wide - 1) + 1):
				touching[row * grid.wide + col] += 1
	var wrong: Array[int] = []
	for bucket: int in range(touching.size()):
		if touching[bucket] > LandCutGrid.HELD_MOST or roundi(grid.buckets[bucket]) & LandCutGrid.HELD_MOST != touching[bucket]:
			wrong.append(bucket)
	check(wrong.is_empty(), "no bucket holds more cuts than the shader reads, and each holds all that touch it (buckets %s)" % [wrong])

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, server: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var hidden: bool = str(exits[direction]).begins_with("*")
		built[direction] = {"flags": ["DOOR", "EXIT"] if hidden else ["EXIT"], "outgoing": [str(exits[direction]).trim_prefix("*")],
			"door_name": "", "door_flags": ["HIDDEN"] if hidden else [], "fields": {}}
	map.index_room({"room_id": id, "server_id": server, "name": "Room " + id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["TUNNEL"], "description": [""]}, "exits": built})

func cave_map(extra: Dictionary = {}, grounds: Dictionary = {}, servers: Dictionary[String, String] = {}) -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "d1"})
	var at: Dictionary = {"d": 2, "u": 6, "s": 10, "w": 14, "b": -1}
	var rooms: Array[String] = []
	var positions: Dictionary = {}
	var held: Dictionary = {}
	for letter: String in at:
		var up: String = letter + "1"
		var down: String = letter + "0"
		var x: int = int(at[letter])
		add_room(map, up, Vector3i(10 + x, 0, 1), {"down": ("*" if letter == "s" else "") + down}, servers.get(up, ""))
		add_room(map, down, Vector3i(10 + x, 0, 0), {"up": up})
		for id: String in [up, down]:
			rooms.append(id)
			positions[id] = {"local": {"space": str(CAVE), "at": [x, 0, 1 if id == up else 0], "origin": "hand"}}
		held[up] = {"down": WayRecords.encode("down", HALL_WAY_DOWN if letter == "b" else WAY_DOWN).merged({"room_name": "Room " + up})}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({str(CAVE): {"rooms": rooms, "front": "1 east", "origin": "hand",
		"display": "instance", "name": "cave"}}), null, positions)
	map.set_meta(WayRecords.LAID_MAP, true)
	map.set_meta(FrontStairsRead.HELD, held)
	var records := WayRecords.new()
	records.side_rows = {"row": {"faces": {"a": {"room": "s1", "dir": "down", "secret": true}}}}
	map.set_meta(WayRecords.HELD, records)
	var secret := {"secret": true, "seamless": false, "delayed": false, "label": ""}
	var rows: Dictionary = {}
	for letter: String in at:
		rows[letter + "1"] = {"exits": {"down": {"visible": true, "target": letter + "0"}}, "deck_over": ""}
		rows[letter + "1"].merge(extra.get(letter + "1", {}))
	BakedFixture.room_rows(map, rows)
	BakedFixture.edge_rows(map, {"exit_doors": {"s1:down": secret}})
	map.layout.take_grounds(grounds)
	records.found = true
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = true
	for id: String in rooms:
		if id != "u1":
			policy.visited[id] = true
	return map

func cave_frame(map: MapCatalogue, water_at: Vector2) -> void:
	var land := FrameLandFile.new()
	var per: int = 4
	var count: int = 20 * per * 8 * per
	land.header = {"per": per, "frames": {str(CAVE): {"west": -2, "north": 4, "wide": 20, "deep": 8, "offset": 0, "count": count,
		"base": 0.0, "storeys": [0, 1], "bodies": [{"id": 1, "level": 0.0, "storey": 0, "kind": "river", "kind_by": "world", "rooms": [],
		"opens": "west"}]}}}
	land.body.resize(6 * count)
	for k: int in range(count):
		land.body[2 * count + k] = FrameLandFile.ROOM
		land.body[5 * count + k] = 2
	for dx: int in range(-8, 9):
		for dz: int in range(-8, 9):
			var index: int = land.index_of(CAVE, water_at + Vector2(dx, dz) / float(per) + Vector2(0.5, 0.5))
			if index >= 0:
				land.body[2 * count + index] = FrameLandFile.WATER
				land.body[4 * count + index] = 1
	land.loaded = true
	map.set_meta(FrameLandFile.HELD, land)

func mesh_over(meshes: Array, rect: Rect2) -> int:
	var covered: int = 0
	for j: int in range(5):
		for i: int in range(5):
			var at: Vector2 = rect.position + rect.size * Vector2(i + 0.5, j + 0.5) / 5.0
			var hit: bool = false
			for mesh: Variant in meshes:
				var faces: PackedVector3Array = (mesh as ArrayMesh).get_faces() if mesh != null else PackedVector3Array()
				for k: int in range(0, faces.size(), 3):
					if Geometry2D.point_is_inside_triangle(at, Vector2(faces[k].x, faces[k].z), Vector2(faces[k + 1].x, faces[k + 1].z),
							Vector2(faces[k + 2].x, faces[k + 2].z)):
						hit = true
						break
				if hit:
					break
			covered += 1 if hit else 0
	return covered

func wired_land(map: MapCatalogue, wired: bool) -> Dictionary:
	var left: Dictionary[String, bool] = {}
	var state: Dictionary = InstanceSurround.gather_state(map, null, CAVE, 1, Vector3i.ZERO, "cave", &"", left)
	InstanceSurround.gather_some(state, -1)
	if not wired:
		(state["wells"] as Array[Rect2]).clear()
	var grounds: Array = [Color(0.42, 0.45, 0.34)]
	var holes: Array[Dictionary] = state["holes"].duplicate()
	holes.append({"rect": Rect2(-400.0, -400.0, 16.0, 16.0), "floor": 0.0, "sky": SkyRule.UNDERGROUND})
	var look: Dictionary = {"rock": InstanceSurround.ROCK_EARTH, "grounds": grounds, "green": 0.8}
	var land: Dictionary = InstanceSurround.land_of(state, grounds, [])
	return {"state": state, "made": SurroundMesh.make_all(holes, look, 3, land), "known": {"holes": holes, "look": look, "seed": 3, "land": land}}

func check_land_kept(cut: Dictionary, whole: Dictionary) -> void:
	InstanceSurround.keep(cut["made"], "the cave of this test")
	var known: Dictionary = (cut["known"] as Dictionary).duplicate(true)
	var holes: Array[Dictionary] = known["holes"]
	holes.append({"rect": Rect2(400.0, 400.0, 16.0, 16.0), "floor": 0.0, "sky": SkyRule.OPEN, "virtual": true})
	var again: Dictionary = SurroundMesh.work_of(known).call()
	check(again["meshes"]["land"]["ground"] == cut["made"]["meshes"]["land"]["ground"], "another way out in sight takes the land already made")
	check(again["meshes"]["rock"] != cut["made"]["meshes"]["rock"], "and its own rock")
	var other: Dictionary = SurroundMesh.work_of(whole["known"]).call()
	check(other["meshes"]["land"]["ground"] != cut["made"]["meshes"]["land"]["ground"], "a land cut elsewhere is made for itself")

func check_shell_wiring() -> void:
	var map: MapCatalogue = cave_map()
	var layout: MapLayout = map.layout
	var opening: Dictionary = {}
	for id: String in ["d1", "u1", "s1", "w1", "b1"]:
		opening[id] = LandHoles.shell_well(WAY_DOWN, GroundTable.pose_of(layout.rect_of(id), 1, Vector3i.ZERO))
	var water_at: Vector2 = layout.rect_of("w1").get_center()
	cave_frame(map, water_at)
	check(FrameLandFile.has(map, CAVE) and layout.frame_of("d1") == CAVE and layout.rect_of("d1").get_center().is_equal_approx(Vector2(2.0, 0.0)),
		"the made-up cave is a frame with a land, its rooms where they were put: %s %s" % [layout.frame_of("d1"), layout.rect_of("d1")])
	var cut: Dictionary = wired_land(map, true)
	var whole: Dictionary = wired_land(map, false)
	var wells: Array[Rect2] = cut["state"]["wells"]
	check(wells.size() == 2 and wells.any(func(well: Rect2) -> bool: return well.is_equal_approx(opening["d1"])) \
			and wells.any(func(well: Rect2) -> bool: return well.is_equal_approx(opening["b1"])),
		"the rooms gathered give a well for each drawn room's opening, a shell room's and a hall room's alike: %s" % [wells])
	var made: Dictionary = (cut["made"] as Dictionary).get("meshes", {})
	var plain: Dictionary = (whole["made"] as Dictionary).get("meshes", {})
	check(not made.is_empty() and not plain.is_empty(), "the surround is made with its land, cut and whole")
	if made.is_empty() or plain.is_empty():
		return
	check_land_kept(cut, whole)
	var ground: Array = [made["land"]["ground"]]
	var uncut: Array = [plain["land"]["ground"]]
	for id: String in ["d1", "u1", "s1", "b1"]:
		check(mesh_over(uncut, opening[id]) > 0, "%s: with no wells the land covers its opening (%d of 25)" % [id, mesh_over(uncut, opening[id])])
	check(mesh_over(ground, opening["d1"]) == 0, "a drawn room's way down: the land is cut at its opening, the lining and top steps show (%d of 25 covered)" % mesh_over(ground, opening["d1"]))
	check(mesh_over(ground, opening["b1"]) == 0, "a hall room's way down, whose own floor is cut there: the land is cut at its opening too (%d of 25 covered)" % mesh_over(ground, opening["b1"]))
	check(mesh_over(ground, opening["u1"]) == mesh_over(uncut, opening["u1"]), "a room not yet found keeps its land whole, no hole into nothing (%d of 25)" % mesh_over(ground, opening["u1"]))
	check(mesh_over(ground, opening["s1"]) == mesh_over(uncut, opening["s1"]), "a secret way down not yet found keeps its land whole (%d of 25)" % mesh_over(ground, opening["s1"]))
	var sheets: Array = (made["land"]["water"] as Dictionary).values()
	var sheets_whole: Array = (plain["land"]["water"] as Dictionary).values()
	check(mesh_over(sheets_whole, opening["w1"]) > 0 and mesh_over(sheets, opening["w1"]) == mesh_over(sheets_whole, opening["w1"]),
		"a room in a water body keeps its sheet whole (%d of 25, without wells %d)" % [mesh_over(sheets, opening["w1"]), mesh_over(sheets_whole, opening["w1"])])

func cut_of(map: MapCatalogue, id: String, patch: Dictionary = {}) -> bool:
	cave_frame(map, Vector2(-100.0, -100.0))
	var asked: bool = RoomFloor.cuts_down(map, id, patch)
	var wells: Array[Rect2] = LandHoles.room_well(map, id, 1, Vector3i.ZERO, patch)
	check(asked != wells.is_empty(), "%s: the land's cut and the floor's cut agree (floor %s, land wells %d)" % [id, asked, wells.size()])
	return asked

func check_floor_rule() -> void:
	check(cut_of(cave_map(), "b1"), "a hall room's visible way down cuts the floor, and so the land")
	var head: Dictionary = {"way_models": {"down": "ruined_catacomb_entrance"}}
	check(ImportedPieces.way_head("ruined_catacomb_entrance") and not cut_of(cave_map(), "b1", head), "a way head model cuts neither floor nor land")
	var stairwell: MapCatalogue = cave_map()
	stairwell.layout.space(CAVE)["stairwell_model"] = "res://assets/props/stairwell.glb"
	stairwell.layout.doors.set_front_way(CAVE, {"room": "b1", "dir": "down"})
	check(not cut_of(stairwell, "b1"), "a stairwell head of the space cuts neither floor nor land")
	var bridge: MapCatalogue = cave_map({"b1": {"bridge": true}})
	check(not cut_of(bridge, "b1"), "a bridge cuts no hole in the ground, so the land keeps its patch")
	var surfaced: MapCatalogue = cave_map({}, {"b1": {"f": 0.0, "S": true}})
	check(surfaced.layout.ground_record("b1").get("S", false) == true, "the fixture holds a surfaced record for b1")
	surfaced.layout.ground = GroundHeight.new(surfaced.layout)
	check(surfaced.layout.ground.surfaced("b1"), "the ground reads the b1 record as surfaced")
	check(LandHoles.room_well(surfaced, "b1", 1, Vector3i.ZERO, {}).is_empty(),
		"a surfaced room is cut by the world terrain's own pass, not by a frame's well")

func chasm_server() -> String:
	var rooms: Dictionary = TypedRead.dict_of(TypedRead.dict_of(JsonFile.cached(BridgeCatalogue.PATH)).get("rooms", {}))
	for key: Variant in rooms:
		if TypedRead.text(TypedRead.dict_of(rooms[key]), BridgeCatalogue.UNDER) == BridgeCatalogue.CHASM:
			return str(key).trim_prefix(RoomKey.SERVER_PREFIX)
	return ""

func land_under(map: MapCatalogue, id: String) -> Dictionary:
	cave_frame(map, Vector2(-100.0, -100.0))
	var rect: Rect2 = SurroundMesh.window_rect(map.layout.rect_of(id), Vector3i.ZERO)
	var land: Dictionary = wired_land(map, true)
	var made: Dictionary = (land["made"] as Dictionary).get("meshes", {})
	check(not made.is_empty(), "the surround is made with its land")
	var wells: Array[Rect2] = land["state"]["wells"]
	var ground: Array = [made["land"]["ground"]] if not made.is_empty() else []
	return {"well": wells.any(func(well: Rect2) -> bool: return well.is_equal_approx(rect)), "covered": mesh_over(ground, rect)}

func check_chasm_bridge() -> void:
	var server: String = chasm_server()
	check(server != "", "the bridge catalogue names a room over a chasm")
	var named: Dictionary[String, String] = {"b1": server}
	var over: Dictionary = land_under(cave_map({"b1": {"bridge": true}}, {}, named), "b1")
	check(over["well"] and over["covered"] == 0, "a bridge over a chasm has none of its frame's land under the deck: %s" % [over])
	var other: Dictionary = land_under(cave_map({"b1": {"bridge": true}}), "b1")
	check(not other["well"] and other["covered"] > 0, "a bridge the catalogue puts over no chasm keeps its frame's land: %s" % [other])
	var plain: Dictionary = land_under(cave_map({}, {}, named), "b1")
	check(not plain["well"] and plain["covered"] > 0, "a room that is no bridge keeps its land whatever the catalogue says: %s" % [plain])
