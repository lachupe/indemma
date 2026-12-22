# tier: map
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

# The instance sea (FIX.69): the surround round an instance runs out to the sea beside its open water and beyond its
# waterfronts' water sides (InstanceSurround, the third kind besides rock and ground), a flat sheet at the frame's sea
# level (SeaLevel.sea_level()), and GroundField.surface() answers OPEN water there.
#
# First the builder alone on made-up holes: a quay with its water side east and a street west of it; the sea is past
# the quay's east side at the level asked, the street's ground stays ground, and no sea is laid over a room. Then the
# real map: the Grey Havens (patch:mume:10231973) stand on two storeys, so their ground and water are the bake's land
# (FrameLand, FEAT.231): a body of the sea's kind drawn flat at its level in the sea's shader, the pond and marsh no
# sea, and no surround sea of the words'. The Watery Cave's instance (FIX.70) has the sea beyond Near a Dock
# (104402), a room of the sea at its mouth, and rock round its rooms under rock; a cave instance with no room of the sea
# and no waterfront (cave:mume:10273054, entered at 11136) has no sea.
#
#   ./run.sh --headless --script tests/instance_sea_smoke.gd -- --map=$(tools/store_paths.py map)
#
# The sea sheets are drawn in the sea's shader (sea_surround.gdshader, FEAT.54), a kind data/render/warm_kinds.json
# lists. Without --map only the builder's part runs. Nothing is rendered: how the sea looks is unseen.

