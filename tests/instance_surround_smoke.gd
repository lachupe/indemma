# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

# What surrounds an instance (TODO 1.16, docs/current/world-streaming.md, "The instance surround").
#
# On a made-up map: a street of two fields, and an instance entered north from the second of them, a
# hall under rock (TUNNEL) and a court under the open sky (FIELD) a cell apart. Entering it keeps the
# environment and its sky on (MapLighting.in_instance) and fogs by depth past the focus, builds a surround
# whose kinds follow the two rooms' skies -- rock round the hall, the land's ground round the court --
# with nothing over either room, the rock at the walls' height a step out from the hall and the ground
# level with the court; the court's hand entry that it looks out east leaves the rock open over a wedge
# east of it and puts the world seen from the anchor there; with Discovery mode on a room not entered
# leaves no hole and no sky of its own; leaving hides the surround again. Then the surround's builder
# alone (the rock's face, the way out of a cave, the tufts), the time a storey as large as Moria's biggest
# takes, and the overlay's `looks_out` field.
#
#   ./run.sh --headless --script tests/instance_surround_smoke.gd
#
# No map is needed; a --map is ignored.

const SpaceFixture = preload("res://tests/space_fixture.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")

var failed: bool = false
var app: Node3D
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(LocalSpaces.room_xml("1", "", "Field", Vector3i(0, 0, 0), "FIELD", {"east": "2"}))
	rooms.append(LocalSpaces.room_xml("2", "", "Field by a Door", Vector3i(1, 0, 0), "FIELD", {"west": "1", "north": "60"}))
	rooms.append(LocalSpaces.room_xml("60", "", "Deep Hall", Vector3i(50, 50, 0), "TUNNEL", {"south": "2", "east": "61"}))
	rooms.append(LocalSpaces.room_xml("61", "", "Open Court", Vector3i(52, 50, 0), "FIELD", {"west": "60"}))
	return SeedMaps.join(rooms)

static func made_up_spaces() -> Dictionary:
	return SpaceFixture.file({
		"inst:test": {"rooms": ["60", "61"], "front": "2 north", "origin": "hand", "display": "instance",
			"evidence": "a hall under rock with a court open to the sky"}})

func run() -> void:
	fast_rooms_off() # its time budgets were set without fast rooms (test_support.fast_rooms_off())
	check(not InstanceSurround.threaded, "no surround mesh is made on a worker under the headless display, whose renderer has no lock")
	check_builder()
	check_nearest_land()
	check_large()
	check_schema()
	check_way_roads()
	check_ground_between_rooms()
	check_banked_room()
	await check_explorer()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Instance surround smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and not app.window.surround.building)
	for frame: int in range(5):
		await process_frame

## The tufts are drawn round what the camera looks at (TODO FIX.2): with the focus in the court its batches
## hold the tufts near it, in their places, and none past the fade's reach; with the focus far off, none.
## Each batch is also left out whole far from the camera, and sinks each tuft in its own shader.
func check_tufts(cover: Dictionary) -> void:
	var surround := InstanceSurround.new()
	surround.body = Node3D.new()
	surround.add_child(surround.body)
	surround.tufts.add_cover(cover)
	var made: Dictionary[Vector3i, bool] = {}
	for piece: String in cover:
		for place: Transform3D in cover[piece]:
			made[Vector3i((place.origin * 100.0).round())] = true
	var reach: float = SurroundCover.TUFT_FAR + SurroundCover.TUFT_SINK + SurroundCover.TUFT_STEP
	var focus := Vector3(32.0, 0.0, 0.0)
	surround.tufts.fill_cover(focus)
	var drawn: int = surround.tufts.tufts_drawn()
	var misplaced: int = 0
	var beyond: int = 0
	var near: int = 0
	for node: Node in surround.body.get_children():
		var batch: MultiMesh = (node as MultiMeshInstance3D).multimesh
		check((node as GeometryInstance3D).visibility_range_end > 0.0, "A batch of tufts is left out far from the camera")
		check((node as GeometryInstance3D).material_override is ShaderMaterial
			and ((node as GeometryInstance3D).material_override as ShaderMaterial).shader == SurroundCover.TUFT_SHADER,
			"A batch of tufts sinks them by distance in its own shader")
		# Read from the buffer, which the headless renderer keeps (get_instance_transform() it does not): a row
		# is the transform's three rows, basis then origin.
		var rows: PackedFloat32Array = batch.buffer if batch.instance_count > 0 else PackedFloat32Array()
		for index: int in range(0, rows.size(), 12):
			var at := Vector3(rows[index + 3], rows[index + 7], rows[index + 11])
			if not made.has(Vector3i((at * 100.0).round())):
				misplaced += 1
			var out: float = Vector2(at.x - focus.x, at.z - focus.z).length()
			if out > reach:
				beyond += 1
			if out < SurroundCover.TUFT_NEAR:
				near += 1
	print("Tufts: %d made, %d drawn round the court's middle, %d of them within %.0f" % [surround.tufts.tufts_made(), drawn, near, SurroundCover.TUFT_NEAR])
	check(near > 0, "The tufts near the court are drawn")
	check(misplaced == 0, "Every tuft drawn stands where one was made: %d do not" % misplaced)
	check(beyond == 0, "No tuft is drawn past the fade's reach from the focus: %d are" % beyond)
	var all_near: int = 0
	for piece: String in cover:
		for place: Transform3D in cover[piece]:
			if Vector2(place.origin.x - focus.x, place.origin.z - focus.z).length() <= reach:
				all_near += 1
	check(drawn == all_near, "Every tuft within reach of the focus is drawn: %d of %d" % [drawn, all_near])
	# The focus out past the court's east side: the tufts there are drawn, the far side's not.
	surround.tufts.fill_cover(Vector3(40.0 + reach, 0.0, 0.0))
	check(surround.tufts.tufts_drawn() > 0 and surround.tufts.tufts_drawn() < surround.tufts.tufts_made(),
		"With the focus past the court's side only the tufts on that side are drawn: %d of %d" % [surround.tufts.tufts_drawn(), surround.tufts.tufts_made()])
	surround.tufts.fill_cover(Vector3(32.0 + 400.0, 0.0, 0.0))
	check(surround.tufts.tufts_drawn() == 0, "With the focus far off no tuft is drawn: %d are" % surround.tufts.tufts_drawn())
	surround.free()

