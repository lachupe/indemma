# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const Waterfalls = preload("res://src/runtime/world/waterfalls.gd")
const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

const DROP: float = 4.0
const DARK_MARGIN: float = 0.25

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

func fall_entry(side: String = "", partner: String = "across", role: String = "") -> Dictionary:
	return {"waterfall": {"side": side, "partner": partner, "role": role, "basis": "test", "origin": "reading", "evidence": "test"}}

func made_up() -> Array:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "WATER", {"east": "2"})
	add_room(map, "2", Vector3i(1, 0, 0), "WATER", {"west": "1"})
	add_room(map, "3", Vector3i(0, 2, 0), "WATER", {"east": "4"})
	add_room(map, "4", Vector3i(1, 2, 0), "WATER", {"west": "3", "east": "13"})
	add_room(map, "13", Vector3i(2, 2, 0), "WATER", {"west": "4"})
	add_room(map, "5", Vector3i(0, 4, 0), "FIELD", {"east": "6"})
	add_room(map, "6", Vector3i(1, 4, 0), "FIELD", {"west": "5"})
	add_room(map, "8", Vector3i(3, 0, 0), "WATER", {"east": "7"})
	add_room(map, "7", Vector3i(4, 0, 0), "SHALLOW", {"west": "8"})
	add_room(map, "9", Vector3i(0, 6, 0), "WATER", {"east": "10"})
	add_room(map, "10", Vector3i(1, 6, 0), "WATER", {"west": "9"})
	add_room(map, "11", Vector3i(3, 4, 0), "WATER", {"down": "12"})
	add_room(map, "12", Vector3i(3, 4, -1), "WATER", {"up": "11"})
	add_room(map, "14", Vector3i(3, 6, 0), "FIELD", {"east": "15"})
	add_room(map, "16", Vector3i(3, 8, 0), "FIELD", {"east": "17"})
	add_room(map, "17", Vector3i(4, 8, 0), "FIELD", {"west": "16"})
	add_room(map, "18", Vector3i(0, 8, 0), "FIELD", {"east": "19"})
	add_room(map, "19", Vector3i(1, 8, 0), "FIELD", {"west": "18"})
	add_room(map, "15", Vector3i(4, 6, 0), "FIELD", {"west": "14"})
	var overlay := MapOverlay.new()
	var upper: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 4), Vector2i(3, 0), Vector2i(1, 6)]
	BakedFixture.land(map.layout, func(x: int, y: int) -> float: return 3.0 + (2.0 * DROP if Vector2i(x, y) in upper else 0.0))
	overlay.set_room_entry("1", fall_entry())
	overlay.set_room_entry("3", fall_entry())
	overlay.set_room_entry("5", fall_entry())
	overlay.set_room_entry("8", fall_entry("east", "across", "top"))
	overlay.set_room_entry("7", fall_entry("west", "across", "foot"))
	overlay.set_room_entry("9", fall_entry("east", "across", "top"))
	overlay.set_room_entry("11", fall_entry("south", "down", "top"))
	overlay.set_room_entry("14", fall_entry("west", "wall"))
	var holed: Dictionary = fall_entry("west", "wall")
	(holed["waterfall"] as Dictionary).merge({"hole": 4.6, "width": 1.6})
	overlay.set_room_entry("16", holed)
	overlay.set_room_entry("18", holed.duplicate(true))
	overlay.set_room_entry("15", fall_entry("west", "wall"))
	bake_made_up(map, overlay)
	return [map, overlay]