const SpaceFixture = preload("res://tests/space_fixture.gd")
const MapSource = preload("res://tests/map_source.gd")
## A room of the Grey Havens (the space is found by it, space_holding()).
const HAVENS_ROOM: String = "mume:10673363"
## Near a Dock, the room of the sea at the Watery Cave's mouth (FIX.70), and a room of a cave instance with no room of
## the sea and no waterfront (cave:mume:10273054, ten rooms under rock).
const WATERY_DOCK: String = "104402"
const DRY_CAVE: String = "11136"

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	InstanceSurround.threaded = false
	check_builder()
	check_nearest_sea()
	check_words()
	check_pond_frame()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await check_map(map_path)
	InstanceSurround.threaded = true
	print("Instance sea smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

## make() on made-up holes: a quay (16 across) whose east side is a waterfront, seeded as gather_some() seeds it, and
## a street two rooms west.
func check_builder() -> void:
	var quay := Rect2(Vector2(0, 0), Vector2(16, 16))
	var street := Rect2(Vector2(-48, 0), Vector2(16, 16))
	var holes: Array[Dictionary] = [{"rect": quay, "floor": 0.0, "sky": SkyRule.OPEN},
		{"rect": street, "floor": 0.0, "sky": SkyRule.OPEN},
		{"rect": SurroundSea.sea_seed(quay, "east"), "floor": 0.0, "sky": SkyRule.OPEN, "sea": true, "virtual": true}]
	var look: Dictionary = {"rock": InstanceSurround.ROCK_EARTH, "grounds": [Color(0.4, 0.45, 0.3)], "green": 0.6, "sea_y": -1.2}
	var made: Dictionary = SurroundMesh.make(holes, look, 3)
	var sheet: ArrayMesh = SurroundMesh.mesh_of(made.get("sea_arrays", []))
	check(sheet != null, "A waterfront's water side makes a sheet of sea")
	if sheet == null:
		return
	var faces: PackedVector3Array = sheet.get_faces()
	var level: bool = true
	var over_room: int = 0
	var east: int = 0
	var far: float = 0.0
	for index: int in range(0, faces.size(), 3):
		var middle: Vector3 = (faces[index] + faces[index + 1] + faces[index + 2]) / 3.0
		level = level and absf(middle.y + 1.2) < 0.001
		for rect: Rect2 in [quay, street]:
			if SurroundMesh.signed_distance(Vector2(middle.x, middle.z), rect) < -0.5:
				over_room += 1
		if middle.x > quay.end.x + 30.0 and absf(middle.z - 8.0) < 8.0:
			east += 1
		far = maxf(far, middle.x)
	check(level, "The sheet is flat at the sea level asked (-1.2)")
	check(over_room == 0, "and lies over no room: %d faces" % over_room)
	check(east > 0 and far > InstanceSurround.SKIRT * 0.5, "It runs out east past the quay and over the skirt: %d faces, out to %.0f" % [east, far])
	var field: SurroundField = made.get("field", null)
	check(field != null, "The field is kept for asking the sea")
	if field != null:
		field.sample(Vector2(quay.end.x + 30.0, 8.0))
		check(field.s_sea > 0.9 and field.s_height < -1.2, "Past the quay's water side: sea %.2f, its bed at %.2f under the water" % [field.s_sea, field.s_height])
		field.sample(Vector2(street.position.x - 3.0, 8.0))
		check(field.s_sea < 0.1, "Beside the street, far from the water: ground (sea %.2f)" % field.s_sea)
	var dry: Dictionary = SurroundMesh.make(holes.slice(0, 2), look, 3)
	check(SurroundMesh.mesh_of(dry.get("sea_arrays", [])) == null and dry.get("field", null) == null,
		"Without a sea hole nothing of the sea is made")
	var levelless: Dictionary = look.duplicate()
	levelless.erase("sea_y")
	check(SurroundMesh.mesh_of(SurroundMesh.make(holes, levelless, 3).get("sea_arrays", [])) == null,
		"and with no sea level neither")
	# A waterfront's face (FIX.73's quays and piers): its seed starts SEA_FRONT_LIP under the room, and the sea meets the
	# side with no ground between, all along it, whatever the shore's wandering line does elsewhere.
	var fronted: Array[Dictionary] = [holes[0], holes[1], {"rect": SurroundSea.sea_seed(quay, "east", GroundKinds.SEA_FRONT_LIP),
		"floor": 0.0, "sky": SkyRule.OPEN, "sea": true, "front": true, "virtual": true}]
	var front_field: SurroundField = SurroundMesh.make(fronted, look, 3).get("field", null)
	var dry_at: Array[float] = []
	if front_field != null:
		for along: float in [0.5, 4.0, 8.0, 12.0, 15.5]:
			front_field.sample(Vector2(quay.end.x + 0.3, along))
			if front_field.s_sea < 0.99:
				dry_at.append(along)
	check(front_field != null and dry_at.is_empty(), "The sea meets a quay's water side all along it: dry at %s" % [dry_at])
	print("Builder: %d sea faces" % (faces.size() / 3))

## FIX.223, as a rule: wherever the sea's holes are clearly nearer than any room's, the surround is sea, however the field's
## flood reached that tile first. Made-up holes: a long row of shore rooms seeding no sea, with the gulf's water at both
## ends. The flood steps four ways, so far out from the middle of the shore it comes from the shore first. Before the fix the tiles north of the shore were reached first from the shore rooms and
## kept only them, so a strip of ground ran out between the quays' water.
func check_nearest_sea() -> void:
	var dry: Array[Rect2] = []
	for x: int in range(0, 480, 16):
		dry.append(Rect2(Vector2(x, 0), Vector2(16, 16)))
	# The gulf's water beside the shore, both ends: rooms of the sea reaching thirteen rooms north. The surround reaches
	# MARGIN past them, and north of their ends, out from the middle of the shore, the sea is nearer but the shore's flood first.
	var wet: Array[Rect2] = [Rect2(Vector2(-48, -200), Vector2(32, 216)), Rect2(Vector2(496, -200), Vector2(32, 216))]
	var holes: Array[Dictionary] = []
	for rect: Rect2 in dry:
		holes.append({"rect": rect, "floor": 0.0, "sky": SkyRule.OPEN})
	for rect: Rect2 in wet:
		holes.append({"rect": rect, "floor": 0.0, "sky": SkyRule.OPEN, "sea": true, "virtual": true})
	var look: Dictionary = {"rock": InstanceSurround.ROCK_EARTH, "grounds": [Color(0.4, 0.45, 0.3)], "green": 0.6, "sea_y": -1.2}
	var field: SurroundField = SurroundMesh.make(holes, look, 3).get("field", null)
	check(field != null, "Shore rooms between two quays and open sea: the field is made")
	if field == null:
		return
	var margin: float = InstanceSurround.BLEND + InstanceSurround.WANDER + 4.0
	var asked: int = 0
	var dry_at: Array[Vector2] = []
	for y: int in range(-200 - int(InstanceSurround.MARGIN) + 8, -20, 12):
		for x: int in range(0, 480, 12):
			var at := Vector2(x, y)
			var near_dry: float = INF
			for rect: Rect2 in dry:
				near_dry = minf(near_dry, SurroundMesh.signed_distance(at, rect))
			var near_sea: float = INF
			for rect: Rect2 in wet:
				near_sea = minf(near_sea, SurroundMesh.signed_distance(at, rect))
			if near_sea + margin >= near_dry:
				continue
			asked += 1
			field.sample(at)
			if field.s_sea < 0.9:
				dry_at.append(at)
	check(asked > 20 and dry_at.is_empty(), "Where the sea is clearly nearer than any room the surround is sea (%d points asked, ground at %s)" % [asked, dry_at.slice(0, 6)])

## Which rooms of water are the sea's by their words (SeaLevel.sea_words()): a name of inland water keeps a room
## out whatever its words say (the Grey Havens' Sparkling Pond speaks of "the call of the sea"), the sea's words make it
## the sea, inland words keep it out, waves alone make it the sea.
func check_words() -> void:
	var cases: Array = [
		["Sparkling Pond", "The waves of the lake lap up against your craft. The call of the sea to the soul.", -1],
		["Swampy Shoreline", "The water from the Gulf of Lhun often runs into this area.", -1],
		["Marsh", "The swampy terrain runs directly up to the city wall.", -1],
		["Windblown Jetty", "The rocks of the harbour, as the waves of the Gulf of Lhun splash upon them.", 1],
		["Sandy Shore", "The water quickly rushes in and out here and with each passing wave stones are tossed about.", 1],
		["Calm Water", "The water is still and clear; reeds grow by the shore of the lake.", -1],
		["Deep Water", "Dark water.", 0]]
	var wrong: Array = []
	for case: Array in cases:
		if SeaLevel.sea_words(case[0], case[1]) != int(case[2]):
			wrong.append(case[0])
	check(wrong.is_empty(), "Rooms of water are the sea's by their words, ponds and marshes not: wrong %s" % [wrong])

## A made-up map: an instance holding only a pond (with waves and a sandy bank) has no sea and no sea level; one holding
## a harbour's water has its sea level there.
func check_pond_frame() -> void:
	var xml_path: String = "user://instance-sea-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://instance-sea-test-%d.json" % OS.get_process_id()
	var room := func(id: String, name: String, cell: Vector2i, terrain: String, words: String, exits: Dictionary) -> String:
		return SeedMaps.room(id, "", name, Vector3i(cell.x, cell.y, 0), terrain, exits, [["description", words]])
	var rooms: PackedStringArray = [
		room.call("1", "Field", Vector2i(0, 0), "FIELD", "Grass.", {"north": "60", "east": "2"}),
		room.call("2", "Field by the Harbour Gate", Vector2i(1, 0), "FIELD", "Grass.", {"west": "1", "north": "70"}),
		room.call("60", "Still Pond", Vector2i(50, 50), "WATER", "Small waves lap at the sandy bank of the pond.", {"south": "1", "east": "61"}),
		room.call("61", "Sandy Bank", Vector2i(51, 50), "FIELD", "A sandy bank.", {"west": "60"}),
		room.call("70", "Harbour Water", Vector2i(80, 50), "WATER", "The salty water of the harbour heaves.", {"south": "2", "east": "71"}),
		room.call("71", "Quayside", Vector2i(81, 50), "FIELD", "Stone flags.", {"west": "70"})]
	SeedMaps.write(xml_path, SeedMaps.join(rooms))
	var spaces: Dictionary = SpaceFixture.file({
		"inst:pond": {"rooms": ["60", "61"], "front": "1 north", "origin": "hand", "display": "instance",
			"evidence": "a pond and its bank (made up)"},
		"inst:harbour": {"rooms": ["70", "71"], "front": "2 north", "origin": "hand", "display": "instance",
			"evidence": "a harbour's water and its quay (made up)"}})
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(spaces)) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(overlay_path), map), "The overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	bake_made_up(map, overlay)
	check(not SeaLevel.open_water(map, "60", "", overlay), "A pond with waves and a sandy bank seeds no sea")
	var pond: float = SeaLevel.sea_level(map, &"inst:pond", 0, overlay)
	check(is_nan(pond), "and a frame holding only a pond has no sea level: %s" % pond)
	check(SeaLevel.open_water(map, "70", "", overlay), "The harbour's water is the sea")
	var harbour: float = SeaLevel.sea_level(map, &"inst:harbour", 0, overlay)
	check(is_equal_approx(harbour, RectIndex.room_transform(map.layout, "70", &"inst:harbour", Vector3i.ZERO).origin.y),
		"and its frame's sea level is that room's floor: %s" % harbour)
	# A waterfront beside the harbour's water: the sea stands SEA_DROP under the quay, not flush with it.
	overlay.data["rooms"]["71"] = {"waterfront": {"kind": "quay", "deck": "stone", "water_sides": ["west"], "evidence": "made up"}}
	bake_made_up(map, overlay)
	var quayed: float = SeaLevel.sea_level(map, &"inst:harbour", 0, overlay)
	var quay_floor: float = RectIndex.room_transform(map.layout, "71", &"inst:harbour", Vector3i.ZERO).origin.y
	check(is_equal_approx(quayed, minf(harbour, quay_floor - GroundKinds.SEA_DROP)),
		"With a quay the sea stands SEA_DROP under it: %s (quay %s)" % [quayed, quay_floor])
	for path: String in [xml_path, overlay_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and not app.window.surround.building)
	for frame: int in range(5):
		await process_frame