## The builder alone: a room under rock and one open to the sky, a cell apart.
func check_builder() -> void:
	var hall := Rect2(-8.0, -8.0, 16.0, 16.0)
	var court := Rect2(24.0, -8.0, 16.0, 16.0)
	var holes: Array[Dictionary] = [{"rect": hall, "floor": 0.0, "sky": SkyRule.UNDERGROUND},
		{"rect": court, "floor": 0.0, "sky": SkyRule.OPEN}]
	var look: Dictionary = {"rock": InstanceSurround.ROCK_EARTH, "grounds": [Color(0.4, 0.45, 0.3), Color(0.35, 0.42, 0.3)], "green": 0.8}
	var started: int = Time.get_ticks_usec()
	var made: Dictionary = SurroundMesh.make(holes, look, 5)
	print("Surround of two rooms made in %.1f ms, %d points sampled, tiles fine/mid/coarse %s" % [(Time.get_ticks_usec() - started) / 1000.0,
		made["vertices"], made["tiles"]])
	check(int(made["rock"]) > 0 and int(made["ground"]) > 0, "Both skies make their own surround: %d rock, %d ground" % [made["rock"], made["ground"]])
	check(not (made["cover"] as Dictionary).is_empty(), "and the ground by the court has its tufts: %s" % [(made["cover"] as Dictionary).keys()])
	check_tufts(made["cover"])
	var surround := InstanceSurround.new()
	surround._tops = made["tops"]
	surround._grid_origin = made["grid_origin"]
	surround._columns = made["columns"]
	surround._rows = made["rows"]
	# West of the hall, a step and more out: rock, at the walls' height or over.
	for out: float in [8.0, 16.0, 40.0]:
		var height: float = surround.height_at(Vector2(-8.0 - out, 0.0))
		check(height >= InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH, "Rock stands %.0f west of the hall: %.2f" % [out, height])
	# East of the court: ground, level with its floor.
	for out: float in [4.0, 16.0, 40.0]:
		var height: float = surround.height_at(Vector2(40.0 + out, 0.0))
		check(absf(height) < 0.5, "Ground lies %.0f east of the court, level with it: %.2f" % [out, height])
	surround.free()
	var rock_mesh: ArrayMesh = SurroundMesh.mesh_of(made["rock_arrays"])
	var ground_mesh: ArrayMesh = SurroundMesh.mesh_of(made["ground_arrays"])
	check(rock_mesh != null and ground_mesh != null, "Rock and ground are meshes of their own")
	if rock_mesh == null or ground_mesh == null:
		return
	# Nothing over either room: every triangle whose middle is inside a room was left out.
	var over: int = 0
	var reach: float = 0.0
	var upward: bool = true
	for mesh: ArrayMesh in [rock_mesh, ground_mesh]:
		var faces: PackedVector3Array = mesh.get_faces()
		over += faces_over(faces, [hall, court])
		var arrays: Array = mesh.surface_get_arrays(0)
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			upward = upward and normal.y > 0.0
		for point: Vector3 in faces:
			reach = maxf(reach, absf(point.x))
		for i: int in range(0, faces.size(), 3):
			upward = upward and (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).y <= 0.0
	check(over == 0, "No part of the surround stands over a room: %d triangles do" % over)
	check(reach > InstanceSurround.SKIRT, "The skirt runs out past the rooms: %.0f" % reach)
	check(upward, "Every face of it faces up, and is wound to face up as the body's first faces were")
	# The rock's face: within FACE of the hall's west wall the rock stands up steeply to the walls' height.
	var face: PackedVector3Array = rock_mesh.get_faces()
	var steep: bool = false
	for i: int in range(0, face.size(), 3):
		var middle: Vector3 = (face[i] + face[i + 1] + face[i + 2]) / 3.0
		if middle.x > -8.0 - InstanceSurround.FACE and middle.x < -8.0 and absf(middle.z) < 6.0:
			var normal: Vector3 = (face[i + 1] - face[i]).cross(face[i + 2] - face[i]).normalized()
			steep = steep or absf(normal.y) < 0.75
	check(steep, "A steep face of rock a step out from the hall, not a long bank")
	# An instance all under rock is rock all round; one all under the sky, ground all round.
	var rock_only: Dictionary = SurroundMesh.make([{"rect": hall, "floor": 0.0, "sky": SkyRule.UNDERGROUND}] as Array[Dictionary], look, 1)
	var sky_only: Dictionary = SurroundMesh.make([{"rect": court, "floor": 0.0, "sky": SkyRule.ROOFED}] as Array[Dictionary], look, 1)
	check(int(rock_only["ground"]) == 0 and int(rock_only["rock"]) > 0 and (rock_only["ground_arrays"] as Array).is_empty(),
		"A cave alone is surrounded by rock")
	check(int(sky_only["rock"]) == 0 and int(sky_only["ground"]) > 0 and (sky_only["rock_arrays"] as Array).is_empty(),
		"A roofed house alone by the ground outside")
	# The way out: past a cave's entrance the anchor's ground, not cut and level with the floor.
	var way := Rect2(-8.0, 8.0, 16.0, 16.0)
	var mouth: Dictionary = SurroundMesh.make([{"rect": hall, "floor": 0.0, "sky": SkyRule.UNDERGROUND},
		{"rect": way, "floor": 0.0, "sky": SkyRule.OPEN, "virtual": true}] as Array[Dictionary], look, 1)
	var mouth_ground: ArrayMesh = SurroundMesh.mesh_of(mouth["ground_arrays"])
	check(mouth_ground != null and faces_over(mouth_ground.get_faces(), [way.grow(-3.0)]) > 0,
		"Past a cave's way out the ground outside lies, not rock")

	# A room that looks out east: the rock falls away over a wedge east of it, and nothing of the surround
	# stands in the wedge past the lip; north and south of the wedge the rock stands as ever.
	var wedge: Dictionary = InstanceSurround.wedge_of("hall", hall, 0.0, "east")
	var open_look: Dictionary = look.duplicate()
	open_look["wedges"] = [wedge] as Array[Dictionary]
	var opened: Dictionary = SurroundMesh.make([{"rect": hall, "floor": 0.0, "sky": SkyRule.UNDERGROUND}] as Array[Dictionary], open_look, 1)
	var open_rock: PackedVector3Array = SurroundMesh.mesh_of(opened["rock_arrays"]).get_faces()
	var in_wedge: int = 0
	var beside_wedge: int = 0
	for i: int in range(0, open_rock.size(), 3):
		var middle: Vector3 = (open_rock[i] + open_rock[i + 1] + open_rock[i + 2]) / 3.0
		var from: Vector2 = Vector2(middle.x, middle.z) - (wedge["apex"] as Vector2)
		var ahead: float = middle.x - 8.0
		if ahead > InstanceSurround.LIP + 8.0 and ahead < 200.0 and from.normalized().dot(Vector2(1, 0)) > InstanceSurround.WEDGE_COS + 0.05:
			in_wedge += 1
		if ahead > 8.0 and ahead < 40.0 and absf(middle.z) > 40.0 and middle.y > InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH:
			beside_wedge += 1
	check(in_wedge == 0, "A room that looks out east leaves the wedge east of it open: %d faces of rock in it" % in_wedge)
	check(beside_wedge > 0, "and the rock stands beside the wedge: %d faces" % beside_wedge)