func run() -> void:
	connected_cascade()
	await synthetic()
	await secret_arch()
	await water_foot()
	var map_path: String = ""
	var census: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
		if argument == "--census": census = true
	if not map_path.is_empty():
		await real_map(map_path, census)
	print("Waterfalls smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func land_with_rock(frame: String, west: int, north: int) -> FrameLandFile:
	var land := FrameLandFile.new()
	var heights := PackedByteArray()
	heights.resize(32)
	for column: int in range(16):
		heights.encode_s16(2 * column, 9000 if column < 7 else 0)
	var rows := PackedByteArray()
	for row: int in range(8): rows.append_array(heights)
	rows.resize(128 * 6)
	land.header = {"per": 8, "frames": {frame: {"west": west, "north": north, "wide": 2, "deep": 1, "offset": 0, "count": 128, "bodies": []}}}
	land.body = rows
	land.loaded = true
	return land

func rock_past_a_side() -> void:
	var land := land_with_rock("f", 0, 0)
	var side := Vector2(0.5, 0.0)
	check(absf(Waterfalls.rock_beyond(land, &"f", side, Vector2.LEFT, 6.1) - Grid.SIZE / 8.0) < 0.001, "The rock is found where the land rises, a point past the side")
	check(is_nan(Waterfalls.rock_beyond(land, &"f", side, Vector2.LEFT, 95.0)), "no rock where the land stays under the hole")
	check(is_nan(Waterfalls.rock_beyond(land, &"f", side, Vector2.RIGHT, 6.1)), "nor on the open side")
	check(is_nan(Waterfalls.rock_beyond(land, &"g", side, Vector2.LEFT, 6.1)), "nor in a frame with no land")
	var cliff := func(cell: Vector2) -> float: return clampf((cell.x - 0.25) * 40.0, 0.0, 5.0)
	var face: Vector2 = Waterfalls.slope_face(cliff, Vector2(0.5, 0.0), Vector2.RIGHT, 2.0, 4.0)
	check(face.x < 0.0 and face.y > face.x, "A cliff inside the room takes the hole on its slope, leaning back with it: %s" % str(face))
	check(is_nan(Waterfalls.slope_face(cliff, Vector2(0.5, 0.0), Vector2.RIGHT, 2.0, 6.0).x), "none where the cliff is lower than the hole")
	var slope := func(cell: Vector2) -> float: return clampf((cell.x - 0.321) * 43.0, 0.0, 5.0)
	var rock: Vector2 = Waterfalls.slope_face(slope, Vector2(0.5, 0.0), Vector2.RIGHT, 2.4, 4.8)
	var lip := Vector3(rock.x, 2.4, 0.0)
	var water := Waterfalls.path_of({"profile": PackedVector3Array([lip, Vector3(rock.x, 0.0, 0.0)]), "lip": lip, "out": Vector3.LEFT, "drop": 2.4,
		"scale": 1.0, "lean": (rock.y - rock.x) / 2.4, "hanging": true, "wall": true})
	var buried: int = 0
	for k: int in range(2, water.size()):
		if water[k].y > 0.0 and water[k].y < float(slope.call(Vector2(0.5 + water[k].x / Grid.SIZE, 0.0))):
			buried += 1
	check(buried == 0, "Water from a hole in a slope is thrown clear of the rock under it: %d points inside" % buried)

	var bulge := func(cell: Vector2) -> float:
		return clampf(((cell.x - 0.5) * Grid.SIZE - clampf(cell.y * Grid.SIZE - 1.0, 0.0, 2.0)) * 0.8 + 2.4, 0.0, 4.0)
	var recess := {"columns": Waterfalls.rock_columns(bulge, Vector2(0.5, 0.0), Vector2.RIGHT, Vector2(0.0, Waterfalls.HOLE_COLUMN / Grid.SIZE), 20),
		"first": -20.0 * Waterfalls.HOLE_COLUMN, "near": -Waterfalls.HOLE_SEEK * Grid.SIZE, "step": Waterfalls.SLOPE_STEP * Grid.SIZE, "face": 0.0, "base": 0.0}
	var dark: PackedVector3Array = Waterfalls.hole_mesh({"out": Vector3.LEFT, "lip": Vector3(0.0, 2.4, 0.0), "scale": 1.0, "width": 6.67,
		"hole_high": 2.4, "recess": recess}).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var off_rock: int = 0
	var deep: int = 0
	var top: float = 0.0
	for v: Vector3 in dark:
		var wanted: float = (v.y - 2.4) / 0.8 + clampf(-v.z - 1.0, 0.0, 2.0)
		deep += 1 if -v.z >= 3.0 else 0
		top = maxf(top, v.y)
		if v.y < 3.7 and absf(v.x + Waterfalls.OPENING_OFF - wanted) > 0.01:
			off_rock += 1
	check(deep > 0 and off_rock == 0, "Each point of a hole's dark lies on the rock behind it at its own height: %d of %d points off it" % [off_rock, dark.size()])
	check(top > 3.6 and top <= 4.001, "The dark ends where the rock ends: top %.2f" % top)

	var basin := {"side": "east", "partner": "wall", "basin": 10.0, "drop": 12.2}
	check(OverlaySchema.valid_value("waterfall", basin) and not OverlaySchema.valid_value("waterfall", basin.merged({"behind": "opening"})), "Only a closed side can overlook a basin")
	var edge := Vector3(8.0, 6.0, 0.0)
	var foot := Waterfalls.basin_foot(land, &"f", edge, Vector3.LEFT, 10.0, Vector3i.ZERO)
	check(foot.x > edge.x and foot.y < edge.y and is_equal_approx(foot.y, Waterfalls.BASIN_DEPTH), "Pool lies below and beyond the path, measured from its own bed")
	var pool := Waterfalls.pool_mesh({"profile": PackedVector3Array([foot]), "width": 9.6, "scale": 1.0, "basin": 10.0, "out": Vector3.LEFT, "tint": Color.WHITE})
	var extent := pool.get_aabb()
	check(extent.position.x >= edge.x - 0.001 and extent.end.y < edge.y, "Even the near shore is clear of the dry path")

func connected_cascade() -> void:
	var upper := {"side": "east", "partner": "wall", "drop": 36.0, "basin": 9.0, "cascade": "gorge"}
	var lower := {"side": "east", "partner": "wall", "drop": 6.0, "behind": "opening", "cascade": "gorge"}
	check(OverlaySchema.valid_value("waterfall", upper) and OverlaySchema.valid_value("waterfall", lower), "The basin can sit below a high cliff")
	check(not OverlaySchema.valid_value("waterfall", lower.merged({"drop": 36.0}, true)), "The outlet stays at the ordinary wall scale")
	check(not OverlaySchema.valid_value("waterfall", upper.merged({"cascade": ""}, true)), "A tall fall names its connected course")
	var map := MapCatalogue.new()
	var entries: Dictionary[String, Dictionary] = {"1": upper, "2": lower, "3": lower.merged({"cascade": "other"}, true)}
	var sources := Waterfalls.cascade_sources(entries, map.layout)
	check(sources.size() == 1 and sources.get("2") == "1", "Only the named lower fall joins the upper cataract")
	var policy := DiscoveryPolicy.new()
	policy.enabled = true
	policy.visited["1"] = true
	check(Waterfalls.cascade_rooms(["1"], sources, policy) == ["1"], "The upper view does not reveal the undiscovered lower reach")
	policy.visited["2"] = true
	check(Waterfalls.cascade_rooms(["1"], sources, policy) == ["1", "2"], "The mapped cascade stays joined from above")
	check(Waterfalls.cascade_rooms(["2"], sources, policy) == ["2", "1"], "The mapped cascade stays joined from below")
	check(Waterfalls.cascade_rooms(["1", "2"], sources, policy).size() == 2, "Overlapping views do not double the water")
	var foot := Vector3(44.0, 3.8, -48.0)
	var lip := Vector3(0.0, 2.0, 0.0)
	upper["profile"] = PackedVector3Array([foot + Vector3.UP * 36.0, foot])
	upper["out"] = Vector3.LEFT
	var path := Waterfalls.cascade_line(upper, lip, Vector3.LEFT)
	check(Waterfalls.cascade_line(upper, lip + Vector3.UP * 4.0, Vector3.LEFT).is_empty(), "A spillway never runs uphill")
	check(path.size() > 2, "A winding course leaves the basin")
	if path.size() < 3:
		return
	check(path[0].distance_to(foot) < 9.0 and is_equal_approx(path[0].y, foot.y), "The channel starts inside the pool at water level")
	check(path[path.size() - 1].is_equal_approx(lip), "The channel and lower curtain share a lip")
	lower.merge({"fed": true, "scale": 1.0, "profile": PackedVector3Array([lip, lip + Vector3.DOWN * 6.0]), "out": Vector3.LEFT})
	var curtain := Waterfalls.path_of(lower)
	lower.erase("behind")
	check(curtain[0].is_equal_approx(lip) and Waterfalls.path_of(lower) == curtain, "Discovering the door leaves the joined curtain in place")
	var previous := path[0]
	for k: int in range(1, path.size()):
		check(previous.y >= path[k].y and path[k].distance_to(previous) > 0.0, "Each step continues downstream")
		previous = path[k]
	var river := Waterfalls.cascade_mesh(path, 9.0, 8.0, Vector3.LEFT)
	var extent := river.get_aabb()
	check(is_equal_approx(extent.end.y, foot.y) and is_equal_approx(extent.position.y, lip.y), "The stream stays between its pool and the final plunge")

func water_foot() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i.ZERO, "WATER", {})
	add_room(map, "2", Vector3i.LEFT, "FIELD", {})
	var overlay := MapOverlay.new()
	overlay.set_room_entry("1", fall_entry("west", "wall"))
	BakedFixture.land(map.layout, func(x: int, _y: int) -> float: return 3.0 + (DROP if x < 0 else 0.0))
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var falls := (window.waterfalls as Waterfalls).falls_of("1")
	check(falls.size() == 1, "A wall fall into a water room is drawn")
	if falls.size() == 1:
		var foot: Vector3 = (falls[0]["profile"] as PackedVector3Array)[1]
		var water: float = window.placement("1").origin.y
		check(absf(foot.y - water) < 0.1, "Its foot lies on the room's water, not up its bank: foot %.2f, water %.2f" % [foot.y, water])
	window.queue_free()
	await frames(2)