## The Watery Cave's instance (cave:hand:watery-cave, FIX.70): Near a Dock (104402), a room of water whose words open on
## the ocean to the west, stands at the cave's mouth, so the instance has the sea beyond it -- the sea outside the mouth
## (the Coordinator's decision, 2026-10-04) -- while the rock stays round the rooms under rock (the cave behind A Watery
## Cave, Tunnel's End 1125, 1126...): a probe straight out from 104402 where no room stands is sea, and one a little past
## a side of a room under rock, clear of 104402 by more than the shore's band, is not.
func check_watery_cave(catalogue: MapCatalogue) -> void:
	if not catalogue.room_table.has(WATERY_DOCK) or not catalogue.room_table.has("1126"):
		return
	var layout: MapLayout = catalogue.layout
	var window: MapWindow = app.window
	var surround: InstanceSurround = window.surround
	var gate: Vector3i = layout.cell_of("1122")
	var west := Vector3i(gate.x - 1, gate.y, gate.z)
	var claims: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
	var havens: StringName = space_holding(layout, HAVENS_ROOM)
	check(gate == Vector3i(62, -76, 0) and str(claims.get(west, "")) == str(havens) and layout.rooms_at(MapLayout.WORLD, west).is_empty(),
		"The Grey Havens' outside takes the cell west of Harlond East Gate (%s), no room of the world there: %s, %s"
			% [west, claims.get(west, "none"), layout.rooms_at(MapLayout.WORLD, west)])
	var mouth_space: StringName = space_holding(layout, "mume:14662915")
	var mouth_front: Dictionary = layout.front_way(mouth_space)
	var fit: Variant = layout.space(mouth_space).get("front_fit")
	var mouth_at: Vector2 = (fit as Dictionary).get("at", Vector2.INF) if fit is Dictionary else Vector2.INF
	var mouth_size: Vector2 = (fit as Dictionary).get("size", Vector2.ZERO) if fit is Dictionary else Vector2.ZERO
	check(str(mouth_front.get("room", "")) == "104383" and layout.centre_of("104383").is_equal_approx(Vector2(61.0, -75.0))
			and layout.dims_of("104383").is_equal_approx(Vector2(1.0, 1.0)) and mouth_size.x > 0.0 and mouth_size.x < 0.5 and mouth_size.y < 0.5
			and absf(mouth_at.x - 61.0) + mouth_size.x * 0.5 <= 0.5 and mouth_at.y < -75.0 and mouth_at.y - mouth_size.y * 0.5 >= -75.5 - 0.001,
		"The watery cave's mouth stands small inside The Gulf of Lhun against its south side, the gulf its whole cell: anchor %s, mouth %s by %s, gulf %s %s"
			% [mouth_front.get("room", ""), mouth_at, mouth_size, layout.centre_of("104383"), layout.dims_of("104383")])
	app.navigator.request_room(WATERY_DOCK, true)
	await settle_scene()
	var frame: StringName = window.active_frame
	check(frame != MapLayout.WORLD and frame == layout.frame_of("1126") and frame == layout.frame_of(WATERY_DOCK),
		"Near a Dock and the Watery Cave stand in one instance: %s" % frame)
	check(SeaLevel.open_water(catalogue, WATERY_DOCK, "", app.overlay), "Near a Dock is the sea's water by its words")
	var storey: int = RectIndex.authored_cell(layout, WATERY_DOCK).z
	var level: float = SeaLevel.sea_level(catalogue, frame, storey, app.overlay)
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	var entry: Dictionary = land.entry(frame)
	var sea_body: Dictionary = {}
	for body: Variant in (entry.get("bodies", []) as Array):
		if str((body as Dictionary).get("kind", "")) == "sea":
			sea_body = body as Dictionary
			break
	var drawn: Node = surround.find_child("FrameLand", true, false)
	check(not is_nan(level) and FrameLandFile.has(catalogue, frame) and not sea_body.is_empty()
			and is_equal_approx(float(sea_body.get("level", NAN)), level)
			and (sea_body.get("rooms", []) as Array).has(WATERY_DOCK) and FrameLandFile.sea_room(layout, WATERY_DOCK),
		"The watery cave's frame land keeps the sea at sea_level(): %s, body %s" % [level, sea_body])
	check(surround.waters.sea == null and is_nan(surround.waters.sea_y) and drawn != null and drawn.get_node_or_null("Land") != null
			and surround.find_child("Ground", true, false) == null,
		"In the watery cave the window draws the frame's land, no surround sea or ground: sea %s, sea_y %s" % [surround.waters.sea, surround.waters.sea_y])
	var sheet: MeshInstance3D = drawn.get_node_or_null("Water%d" % int(sea_body.get("id", 0))) as MeshInstance3D if drawn != null else null
	check(sheet != null and sheet.mesh != null, "The watery cave's sea body %s has its sheet" % [sea_body.get("rooms", [])])
	if sheet != null and sheet.mesh != null:
		var wanted: float = float(sea_body.get("level", NAN)) - RectIndex.units(window.origin).y
		var flat: bool = true
		for point: Vector3 in sheet.mesh.get_faces():
			flat = flat and absf(point.y - wanted) < 0.01
		check(flat, "flat at the body's level %.2f" % wanted)
		check(sheet.material_override == SurroundSea.sea_material(), "drawn in the sea's shader")
	var rects: Array[Rect2] = []
	for id: String in SpaceRead.members_at(layout, frame, storey):
		if catalogue.drawn(id):
			rects.append(SurroundMesh.window_rect(layout.rect_of(id), window.origin))
	var dock: Rect2 = SurroundMesh.window_rect(layout.rect_of(WATERY_DOCK), window.origin)
	var seas: Array[String] = []
	var dry: Array[String] = []
	for side: String in ["north", "east", "south", "west"]:
		var facing: Vector2 = InstanceSurround.SIDE_FACING[side]
		var at: Vector2 = dock.get_center() + facing * (dock.size.dot(facing.abs()) * 0.5 + InstanceSurround.TILE * 0.5)
		var covered: bool = false
		for other: Rect2 in rects:
			covered = covered or SurroundMesh.signed_distance(at, other) < InstanceSurround.TILE * 0.5
		if covered:
			continue
		var probe: Dictionary = land.body_at(frame, Vector2(at.x / Grid.SIZE + window.origin.x, window.origin.y - at.y / Grid.SIZE))
		if str(probe.get("kind", "")) == "sea" and is_equal_approx(float(probe.get("level", NAN)), level):
			seas.append(side)
		else:
			dry.append("%s %s" % [side, str(probe.get("kind", "land"))])
	check(not seas.is_empty(), "Beyond Near a Dock the frame land is sea: %s (not: %s)" % [seas, dry])
	app.navigator.request_room("1126", true)
	await settle_scene()
	check(window.active_frame == frame, "1126 is drawn in the same instance: %s" % window.active_frame)
	var cave: Array[String] = []
	var holders: Array[StringName] = [frame]
	for sid: StringName in SpaceRead.space_ids(layout):
		if StringName(str(layout.space(sid).get("parent", ""))) == frame:
			holders.append(sid)
	for sid: StringName in holders:
		for id: String in SpaceRead.members_of(layout, sid):
			if layout.frame_of(id) == frame and catalogue.drawn(id) and SkyRule.on(catalogue, app.overlay).sky(id) == SkyRule.UNDERGROUND:
				if not cave.has(id):
					cave.append(id)
	check(cave.has("1126"), "Its cave's rooms, 1126 among them, are under rock: %s" % [cave])
	for id: String in cave:
		rects.append(SurroundMesh.window_rect(layout.rect_of(id), window.origin))
	dock = SurroundMesh.window_rect(layout.rect_of(WATERY_DOCK), window.origin)
	var rock_probes: int = 0
	var wet: Array[String] = []
	for id: String in cave:
		var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(id), window.origin)
		for side: String in ["north", "east", "south", "west"]:
			var facing: Vector2 = InstanceSurround.SIDE_FACING[side]
			var at: Vector2 = rect.get_center() + facing * (rect.size.dot(facing.abs()) * 0.5 + 2.0)
			var covered: bool = false
			for other: Rect2 in rects:
				covered = covered or SurroundMesh.signed_distance(at, other) < 0.0
			if covered or SurroundMesh.signed_distance(at, dock) < 2.0 + InstanceSurround.WANDER + InstanceSurround.BLEND:
				continue
			rock_probes += 1
			var probe: Dictionary = land.body_at(frame, Vector2(at.x / Grid.SIZE + window.origin.x, window.origin.y - at.y / Grid.SIZE))
			if str(probe.get("kind", "")) == "sea":
				wet.append("%s %s" % [id, side])
	check(rock_probes > 0 and wet.is_empty(), "Round its rooms under rock away from the mouth there is no sea: %d probes, sea at %s" % [
		rock_probes, wet])
	print("Watery cave: %s, sea level %.2f, sea beyond Near a Dock %s; %d cave rooms under rock %s, %d probes beside them" % [
		frame, level, seas, cave.size(), cave, rock_probes])