func check_nearest_land() -> void:
	var ground: Array[Rect2] = []
	for x: int in range(0, 320, 16):
		for y: int in range(0, 160, 16):
			ground.append(Rect2(Vector2(x, y), Vector2(16, 16)))
	var feet: Array[Rect2] = []
	for x: int in range(-16, 352, 16):
		feet.append(Rect2(Vector2(x, -16), Vector2(16, 16)))
	var rock := Rect2(Vector2(144, 400), Vector2(16, 16))
	var holes: Array[Dictionary] = []
	for rect: Rect2 in ground:
		holes.append({"rect": rect, "floor": 0.0, "sky": SkyRule.OPEN})
	for rect: Rect2 in feet:
		holes.append({"rect": rect, "floor": 0.0, "sky": ""})
	holes.append({"rect": rock, "floor": 0.0, "sky": SkyRule.UNDERGROUND})
	var look: Dictionary = {"rock": InstanceSurround.ROCK_EARTH, "grounds": [Color(0.4, 0.45, 0.3)], "green": 0.6}
	var field := SurroundField.new(holes, look, 3)
	var margin: float = InstanceSurround.BLEND + InstanceSurround.WANDER + 4.0
	var asked: int = 0
	var wrong: Array[String] = []
	for y: int in range(-16 - int(InstanceSurround.MARGIN), 400 + int(InstanceSurround.MARGIN), 12):
		for x: int in range(-int(InstanceSurround.MARGIN), 320 + int(InstanceSurround.MARGIN), 12):
			var at := Vector2(x, y)
			var near_ground: float = INF
			for rect: Rect2 in ground:
				near_ground = minf(near_ground, SurroundMesh.signed_distance(at, rect))
			var near_rock: float = SurroundMesh.signed_distance(at, rock)
			var near_foot: float = INF
			for rect: Rect2 in feet:
				near_foot = minf(near_foot, SurroundMesh.signed_distance(at, rect))
			if near_ground <= 0.0 or near_rock <= 0.0 or near_foot <= 0.0 or absf(near_ground - near_rock) < margin:
				continue
			asked += 1
			field.sample(at)
			var wanted: float = 0.0 if near_ground < near_rock else 1.0
			if absf(field.s_rockness - wanted) > 0.01 and wrong.size() < 6:
				wrong.append("%s rock %.2f, wanted %.0f" % [at, field.s_rockness, wanted])
	check(asked > 200 and wrong.is_empty(), "Past a footprint on a town's edge the land is the nearer of rock and ground, never rock for want of a ground hole near (FIX.1065): %d points, wrong at %s" % [asked, wrong])

func check_banked_room() -> void:
	var land := FrameLandFile.new()
	var body := {"id": 1, "level": -0.5, "storey": 0, "kind": "river", "rooms": ["7"], "course": 1}
	land.loaded = true
	land.header = {"per": 2, "frames": {"inst:brook": {"west": 0, "north": 0, "wide": 1, "deep": 1, "offset": 0, "count": 4, "bodies": [body]}}}
	land.body.resize(24)
	for k: int in 4:
		land.body[2 * 4 + k] = FrameLandFile.WATER
		land.body[4 * 4 + k] = 1
	var plate := Rect2(-0.5, -0.5, 1.0, 1.0)
	var state := {"space": &"inst:brook", "land": true, "left": {}}
	check(InstanceSurround.land_lays_floor(state, land, "7", plate), "A room of a stream in its bed has its floor from the land")
	check(not InstanceSurround.land_lays_floor(state, land, "8", plate), "A room the stream does not count among its own keeps its floor")
	check(not InstanceSurround.land_lays_floor({"space": &"inst:brook", "land": false, "left": {}}, land, "7", plate), "Without a land every room keeps its floor")
	check(InstanceSurround.land_lays_floor({"space": &"inst:brook", "land": true, "left": {"8": true}}, land, "8", plate), "A held room stays left to the land")
	body.erase("course")
	check(not InstanceSurround.land_lays_floor(state, land, "7", plate), "A lake without a bed of its own leaves the room its floor")
	land.header["frames"]["inst:brook"]["beaches"] = ["9"]
	check(InstanceSurround.land_lays_floor(state, land, "9", plate) and not InstanceSurround.land_lays_floor(state, land, "8", plate), "A stated beach alone has its floor from the land")
	check(not InstanceSurround.land_lays_floor({"space": &"inst:brook", "land": false, "left": {}}, land, "9", plate), "Without a land a beach keeps its floor")