func secret_arch() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i.ZERO, "FIELD", {})
	add_room(map, "2", Vector3i.RIGHT, "CAVERN", {"west": "1"})
	map.room_table.set_exit("1", "east", {"flags": ["EXIT", "DOOR"], "door_name": "cliffside", "door_flags": ["HIDDEN"], "outgoing": ["2"]})
	var overlay := MapOverlay.new()
	var entry := fall_entry("east", "wall")
	entry["waterfall"]["behind"] = "opening"
	overlay.set_room_entry("1", entry)
	BakedFixture.land(map.layout, func(_x: int, _y: int) -> float: return 3.0)
	bake_made_up(map, overlay)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("1")
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var falls := window.waterfalls as Waterfalls
	check(policy.way_unknown(map, "1", "east"), "The cliffside is still undiscovered")
	var hidden := falls.falls_of("1")
	check(hidden.size() == 1 and not (hidden[0]["node"] as Node3D).has_node("Opening"), "The water falls without disclosing the secret arch")
	policy.learn("1", "east")
	await frames(3)
	var learned := falls.falls_of("1")
	check(learned.size() == 1 and (learned[0]["node"] as Node3D).has_node("Opening"), "Discovering the way reveals its arch without moving")
	window.queue_free()
	await frames(2)

func synthetic() -> void:
	check(OverlaySchema.valid_value("waterfall", {"side": "", "partner": "across", "role": "", "basis": "drop", "origin": "reading", "evidence": "x"}),
		"The schema takes a waterfall on no side")
	check(not OverlaySchema.valid_value("waterfall", {"side": "", "partner": "down"}), "but not a fall between storeys with no side")
	check(not OverlaySchema.valid_value("waterfall", {"side": "up", "partner": "across"}), "nor a side that is no compass side")
	check(WaterCrash.PUFFS_MOST <= 10 and Waterfalls.MOST_SPRAYS <= 8 and Waterfalls.MOST_FALLS <= 16, "The spray and the falls are held small")
	var made: Array = made_up()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	check(Waterfalls.entries_of(map, overlay).size() == 11, "Eleven rooms have an entry: %d" % Waterfalls.entries_of(map, overlay).size())
	map.set_meta(FrameLandFile.HELD, land_with_rock(str(map.layout.frame_of("16")), 2, 8))
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var falls: Node = window.waterfalls
	print("Desired: %s; falls %d; skipped %s" % [str(window.desired), falls.falls.size(), str(falls.skipped)])
	for fall: Dictionary in falls.falls:
		print("  fall %s -> %s side %d drop %.2f width %.2f rooms %s" % [fall["top"], fall["foot"], fall["side"], fall["drop"], fall["width"], str(fall["rooms"])])
	check(window.desired.size() == 18, "The window holds the eighteen rooms of the storey: %d" % window.desired.size())
	check(falls.falls.size() == 6, "Six falls: 1 over 2, 8 over 7 once, 11 into the storey under it, 14, 16 and 18 down their walls: %d" % falls.falls.size())
	var walled: Array[Dictionary] = falls.falls_of("14")
	check(walled.size() == 1 and walled[0]["foot"] == "14" and (walled[0]["out"] as Vector3).dot(Vector3.RIGHT) > 0.99
		and (walled[0]["node"] as Node3D).has_node("Pool") and (walled[0]["node"] as Node3D).has_node("Face"),
		"Room 14 has a fall down its closed west wall, with rock behind and a pool at its foot")
	check(not (walled[0]["node"] as Node3D).has_node("Opening"), "a fall whose hole is not stated shows none")
	var cliff := {"side": "west", "partner": "wall", "behind": "opening", "drop": 6.1, "width": 8.0}
	check(OverlaySchema.valid_value("waterfall", cliff) and not OverlaySchema.valid_value("waterfall", cliff.merged({"hole": 1.5})), "A cliff specifies one drop")
	var curtain := (falls as Waterfalls).place(window, FigureWalk.over_rooms(window), "15", cliff)
	check(TypedRead.text(curtain, "behind") == "opening" and is_equal_approx(TypedRead.num(curtain, "drop"), 6.1), "A way explicitly behind a wall fall keeps the stated drop")
	if not curtain.has("why"):
		var backing := Waterfalls.face_mesh(curtain).get_aabb()
		check(backing.size.x > 6.1 and backing.size.y > 6.1, "The cliff returns into the bank behind its full drop")
	var bored: Array[Dictionary] = falls.falls_of("16")
	check(bored.size() == 1 and bool(bored[0]["hole"]), "Room 16 states a hole and has rock past its west side: the stream comes out of the rock")
	if bored.size() == 1:
		var drop: float = float(bored[0]["drop"])
		var foot: Vector3 = (bored[0]["profile"] as PackedVector3Array)[1]
		var lip: Vector3 = bored[0]["lip"]
		var node: Node3D = bored[0]["node"]
		check(absf(drop - 4.6 * float(bored[0]["scale"])) < 0.01 and absf(lip.y - foot.y - drop) < 0.01, "it leaves at the stated height: %.2f" % drop)
		var past: float = -(window.placement("16").affine_inverse() * foot).x - Grid.SIZE * 0.5
		check(absf(past - Grid.SIZE / 8.0) < 0.05, "its foot stands at the rock's face, a point past the side: %.2f" % past)
		check(node.has_node("Opening") and node.has_node("Pool") and not node.has_node("Face"), "with a dark hole and no rock of its own")
	var bare: Array[Dictionary] = falls.falls_of("18")
	check(bare.size() == 1 and not bool(bare[0]["hole"]) and absf(float(bare[0]["drop"]) - Waterfalls.WALL_HIGH * float(bare[0]["scale"])) < 0.01
		and (bare[0]["node"] as Node3D).has_node("Face") and not (bare[0]["node"] as Node3D).has_node("Opening"),
		"Room 18 states a hole and has no rock past its side: an ordinary fall")
	rock_past_a_side()
	check(falls.falls_of("15").is_empty(), "no sheet on a side with a way: %s" % str(falls.skipped.get("15", "")))
	var first: Array[Dictionary] = falls.falls_of("1")
	check(first.size() == 1, "Room 1 has its fall")
	if first.size() == 1:
		var fall: Dictionary = first[0]
		check(fall["top"] == "1" and fall["foot"] == "2" and int(fall["side"]) == 2, "1 over 2, at 1's east side")
		check((fall["out"] as Vector3).dot(Vector3.RIGHT) > 0.99, "facing east, from the top to the foot")
		var heights: Array[String] = []
		for point: Vector3 in fall["profile"]:
			heights.append("%.2f" % point.y)
		print("  its profile: %s" % ", ".join(heights))
		check(float(fall["drop"]) > DROP and float(fall["drop"]) <= 2.0 * DROP + 0.3,
			"as tall as the drawn ground drops along its line, most of the rooms' step: %.2f" % float(fall["drop"]))
		check(float(fall["width"]) < Grid.SIZE * 0.85, "narrower than the side: %.2f" % float(fall["width"]))
		var lip: Vector3 = fall["lip"]
		var side_x: float = window.center("1").x + Grid.SIZE * 0.5
		check(absf(lip.x - (side_x - Waterfalls.RUN)) < 0.01 and absf(lip.z - window.center("1").z) < 0.01,
			"its line from RUN inside the top, across the middle of the side: %s" % lip)
		var profile: PackedVector3Array = fall["profile"]
		var foot_x: float = profile[profile.size() - 1].x
		check(profile.size() > Waterfalls.ROWS + 1 and foot_x > side_x + Waterfalls.RUN + 0.01
			and foot_x <= side_x + Grid.SIZE * 0.5 + 0.7 and profile[profile.size() - 1].y < profile[Waterfalls.ROWS].y - 1.0,
			"past RUN inside the foot, along the drawn ground down to where it levels: %.2f past the side" % (foot_x - side_x))
		var node: Node3D = fall["node"]
		var sheet: MeshInstance3D = node.get_node_or_null("Sheet") as MeshInstance3D
		var spray: MeshInstance3D = node.get_node_or_null("Spray") as MeshInstance3D
		check(sheet != null and spray != null, "a sheet and a spray")
		if sheet != null:
			check(sheet.visibility_range_end > 0.0 and sheet.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "The sheet is cut off with distance and casts no shadow")
			var material: ShaderMaterial = sheet.material_override as ShaderMaterial
			check(material != null and material.shader == Waterfalls.SHADER and material == MaterialLibrary.shaded(Waterfalls.SHADER),
				"drawn in the one shared material of the waterfall shader")
			if material != null:
				var code: String = material.shader.code
				var hash_code: String = (load("res://src/shared/world/shaders/hash_noise.gdshaderinc") as ShaderInclude).code
				check(not hash_code.contains("sin(") and not code.contains("sin("), "hashed on whole numbers, not by a sine")
			var arrays: Array = (sheet.mesh as ArrayMesh).surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var highest: float = -INF
			var lowest: float = INF
			for point: Vector3 in points:
				highest = maxf(highest, point.y)
				lowest = minf(lowest, point.y)
			check(absf(highest - lip.y - Waterfalls.LIFT) < 0.2 and absf(lowest - (lip.y - float(fall["drop"]) + Waterfalls.LIFT)) < 0.2,
				"lying just over the ground from the lip to the foot: %.2f to %.2f" % [highest, lowest])
			var columns: int = Waterfalls.COLUMNS + 1
			var edge_first: Vector3 = points[0]
			var edge_last: Vector3 = points[Waterfalls.ROWS * columns]
			var off_line: float = 0.0
			for row: int in range(1, Waterfalls.ROWS):
				var point: Vector3 = points[row * columns]
				var t: float = float(row) / Waterfalls.ROWS
				off_line = maxf(off_line, point.distance_to(edge_first.lerp(edge_last, t)))
			check(off_line > 0.05, "Its edge wanders, no straight line: %.2f" % off_line)
		if spray != null:
			var bounds: AABB = spray.mesh.get_aabb() if spray.mesh != null else AABB()
			check(spray.mesh != null and spray.visibility_range_end > 0.0 and (spray.material_override as ShaderMaterial).shader == Waterfalls.CRASH_SHADER,
				"The crash is one mesh of the crash shader, cut off with distance")
			check(bounds.get_center().x > (fall["lip"] as Vector3).x and bounds.get_center().y < (fall["lip"] as Vector3).y - 1.0,
				"at the foot, out from the lip: %s" % bounds)
	check(falls.falls_of("3").is_empty() and str(falls.skipped.get("3", "")).contains("MIN_DROP"), "A river running level has none: %s" % falls.skipped.get("3", ""))
	check(falls.falls_of("5").is_empty() and str(falls.skipped.get("5", "")).contains("no stream's channel"),
		"A field over a field with no stream's channel drawn has none: %s" % falls.skipped.get("5", ""))
	check(falls.falls_of("9").is_empty() and falls.skipped.get("9", "") == "the ground rises where the words say it falls",
		"A top whose ground is the lower has none: %s" % falls.skipped.get("9", ""))
	var shared: Array[Dictionary] = falls.falls_of("8")
	check(shared.size() == 1 and falls.falls_of("7") == shared and (shared[0]["rooms"] as Array).size() == 2
		and shared[0]["top"] == "8" and shared[0]["foot"] == "7", "A top and its foot both read: one fall")
	var hung: Array[Dictionary] = falls.falls_of("11")
	check(hung.size() == 1, "A fall down to a storey not drawn hangs into it: %s" % falls.skipped.get("11", ""))
	if hung.size() == 1:
		var fall: Dictionary = hung[0]
		check(fall["top"] == "11" and fall["foot"] == "12" and int(fall["side"]) == 3 and bool(fall["hanging"]) and bool(fall["foot_unseen"]),
			"11 over 12, at 11's south side, its foot in the storey not drawn")
		check(absf(float(fall["drop"]) - Grid.LEVEL_HEIGHT) < 0.3, "a storey down: %.2f" % float(fall["drop"]))
		check((fall["node"] as Node3D).get_node_or_null("Spray") == null and (fall["node"] as Node3D).get_node_or_null("Sheet") != null,
			"a sheet, and no spray where its foot is not drawn")
	for id: String in ["4", "13", "2", "6", "10", "12"]:
		check(falls.falls_of(id).is_empty() or id in ["2", "12"], "Room %s has no fall of its own" % id)
	var children: int = 0
	for child: Node in falls.get_children():
		if not child.is_queued_for_deletion():
			children += 1
	check(children == falls.falls.size(), "A node for each fall, and no more: %d" % children)
	var nodes_before: Array = falls.falls.map(func(fall: Dictionary) -> Node: return fall["node"])
	falls.rebuild()
	var nodes_after: Array = falls.falls.map(func(fall: Dictionary) -> Node: return fall["node"])
	check(nodes_after == nodes_before and nodes_after.all(func(node: Node) -> bool: return not node.is_queued_for_deletion()),
		"A fall measured as it was keeps its node")
	check(falls.measured_count == 0, "Built again with the same views, no room is measured afresh: %d" % falls.measured_count)
	check(not falls.stale(window), "Nothing changed: not stale")
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["1", "3", "5", "7", "8", "9", "10", "11", "12"]:
		knowledge.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	await frames(3)
	check(falls.falls_of("1").is_empty() and falls.falls.size() == 2, "No fall into a room not entered: %d" % falls.falls.size())
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
	await frames(3)
	check(falls.falls.size() == 6, "The mode off draws them again")
	window.details_shown = false
	await frames(2)
	check(not falls.visible, "Hidden in the whole-map view")
	knowledge.free()
	window.queue_free()
	await frames(2)