func check_map(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var havens: StringName = space_holding(layout, HAVENS_ROOM)
	var members: Array[String] = SpaceRead.members_at(layout, havens, 0)
	check(not members.is_empty(), "The Grey Havens' storey 0 has rooms")
	if members.is_empty():
		return
	# The Grey Havens stand on two storeys: their ground and water are the bake's land (FrameLand, FEAT.231), its sea a body of the
	# sea's kind, never the surround's sea of the words.
	check(FrameLandFile.has(layout.catalogue(), havens), "The Grey Havens have a land of the bake's (frame_land.bin)")
	var e: Dictionary = FrameLandFile.of(layout.catalogue()).entry(havens)
	var sea_bodies: Array[Dictionary] = []
	for body: Variant in e.get("bodies", []):
		if str((body as Dictionary).get("kind", "")) == "sea":
			sea_bodies.append(body)
	check(not sea_bodies.is_empty(), "and their land keeps the sea: a body of the sea's kind (%s)" % [e.get("bodies", [])])
	var inland_water: Array[String] = []
	for id: String in ["1712", "1713", "1715", "1716", "1717", "1718"]:
		if catalogue.room_table.has(id) and layout.frame_of(id) == havens and FrameLandFile.sea_room(layout, id):
			inland_water.append(id)
	check(inland_water.is_empty(), "The Grey Havens' pond and marsh are no sea: %s" % [inland_water])
	app.navigator.request_room(members[0], true)
	await settle_scene()
	var window: MapWindow = app.window
	var surround: InstanceSurround = window.surround
	check(window.active_frame == havens and surround.visible, "In the Grey Havens the window draws the instance: %s" % window.active_frame)
	check(surround.waters.sea == null, "The surround lays no sea of its own over a frame with a land")
	var drawn: Node = surround.find_child("FrameLand", true, false)
	check(drawn != null and drawn.get_node_or_null("Land") != null, "The land is drawn under the instance")
	check(surround.find_child("Ground", true, false) == null, "The surround lays no ground of its own over a frame with a land")
	# FIX.494: the land's arrays are made on the surround's worker (InstanceSurround.make_all()); taking it up makes nodes and meshes only.
	timing_check(float(surround.stats.get("take_ms", 1e9)) < 16.0,
		"and taking the surround up with its land is quick: %.1f ms" % float(surround.stats.get("take_ms", -1.0)))
	for body: Dictionary in sea_bodies:
		var sheet: MeshInstance3D = drawn.get_node_or_null("Water%d" % int(body["id"])) as MeshInstance3D if drawn != null else null
		check(sheet != null and sheet.mesh != null, "The sea body %s has its sheet" % [body.get("rooms", [])])
		if sheet == null or sheet.mesh == null:
			continue
		var wanted: float = float(body["level"]) - RectIndex.units(window.origin).y
		var flat: bool = true
		for point: Vector3 in sheet.mesh.get_faces():
			flat = flat and absf(point.y - wanted) < 0.01
		check(flat, "flat at the body's level %.2f" % wanted)
		# FEAT.54: drawn as a room of the sea is (sea_surround.gdshader), and the shader warm-up knows the kind ahead.
		var kinds: Array[Dictionary] = ShaderWarmup.new().kinds_of(sheet)
		var shipped: Array[Dictionary] = ShaderWarmup.read_file(ShaderWarmup.SHIPPED)
		var known: bool = not kinds.is_empty()
		for kind: Dictionary in kinds:
			var listed: bool = false
			for each: Dictionary in shipped:
				listed = listed or (str(each["m"]) == str(kind["m"]) and int(each["f"]) == int(kind["f"]))
			known = known and listed
		check(sheet.material_override == SurroundSea.sea_material() and known,
			"drawn in the sea's shader, a kind the shipped warm-up list has: %s" % [kinds])
	print("Grey Havens: %d bodies, sea %s" % [(e.get("bodies", []) as Array).size(), sea_bodies])
	await check_watery_cave(catalogue)
	# A cave instance with no room of the sea and no waterfront has no sea: cave:mume:10273054's (11136, ten rooms under rock).
	if catalogue.room_table.has(DRY_CAVE):
		app.navigator.request_room(DRY_CAVE, true)
		await settle_scene()
		var frame: StringName = window.active_frame
		check(frame != MapLayout.WORLD and frame != havens and frame == layout.frame_of(DRY_CAVE), "In the cave instance of %s (%s): %s" % [DRY_CAVE, catalogue.room_table.name_of(DRY_CAVE), frame])
		var watery: Array[String] = []
		for id: String in SpaceRead.members_at(layout, frame, RectIndex.authored_cell(layout, DRY_CAVE).z):
			if SeaLevel.open_water(catalogue, id, "", app.overlay) or not GroundKinds.sea_sides(app.overlay.resolve(catalogue, id)).is_empty():
				watery.append(id)
		check(watery.is_empty(), "It has no room of the sea and no waterfront: %s" % [watery])
		check(surround.waters.sea == null and is_nan(surround.waters.sea_y), "A cave instance with neither has no sea: %s" % [surround.waters.sea_y])
		check(is_nan(SeaLevel.sea_level(catalogue, frame, RectIndex.authored_cell(layout, DRY_CAVE).z, app.overlay)),
			"and no sea level")
	app.queue_free()
	await process_frame