static func faces_over(faces: PackedVector3Array, rects: Array) -> int:
	var over: int = 0
	for i: int in range(0, faces.size(), 3):
		var middle: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		for rect: Rect2 in rects:
			if SurroundMesh.signed_distance(Vector2(middle.x, middle.z), rect) < -0.01:
				over += 1
	return over

## A storey as large as Moria's biggest (631 rooms): 640 rooms in corridors and halls, and the time its
## surround takes to make, on the worker in the game, and to take up on the main thread.
func check_large() -> void:
	var holes: Array[Dictionary] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for row: int in range(60):
		for column: int in range(80):
			# Corridors every third row and column, and here and there a room off them.
			if (row % 3 != 0 and column % 3 != 0 and dice.randf() > 0.12) or holes.size() >= 640:
				continue
			holes.append({"rect": Rect2(column * 16.0, row * 16.0, 16.0, 16.0), "floor": 0.0, "sky": SkyRule.UNDERGROUND})
	var started: int = Time.get_ticks_usec()
	var made: Dictionary = SurroundMesh.make(holes, {"rock": InstanceSurround.ROCK_EARTH, "grounds": [Color.GRAY]}, 3)
	var ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var rock_mesh: ArrayMesh = SurroundMesh.mesh_of(made["rock_arrays"])
	var upload: float = (Time.get_ticks_usec() - started) / 1000.0 - ms
	print("A storey of %d rooms: surround made in %.0f ms (on the worker in the game), taken up in %.1f ms; %d points, %d triangles, tiles fine/mid/coarse %s; phases %s" % [
		holes.size(), ms, upload, made["vertices"], rock_mesh.get_faces().size() / 3, made["tiles"], made["phases"]])
	timing_check(ms < 3000.0, "made in reasonable time off the main thread: %.0f ms" % ms)
	timing_check(upload < 60.0, "and taken up on the main thread quickly: %.1f ms" % upload)

func check_way_roads() -> void:
	var room := Rect2(Vector2(100.0, 100.0), Vector2(16.0, 16.0))
	var first := Vector2(60.0, 60.0)
	var last := Vector2(160.0, 160.0)
	var south := InstanceSurround.way_strip(room, "south", 3.8, first, last)
	check(is_equal_approx(south.size.x, 3.8) and is_equal_approx(south.get_center().x, 108.0), "A road out of a south side is as wide as the far road and in the middle of the room")
	check(is_equal_approx(south.end.y, last.y) and south.position.y < room.end.y, "It runs to the land's edge and starts under the room's side")
	var shifted := InstanceSurround.way_strip(room, "south", 3.8, first, last, 2.0)
	check(is_equal_approx(shifted.get_center().x, 110.0), "A far road's sideways offset moves the strip along the side")
	var west := InstanceSurround.way_strip(room, "west", 1.6, first, last)
	check(is_equal_approx(west.position.x, first.x) and west.end.x > room.position.x and is_equal_approx(west.size.y, 1.6), "A west road runs to the land's west edge")
	check(not InstanceSurround.way_strip(room, "up", 3.8, first, last).has_area(), "A way up or down has no road strip")
	check(InstanceSurround.road_texture([]) == null, "No roads, no texture")
	check(InstanceSurround.WAY_ROAD_LOOKS.keys() == ["paved"], "Only a paved road is carried out: a dirt road's ruts are not drawn on the land yet")

func check_schema() -> void:
	check(OverlaySchema.valid_value("looks_out", {"side": "east"}), "A room may look out to the east")
	check(OverlaySchema.valid_value("looks_out", {"side": "south", "note": "over the Redhorn Pass"}), "with a note")
	check(not OverlaySchema.valid_value("looks_out", {"side": "up"}) and not OverlaySchema.valid_value("looks_out", "east")
		and not OverlaySchema.valid_value("looks_out", {"side": "east", "far": 3}), "but not up, not as a bare word, and nothing else in it")
	check(OverlaySchema.patch_error({"looks_out": {"side": "west"}}).is_empty(), "The field is in the room schema")

func check_ground_between_rooms() -> void:
	var sloping := PackedFloat32Array()
	sloping.resize(ReliefMaths.LIFT_AT + 9)
	for entry: Array in [[1, -0.5], [3, 0.5], [5, -0.5], [6, 0.5], [7, 0.5], [8, -0.5]]:
		sloping[ReliefMaths.LIFT_AT + int(entry[0])] = float(entry[1])
	var holes: Array[Dictionary] = [
		{"rect": Rect2(0.0, 0.0, 16.0, 16.0), "floor": 0.0, "sky": SkyRule.UNDERGROUND},
		{"rect": Rect2(0.0, 32.0, 16.0, 16.0), "floor": 12.0, "sky": SkyRule.UNDERGROUND},
		{"rect": Rect2(16.0, 0.0, 16.0, 16.0), "floor": 1.0, "sky": SkyRule.UNDERGROUND, "relief": sloping},
	]
	var field := SurroundField.new(holes, {"rock": Color(0.3, 0.3, 0.3)}, 7)
	var last: float = NAN
	var steepest: float = 0.0
	for step: int in range(0, 33):
		field.sample(Vector2(8.0, 16.0 + step * 0.5))
		if not is_nan(last):
			steepest = maxf(steepest, absf(field.s_base - last))
		last = field.s_base
	check(steepest < 1.0, "Between two rooms twelve apart the rock's ground rises evenly: %.2f at the most over half a unit" % steepest)
	field.sample(Vector2(8.0, 16.2))
	check(absf(field.s_base) < 0.4, "At the lower room's edge the rock's ground is that room's floor: %.2f" % field.s_base)
	field.sample(Vector2(8.0, 31.8))
	check(absf(field.s_base - 12.0) < 0.4, "At the higher room's edge it is that room's: %.2f" % field.s_base)
	field.sample(Vector2(31.0, 16.2))
	check(absf(field.s_base - 1.5) < 0.3, "Beside a sloping room's high end the rock's ground is that end's: %.2f" % field.s_base)
	field.sample(Vector2(17.0, -0.2))
	check(absf(field.s_base - 0.5) < 0.4, "Beside its low end, the low end's (between it and the room next to it): %.2f" % field.s_base)