func real_map(map_path: String, census: bool) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	check(catalogue != null, "The explorer loaded the map")
	if catalogue == null:
		return
	var entries: Dictionary[String, Dictionary] = Waterfalls.entries_of(catalogue, app.overlay)
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_WATER_LAYER))
	var listed: int = 0
	if layer is Dictionary:
		for entry: Variant in (layer["rooms"] as Dictionary).values():
			if entry is Dictionary and (entry as Dictionary).has("waterfall"):
				listed += 1
	print("Waterfall entries in the map: %d of the %d readings_water.json lists" % [entries.size(), listed])
	check(listed > 100 and entries.size() >= listed * 0.9, "Nearly every listed waterfall is on the map")
	var ids: Array = entries.keys()
	ids.sort()
	var visit: Array = ids
	if not census:
		visit = []
		for id: String in ids:
			var name: String = catalogue.room_table.name_of(id)
			if name.contains("Falls") or name.contains("Waterfall"):
				visit.append(id)
			if visit.size() >= 4:
				break
	var drawn: Dictionary[String, Dictionary] = {}
	var reasons: Dictionary[String, int] = {}
	var seen: Dictionary[String, bool] = {}
	var drops: Array[float] = []
	var pairs: Dictionary[String, bool] = {}
	for id: String in visit:
		if seen.has(id):
			continue
		app.navigator.request_room(id, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole() and app.window.current == id, 60.0)
		await frames(3)
		var falls: Node = app.window.waterfalls
		for fall: Dictionary in falls.falls:
			pairs["%s|%s" % [fall["top"], fall["foot"]]] = true
			check(float(fall["drop"]) >= Waterfalls.MIN_DROP, "Every fall is over a drop of MIN_DROP or more")
			for room: String in fall["rooms"]:
				check(entries.has(room), "Every fall drawn is a listed room's")
				if not drawn.has(room):
					drops.append(float(fall["drop"]))
				drawn[room] = fall
				seen[room] = true
		for room: String in falls.skipped:
			if not seen.has(room):
				seen[room] = true
				var why: String = str(falls.skipped[room])
				if why.begins_with("a drop of"):
					why = "a drop under MIN_DROP"
				reasons[why] = int(reasons.get(why, 0)) + 1
		for fall: Dictionary in falls.falls:
			var profile: PackedVector3Array = fall["profile"]
			var steepest: float = 0.0
			for k: int in range(1, profile.size()):
				var run: float = Vector2(profile[k].x - profile[k - 1].x, profile[k].z - profile[k - 1].z).length()
				steepest = maxf(steepest, (profile[k - 1].y - profile[k].y) / maxf(run, 0.001))
			print("  fall %s (%s) -> %s: drop %.2f, steepest %.2f, width %.2f%s" % [fall["top"], catalogue.room_table.name_of(str(fall["top"])),
				fall["foot"], fall["drop"], steepest, fall["width"], " hanging" if bool(fall.get("hanging", false)) else ""])
		var here: Array = falls.falls_of(id)
		print("At %s (%s): %d falls in the window%s" % [id, catalogue.room_table.name_of(id), falls.falls.size(),
			"" if not here.is_empty() else ", none of its own: " + str(falls.skipped.get(id, "not in the window"))])
	print("Rooms with a fall drawn: %d of %d visited (%d falls); not drawn: %s" % [drawn.size(), seen.size(), pairs.size(), str(reasons)])
	drops.sort()
	if not drops.is_empty():
		print("Drops: least %.2f, median %.2f, most %.2f" % [drops[0], drops[drops.size() / 2], drops[drops.size() - 1]])
	check(not drawn.is_empty(), "At least one of the readings' waterfalls is drawn")
	var measured: int = 0
	for id: String in ids:
		if not entries[id].has("hole"):
			continue
		app.navigator.request_room(id, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole() and app.window.current == id, 60.0)
		await frames(3)
		for fall: Dictionary in (app.window.waterfalls as Waterfalls).falls_of(id):
			if bool(fall.get("hole", false)) and str(fall["top"]) == id:
				measured += 1
				dark_on_rock(catalogue, fall)
	check(measured > 0, "A fall from a hole in the rock is drawn")