func check_explorer() -> void:
	var xml_path: String = "user://instance-surround-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://instance-surround-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, made_up_map())
	var file: Dictionary = made_up_spaces()
	file["rooms"] = {"61": {"looks_out": {"side": "east", "note": "made up"}}}
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(file)) == OK, "The made-up overlay is written")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var baked_folder: String = BakedFixture.folder_for("instance_surround")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the made-up map is baked for the game to load")
	await BakedFixture.within(baked_folder, explore.bind(xml_path, overlay_path))

func know_only(room: String) -> void:
	DiscoveryPolicy.of(app.catalogue).configure(app.catalogue, {}, true)
	DiscoveryPolicy.of(app.catalogue).visit(room)

func check_closed_way(window: MapWindow, storey: int) -> void:
	var space := &"inst:test"
	var store: TileStore = TileStore.of(app.catalogue)
	var kept_land := FrameLandFile.of(app.catalogue)
	var land := WatchedLand.new(space)
	app.catalogue.set_meta(FrameLandFile.HELD, land)
	check_eq(InstanceSurround.ways_in_sight(app.catalogue, window, space, storey).size(), 1, "An open way out has its ground")
	check(InstanceSurround.closed_cells(app.catalogue, window, space, storey).is_empty(), "and no cell of it is the shell's")
	var kept_frame := TypedRead.dict(store.frames, str(space))
	var kept_room: String = store.frame_of.get("60", "")
	store.frames[str(space)] = {"secrets": {"60:south": {}}}
	store.frame_of["60"] = str(space)
	check(InstanceSurround.ways_in_sight(app.catalogue, window, space, storey).is_empty(), "A hidden way, closed by the shell's own rock, has none")
	var cells: Array[Rect2] = InstanceSurround.closed_cells(app.catalogue, window, space, storey)
	check_eq(cells.size(), 1, "and its outside cell is the shell's")
	store.frames.erase(str(space))
	store.frame_of.erase("60")
	if not kept_frame.is_empty():
		store.frames[str(space)] = kept_frame
	if not kept_room.is_empty():
		store.frame_of["60"] = kept_room
	app.catalogue.set_meta(FrameLandFile.HELD, kept_land)
	var cell := Rect2(48.5 * Grid.SIZE, -51.5 * Grid.SIZE, Grid.SIZE, Grid.SIZE)
	var hole: Array[Dictionary] = [{"rect": Rect2(47.5 * Grid.SIZE, -51.5 * Grid.SIZE, Grid.SIZE, Grid.SIZE), "floor": 0.0, "sky": SkyRule.OPEN}]
	for closed: bool in [false, true]:
		var look := {"shell_plane": {"file": land, "frame": str(space), "storey": 0, "origin": Vector3i.ZERO, "closed": [cell] if closed else []}}
		var field := SurroundField.new(hole, look, 1)
		check_eq(field.shell_at(cell.position), closed, "The cell past a %s way is the shell's rock only when closed" % ("closed" if closed else "open"))
		check_eq(field.shell_at(cell.end), closed, "to its far edge")
		check(not field.shell_at(cell.position - Vector2(1.0, 0.0)) and not field.shell_at(cell.end + Vector2(field.shell_step * 1.5, 0.0)),
			"and the cells beside it stay as the bake has them")

class WatchedLand:
	extends FrameLandFile
	var asked_here: Array[String] = []

	func _init(space: StringName) -> void:
		var count: int = 128
		header = {"per": 4, "frames": {str(space): {"west": 48, "north": 51, "wide": 4, "deep": 2, "offset": 0, "count": count,
			"base": 0.0, "storeys": [0, 0], "bodies": []}},
			"shells": {str(space): {"west": 48, "north": 51, "wide": 4, "deep": 2, "count": count, "storeys": {"0": 6 * count}}}, "ways_out": {str(space): [["60", "south"]]}}
		body.resize(6 * count + 16)
		for k: int in count:
			body[2 * count + k] = ROOM
		loaded = true

	func cap_of(space: StringName, shown: int = 127) -> Dictionary:
		if Threads.main():
			asked_here.append("cap")
		return super(space, shown)

	func shell_plane(space: StringName, storey: int) -> Dictionary:
		if Threads.main():
			asked_here.append("shell")
		return super(space, storey)

func check_planes_on_worker(window: MapWindow, surround: InstanceSurround) -> void:
	var kept_land := FrameLandFile.of(app.catalogue)
	var land := WatchedLand.new(surround.frame)
	app.catalogue.set_meta(FrameLandFile.HELD, land)
	InstanceSurround.threaded = true
	know_only("60")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	check(surround.building, "A town with a land and a shell is made on a worker")
	surround.finish()
	surround.process_frame_work(0.0)
	check(surround.body != null and not surround.current_land().is_empty(), "and stands with its land")
	check(land.asked_here.is_empty(), "the rock's cap and the shell's plane are worked out by the worker alone, never by the step in: %s" % [land.asked_here])
	for storey: int in [-1, 0, 1]:
		check_eq(SurroundMesh.shelled(land, surround.frame, storey), not land.shell_plane(surround.frame, storey).is_empty(),
			"the header alone says whether storey %d has a shell" % storey)
	InstanceSurround.threaded = false
	app.catalogue.set_meta(FrameLandFile.HELD, kept_land)
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")