func dark_on_rock(catalogue: MapCatalogue, fall: Dictionary) -> void:
	var id: String = str(fall["top"])
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	var height := func(at: Vector3) -> float:
		var cell := Vector2(app.window.origin.x + at.x / Grid.SIZE, app.window.origin.y - at.z / Grid.SIZE)
		if frame == MapLayout.WORLD and not land.has_frame(frame):
			return layout.ground.land_at_point(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
		return land.bed_at(frame, cell)
	var dark := (fall["node"] as Node).get_node("Opening") as MeshInstance3D
	var arrays: Array = dark.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var inward: Vector3 = -(fall["out"] as Vector3)
	var depth := func(sample: Vector3) -> float:
		var at: Vector3 = dark.transform * sample
		var level: float = at.y + app.window.origin.z * Grid.LEVEL_HEIGHT
		var before: float = INF
		for k: int in range(-120, 121):
			var high: float = height.call(at + inward * (k * 0.05))
			if high >= level:
				return at.dot(inward) + (-INF if k == -120 else (k - 1 + (level - before) / (high - before)) * 0.05)
			before = high
		return INF
	var stands := func(sample: Vector3, rock: float) -> float: return rock - (dark.transform * sample).dot(inward)
	var bare: int = 0
	var off: int = 0
	var worst := Vector2(INF, -INF)
	for point: Vector3 in points:
		var gap: float = stands.call(point, depth.call(point))
		if gap == INF:
			bare += 1
			continue
		off += 1 if gap < 0.0 or gap > DARK_MARGIN else 0
		worst = Vector2(minf(worst.x, gap), maxf(worst.y, gap))
	var stepped: int = 0
	var torn: int = 0
	for face: int in range(0, corners.size(), 3):
		var middle: Vector3 = (points[corners[face]] + points[corners[face + 1]] + points[corners[face + 2]]) / 3.0
		var rock: float = depth.call(middle)
		var near: float = rock
		var far: float = rock
		for k: int in 3:
			var corner: float = depth.call(points[corners[face + k]])
			near = minf(near, corner)
			far = maxf(far, corner)
		var gap: float = stands.call(middle, rock)
		if gap == INF:
			bare += 1
			continue
		stepped += 1 if gap < 0.0 or gap > DARK_MARGIN else 0
		torn += 1 if absf(gap) > DARK_MARGIN + far - near else 0
	var triangles: int = corners.size() / 3
	print("  dark of the hole at %s: %d points, %d triangles, points stand %.2f..%.2f before the rock, %d middles miss it at a step" % [id,
		points.size(), triangles, worst.x, worst.y, stepped])
	check(off == 0, "Each point of the dark of the hole at %s stands 0..%.2f before its rock: %d of %d do not" % [id, DARK_MARGIN, off, points.size()])
	check(torn == 0, "Each triangle of it misses the rock by no more than a step of the rock under it: %d of %d do" % [torn, triangles])
	check(bare == 0, "None of it is drawn where there is no rock: %d points and middles" % bare)