func check_worker_path(window: MapWindow, surround: InstanceSurround) -> void:
	InstanceSurround.threaded = true
	know_only("60")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	check(surround.building and surround.body == null, "A surround not made before is made on a worker")
	surround.abandon()
	surround.finish()
	check(not surround.building and surround.body == null, "One given up while its worker ran is not taken up")
	know_only("60")
	var ahead: int = surround.prepared_made
	check(surround.prepare(app.catalogue, app.overlay, window, surround.frame, surround.level), "The same surround is asked for ahead")
	while surround.prepare_some(Time.get_ticks_usec() + 1000000):
		pass
	check(surround.prepared_made == ahead, "and is not there before its worker is done")
	surround.finish()
	check(surround.prepared_made == ahead + 1 and surround.body == null, "then kept, and not drawn")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	check(not surround.building and surround.body != null and bool(surround.stats.get("kept", false)), "The step in takes the kept one at once: %s" % [surround.stats])
	know_only("61")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(surround.building and surround.body == null, "Another one is made on a worker")
	surround.finish()
	check(not surround.building and surround.body != null and not bool(surround.stats.get("kept", true)) and surround.counts.get(SkyRule.OPEN, 0) == 1,
		"and taken up when it is done: %s" % [surround.stats])
	InstanceSurround.threaded = false

func check_finds(window: MapWindow, surround: InstanceSurround) -> void:
	InstanceSurround.threaded = true
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	var land := FrameLandFile.of(app.catalogue)
	var header: Dictionary = land.header
	var loaded: bool = land.loaded
	land.loaded = true
	know_only("61")
	ways_seen(land, "north")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "61")
	surround.finish()
	var open_ground: Node3D = surround.body
	policy.visit("60")
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(surround.building and surround.body == open_ground, "A room found on open ground leaves the old surround standing while the new one is made")
	policy.visit("2")
	ways_seen(land, "south")
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(surround.building and surround.body == open_ground, "and so does the next room found")
	var until: int = Time.get_ticks_msec() + 20000
	while surround.body == open_ground and Time.get_ticks_msec() < until:
		surround.process_frame_work(0.0)
		OS.delay_msec(1)
	check(surround.body != null and surround.body != open_ground and surround.building,
		"The work begun before the second find is not thrown away: it is shown when done, while the newest one is made")
	surround.finish()
	check(not surround.building and surround.body != null and surround.kinds.has("60") and surround.kinds.has("61"), "and the newest one comes after it")
	know_only("60")
	ways_seen(land, "south", "60")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	surround.finish()
	check(surround.body != null, "A hall under rock has its surround")
	policy.visit("61")
	surround.follow(app.catalogue, app.overlay, window, "60")
	check(surround.building and surround.body == null, "Rock that rises over the room found does not stand over it")
	surround.finish()
	check(surround.body != null and surround.kinds.has("61"), "and the new rock leaves it free")
	land.header = header
	land.loaded = loaded
	InstanceSurround.threaded = false

func ways_seen(land: FrameLandFile, side: String, room: String = "61") -> void:
	land.header = land.header.merged({"ways_out": {"inst:test": [[room, side]]}}, true)

func check_ways_in_sight(window: MapWindow, surround: InstanceSurround) -> void:
	InstanceSurround.threaded = true
	var land := FrameLandFile.of(app.catalogue)
	var header: Dictionary = land.header
	var loaded: bool = land.loaded
	land.loaded = true
	var standing: Node3D = surround.body
	var first_key: String = surround.key
	check(standing != null and not surround.building, "A surround stands before a way out comes into sight")
	ways_seen(land, "north")
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(surround.key != first_key and surround.building, "Another way out in sight has the surround made again")
	check(surround.body == standing, "and the one drawn stands until the new one is there")
	ways_seen(land, "south")
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(surround.body == standing, "It stands through a second change while the first is made")
	surround.finish()
	var last: Node3D = surround.body
	check(not surround.building and last != null and last != standing, "Then the new one takes its place")
	ways_seen(land, "north")
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(not surround.building and surround.body != null and surround.body != last, "The one made on the way was kept and is taken up at once")
	var holes: Array = surround.current_holes()
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "61")
	check(not surround.building and surround.current_holes() == holes, "Its rooms gathered afresh ask for the very same one")
	know_only("60")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	policy.seen["61"] = true
	ways_seen(land, "north", "60")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	surround.finish()
	check(surround.kinds.has("61"), "A room not entered but in sight has its place in the surround")
	check(policy.look(app.catalogue, "60", false, func(_id: String, _way: String) -> bool: return false), "It goes out of sight")
	ways_seen(land, "south", "60")
	surround.follow(app.catalogue, app.overlay, window, "60")
	surround.finish()
	check(not surround.kinds.has("61"), "and the surround made for other ways has no place for it")
	know_only("60")
	ways_seen(land, "north", "60")
	surround.follow(app.catalogue, app.overlay, window, "60")
	check(surround.building and surround.body == null, "Other rooms known leave nothing of the old one standing")
	surround.finish()
	land.header = header
	land.loaded = loaded
	InstanceSurround.threaded = false

func check_held_floor(window: MapWindow, surround: InstanceSurround) -> void:
	var court_view: MapRoomView = window.view_of("61")
	check(court_view != null and window.floor_drawn("61"), "The court's floor draws")
	if court_view == null:
		return
	var held := LandInputsFile.new()
	var court: Dictionary[String, bool] = {"61": true}
	held.held_rooms[str(&"inst:test")] = court
	surround.land_inputs = held
	surround.process_frame_work(0.0)
	var drawn_key: String = surround.key
	check(not left_hole(surround, "61"), "A held room whose floor draws is no room left to the land")
	court_view.ground.visible = false
	surround.process_frame_work(0.0)
	check(surround.key != drawn_key and left_hole(surround, "61"),
		"The surround is made again when a held room's floor stops drawing, the room left to the land: %s" % surround.key)
	court_view.ground.visible = true
	surround.process_frame_work(0.0)
	check(surround.key == drawn_key and not left_hole(surround, "61"), "and again when it draws once more")
	surround.land_inputs = null
	surround.process_frame_work(0.0)
	surround.finish()

static func sun_on(lighting: MapLighting, part: VisualInstance3D) -> float:
	var total: float = 0.0
	for light: DirectionalLight3D in [lighting.sun, lighting.rock_sun, lighting.open_sun_light]:
		if part != null and light.light_cull_mask & part.layers:
			total += light.light_energy
	return total

static func left_hole(surround: InstanceSurround, id: String) -> bool:
	return surround.holds_hole_left_to_land(id)

func explore(xml_path: String, overlay_path: String) -> void:
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "The explorer loads the made-up map")
		return
	var window: MapWindow = app.window
	var lighting: MapLighting = app.lighting
	check(app.layout.space(&"inst:test").get("display", "") == "portal", "The made-up instance is a portal: %s" % [app.layout.space(&"inst:test")])
	var entrance_storey: int = RectIndex.authored_cell(app.layout, "60").z
	var none: Array[Dictionary] = []
	var leaving: Array = [["60", "south"]]
	check(InstanceSurround.way_tiles(app.catalogue, window, &"inst:test", entrance_storey, none, leaving).size() == 1
		and InstanceSurround.way_tiles(app.catalogue, window, &"inst:test", entrance_storey - 1, none, leaving).is_empty()
		and InstanceSurround.way_tiles(app.catalogue, window, &"inst:test", entrance_storey + 1, none, leaving).is_empty(),
		"The way out's ground lies on the entrance's storey (%d) and on no other" % entrance_storey)
	var tile: Array[Dictionary] = InstanceSurround.way_tiles(app.catalogue, window, &"inst:test", entrance_storey, none, leaving)
	check(InstanceSurround.way_tiles(app.catalogue, window, &"inst:test", entrance_storey, tile, leaving).is_empty(),
		"and none where a hole already covers it")
	check_closed_way(window, entrance_storey)
	var mouth_room := Rect2(0.0, 0.0, 16.0, 16.0)
	for spot: Array in [[Vector2(8.0, 8.0), true, "in the mouth's own room"], [Vector2(8.0, 40.0), true, "in a room straight behind it"], [Vector2(24.0, 24.0), false, "in a room across a corner"],
			[Vector2(-8.0, 8.0), false, "in the room beside the mouth's"], [Vector2(-8.0, -8.0), false, "in the room beside the outside cell"], [Vector2(8.0, -24.0), false, "past the outside cell"]]:
		check(InstanceSurround.mouth_in_sight(spot[0], mouth_room, "north") == bool(spot[1]),
			"The ground outside a cave's mouth %s %s" % ["shows" if spot[1] else "does not show", spot[2]])
	app.navigator.request_room("2", true)
	await settle_scene()
	check(window.active_frame == MapLayout.WORLD and not window.surround.visible and not lighting.in_instance,
		"In the field the world is drawn and nothing surrounds it")
	check(app.rig.max_zoom >= 12000.0, "Out in the world the camera goes far out: %.0f" % app.rig.max_zoom)
	app.rig.camera.size = 3000.0
	check(SkyRule.on(app.catalogue, app.overlay).sky("60") == SkyRule.UNDERGROUND
		and SkyRule.on(app.catalogue, app.overlay).sky("61") == SkyRule.OPEN, "The hall is under rock and the court open")
	window.surround.key = ""
	app.navigator.request_room("60", true)
	await settle_scene()
	check(window.active_frame == &"inst:test", "In the hall the window draws the instance: %s" % window.active_frame)
	check(app.rig.max_zoom >= 40.0 and app.rig.max_zoom <= 250.0,
		"Inside an instance the camera goes out only a little past its rooms: %.0f" % app.rig.max_zoom)
	check(app.rig.camera.size <= app.rig.max_zoom + 0.01, "and a camera far out is pulled in on entering: %.1f against %.1f" % [app.rig.camera.size, app.rig.max_zoom])
	check(lighting.in_instance, "and the light knows it is in an instance")
	var environment: Environment = lighting.environment
	check(environment != null and environment.background_mode == Environment.BG_SKY and environment.sky != null,
		"The environment keeps its sky inside the instance")
	lighting.apply()
	check(environment.fog_mode == Environment.FOG_MODE_DEPTH and environment.fog_depth_begin > lighting.eye_distance,
		"and fogs by depth past what the camera looks at, not over the rooms: %.0f past %.0f" % [environment.fog_depth_begin, lighting.eye_distance])
	var surround: InstanceSurround = window.surround
	check(surround.visible and surround.body != null and surround.rock != null and surround.ground != null,
		"A surround stands round the instance's rooms, rock and ground")
	check(surround.counts.get(SkyRule.UNDERGROUND, 0) == 1 and surround.counts.get(SkyRule.OPEN, 0) == 1,
		"made from each room's own sky: %s" % [surround.counts])
	check(int(surround.stats.get("rock", 0)) > 0 and int(surround.stats.get("ground", 0)) > 0, "rock and ground both: %s" % [surround.stats])
	print("Surround in the explorer: %s" % [surround.stats])
	lighting.snap(lighting.sky)
	check(lighting.outside_seen and sun_on(lighting, surround.ground) > 0.5, "The hall sees the ground outside in the sun: %.2f" % sun_on(lighting, surround.ground))
	check(surround.rock != null and is_equal_approx(sun_on(lighting, surround.rock), sun_on(lighting, surround.ground)),
		"and the hill's rock beside that ground has the same sun: %.2f against %.2f" % [sun_on(lighting, surround.rock), sun_on(lighting, surround.ground)])
	lighting.frame(40.0, -1.0, false)
	surround.process_frame_work(0.0)
	check(surround.ground.visible, "A space with a room under the sky keeps its ground from above")
	surround.counts.erase(SkyRule.OPEN)
	surround.process_frame_work(0.0)
	check(surround.ground.visible, "All under rock but walled by the surround's own rock and land, the ground runs on round it from above")
	var kept_land := FrameLandFile.of(app.catalogue)
	var shelled := FrameLandFile.new()
	shelled.loaded = true
	shelled.header = {"frames": {}, "shells": {str(surround.frame): {"west": 0.0, "north": 0.0, "wide": 1, "deep": 1, "count": 64,
		"storeys": {str(surround.level): 0}}}}
	shelled.body.resize(8)
	app.catalogue.set_meta(FrameLandFile.HELD, shelled)
	surround.process_frame_work(0.0)
	check(not surround.ground.visible and surround.rock.visible, "Round a cave shell's rock the way's ground is a lone square: it does not lie there from above, the rock does")
	lighting.frame(40.0, -1.0, true)
	surround.process_frame_work(0.0)
	check(surround.ground.visible, "and in first person it is there to be looked out on")
	app.catalogue.set_meta(FrameLandFile.HELD, kept_land)
	surround.counts[SkyRule.OPEN] = 1
	lighting.frame(40.0, -1.0, false)
	surround.process_frame_work(0.0)
	timing_check(float(surround.stats.get("rooms_ms", 1e9)) < 50.0, "and the main thread's share made quickly: %.1f ms" % float(surround.stats.get("rooms_ms", -1.0)))
	var hall: Vector3 = window.center("60")
	var court: Vector3 = window.center("61")
	check(surround.height_at(Vector2(hall.x - 20.0, hall.z)) - hall.y >= InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH,
		"Rock stands west of the hall: %.2f" % (surround.height_at(Vector2(hall.x - 20.0, hall.z)) - hall.y))
	check(absf(surround.height_at(Vector2(court.x + 20.0, court.z)) - court.y) < 0.5,
		"and ground east of the court: %.2f" % (surround.height_at(Vector2(court.x + 20.0, court.z)) - court.y))
	check(surround.looking_out.has("61") and str(surround.looking_out["61"].get("side", "")) == "east",
		"The court's hand entry that it looks out is read: %s" % [surround.looking_out])
	var view: Node3D = surround.views.get("61", null)
	check(view != null, "The court that looks out has the world's view past its opening: %s" % [surround.views.keys()])
	if view != null:
		var anchor_at: Vector3 = MapHorizon.room_pose(app.layout, "2", window.origin).origin
		var court_rect: Rect2 = SurroundMesh.window_rect(app.layout.rect_of("61"), window.origin)
		var expected := Vector3(court_rect.end.x + InstanceSurround.LIP + InstanceSurround.TILE, court.y - InstanceSurround.VIEW_DROP,
			court_rect.get_center().y)
		var placed: Vector3 = view.position + anchor_at
		check(placed.distance_to(expected) < 0.5, "the anchor's tile placed just past the opening, under the floor: %s, wanted %s" % [placed, expected])
		var world: MultiMeshInstance3D = view.get_node_or_null("World") as MultiMeshInstance3D
		check(world != null and world.multimesh != null and world.multimesh.instance_count > 0,
			"with the world's kept batch in it")
		var tiles: ShaderMaterial = TypedRead.meta(view, "tiles")
		check(tiles != null and (tiles.get_shader_parameter("wedge_facing") as Vector2).is_equal_approx(Vector2(1, 0)),
			"drawn only in the wedge east of the court")
	var east_faces: int = 0
	for mesh_node: MeshInstance3D in [surround.rock, surround.ground]:
		if mesh_node == null:
			continue
		var faces: PackedVector3Array = mesh_node.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var middle: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
			var ahead: float = middle.x - (court.x + 8.0)
			if ahead > InstanceSurround.LIP + 8.0 and absf(middle.z - court.z) < ahead * 0.4 and ahead < 300.0:
				east_faces += 1
	check(east_faces == 0, "and nothing of the surround stands in that wedge: %d faces" % east_faces)
	surround.update_view(app.rig.camera, hall, true)
	check(not surround.faded, "From the orbit camera over the hall the rock is not in the way")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	check(not surround.building and bool(surround.stats.get("kept", false)), "Made again from what was kept: %s" % [surround.stats])
	check_held_floor(window, surround)
	check_worker_path(window, surround)
	check_ways_in_sight(window, surround)
	check_finds(window, surround)
	check_planes_on_worker(window, surround)
	DiscoveryPolicy.of(app.catalogue).configure(app.catalogue, {}, true)
	DiscoveryPolicy.of(app.catalogue).visit("60")
	DiscoveryPolicy.of(app.catalogue).visit("2")
	surround.key = ""
	surround.follow(app.catalogue, app.overlay, window, "60")
	surround.finish()
	check(not surround.kinds.has("61") and surround.counts.get(SkyRule.OPEN, 0) == 0,
		"With Discovery mode on a room not entered leaves no trace in the surround: %s" % [surround.counts])
	check(surround.height_at(Vector2(court.x, court.z)) - court.y >= InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH,
		"rock stands over where it is: %.2f" % (surround.height_at(Vector2(court.x, court.z)) - court.y))
	DiscoveryPolicy.of(app.catalogue).configure(app.catalogue, {}, false)
	surround.key = ""
	app.navigator.request_room("61", true)
	await settle_scene()
	check(surround.visible and surround.counts.get(SkyRule.OPEN, 0) == 1, "In the court the same surround stands")
	check(lighting.looking_out, "and the light knows the court looks out")
	app.navigator.request_room("2", true)
	await settle_scene()
	check(window.active_frame == MapLayout.WORLD and not surround.visible and not lighting.in_instance,
		"Back in the field the surround is hidden and the light is the world's")
	app.queue_free()
	await process_frame
