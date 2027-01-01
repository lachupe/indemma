# tier: map
extends "res://tests/test_support.gd"


## How far over its foot a climbed piece's point still counts as standing on the ground.
const ROCK_LOW: float = 0.5
## How far a climbed piece's lowest point may lie from where its row's `sunk` puts it.
const ROOT_SLACK: float = 0.1
const CLIMB_EDGE: float = 0.15
const CLIMB_KNEE: float = 0.5
const CLIMB_FOOTING: float = 0.6
const STAND_HALF: float = 0.45
const ROOM_BOX := Rect2(-8, -8, 16, 16)
const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const SAMPLED: int = 3
const KEPT: Dictionary = {"11145": "up", "106703": "down", "101440": "up", "105225": "up"}
const TREAD_OFF: float = 0.05
const TREAD_ACROSS: Array[float] = [-0.5, 0.06, 0.5]
const SPIRAL_ACROSS: Array[float] = [0.6, 0.9, 1.15]
const RAIL_MOST: float = 1.3
const KNIGHT: String = "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, name: String, description: String, position: Array, exits: Dictionary = {},
		sundeath: String = "NO_SUNDEATH") -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]}, "exits": {}}
	for direction: String in exits:
		var spec: Variant = exits[direction]
		var target: String = str(spec) if not spec is Array else str(spec[0])
		var flags: Array = ["EXIT"]
		var door_name: String = ""
		if spec is Array:
			flags.append_array(spec[1])
			if spec.size() > 2:
				door_name = str(spec[2])
		entry["exits"][direction] = {"outgoing": [target], "door_name": door_name, "flags": flags,
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	WayRules.use_rules(true)
	await word_checks()
	await geometry_checks()
	stepped_checks()
	railed_checks()
	climb_checks()
	stretched_room_checks()
	tree_checks()
	way_pick_parity()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await map_checks(map_path)
	WayRules.use_rules(false)
	if not map_path.is_empty():
		await figure_checks(map_path)
	if failed:
		end_test(1)
		return
	print("PASS: ways up and down are read from their words and built to fit, and climbed")
	end_test(0)


func word_checks() -> void:
	var catalogue := MapCatalogue.new()
	var pairs: Array[Array] = [
		["ladder", "INDOORS", "A Cellar", "A sturdy ladder leads up to the kitchen.", "Kitchen", "A dusty kitchen.", [], ""],
		["rope", "TUNNEL", "Bottom of a Shaft", "A knotted rope hangs down from the darkness above.", "Ledge", "A ledge.", [], ""],
		["rope_ladder", "FOREST", "Under the Mallorn", "A grey rope ladder leads up to the flet.", "Platform", "A wooden platform.", [], ""],
		["winding", "INDOORS", "Foot of the Tower", "A narrow spiral staircase winds up into the tower.", "Tower Room", "A round room.", [], ""],
		["stairs", "INDOORS", "Hall", "The hall is bare.", "Landing", "Broad stone stairs lead down to the hall below.", [], ""],
		["slope", "CAVERN", "Low Cave", "The tunnel slopes up steeply to the north.", "High Cave", "A cave.", [], ""],
		["trapdoor", "INDOORS", "Storeroom", "Sacks are piled here. A trapdoor is set in the ceiling.", "Loft", "A loft.", [], ""],
		["hole", "TUNNEL", "Burrow", "Roots hang here.", "Den", "A dark hole in the floor leads down.", [], ""],
		["tree", "FOREST", "Deep Forest", "Old trees stand close.", "Up in a Tree", "Leaves rustle.", [], ""],
		["climb", "MOUNTAINS", "Foot of a Cliff", "A sheer cliff rises above you.", "Ledge", "A windy ledge.", [], ""],
		["hole", "HILLS", "A Hillside", "Grass.", "A Hilltop", "Grass.", ["DOOR"], "slab"],
		["trapdoor", "INDOORS", "A Room", "A plain room.", "An Attic", "Another room.", ["DOOR"], "hatch"],
		["trapdoor", "INDOORS", "A Quiet Room", "A plain room.", "An Upper Room", "Another room.", ["DOOR"], ""],
		["climb", "TUNNEL", "A Crawl", "A narrow way.", "A Crawl", "Another narrow way.", ["CLIMB"], ""],
		["tree", "FOREST", "Woods", "Trees.", "Woods", "More trees.", ["CLIMB"], ""],
		["stairs", "INDOORS", "Parlour", "Chairs.", "Bedroom", "A bed.", [], ""],
		["stairs", "CITY", "Street", "Cobbles.", "Balcony", "A balcony.", [], ""],
		["slope", "TUNNEL", "Passage", "Damp rock.", "Passage", "More damp rock.", [], ""],
		["tree", "FOREST", "Glade", "Grass.", "Glade", "Leaves.", [], ""],
		["slope", "FIELD", "Meadow", "Grass.", "Knoll", "A knoll.", [], ""],
	]
	for i: int in range(pairs.size()):
		var pair: Array = pairs[i]
		var lower: String = str(100 + 2 * i)
		var upper: String = str(101 + 2 * i)
		catalogue.index_room(room(lower, pair[1], pair[2], pair[3], [3 * i, 0, 0], {"up": [upper, pair[6], pair[7]]}))
		catalogue.index_room(room(upper, pair[1], pair[4], pair[5], [3 * i, 0, 1], {"down": [lower, pair[6], pair[7]]}))
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up pairs are baked")
	for i: int in range(pairs.size()):
		var lower: String = str(100 + 2 * i)
		var upper: String = str(101 + 2 * i)
		var below: Dictionary = RoomWays.way_of(catalogue, overlay, lower, "up")
		var above: Dictionary = RoomWays.way_of(catalogue, overlay, upper, "down")
		check(below["kind"] == pairs[i][0], "%s: the way up is a %s, not a %s (%s)" % [pairs[i][2], pairs[i][0], below["kind"], below["evidence"]])
		check(above["kind"] == below["kind"], "%s: both ends agree: %s and %s" % [pairs[i][2], below["kind"], above["kind"]])
		check(not str(below["evidence"]).is_empty(), "%s: the kind keeps its evidence" % pairs[i][2])
	check(RoomWays.way_of(catalogue, overlay, "100", "up")["origin"] == "words", "A ladder in the words is from the words")
	check(RoomWays.way_of(catalogue, overlay, "120", "up")["origin"] == "door", "A slab is from the door's name")
	check(RoomWays.way_of(catalogue, overlay, "126", "up")["origin"] == "flag", "A CLIMB exit is from its flag")
	check(RoomWays.way_of(catalogue, overlay, "130", "up")["origin"] == "terrain", "A parlour's stairs are the terrain's")
	check(RoomWays.way_of(catalogue, overlay, "100", "up")["material"] == "wood", "A ladder is wood")
	check(RoomWays.way_of(catalogue, overlay, "108", "up")["material"] == "stone", "Stone stairs are stone")
	check(RoomWays.way_of(catalogue, overlay, "106", "up")["material"] == "wood", "A tower's stairs in a house are wood")
	check(OverlaySchema.patch_error({"ways": {"up": "rope"}}).is_empty(), "An overlay may say what a way is")
	check(not OverlaySchema.patch_error({"ways": {"up": "escalator"}}).is_empty(), "but only as one of the kinds")
	check(not OverlaySchema.patch_error({"ways": {"north": "rope"}}).is_empty(), "and only for up and down")
	overlay.set_room_entry("130", {"ways": {"up": "rope"}})
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the hand's edit is baked")
	var hand: Dictionary = RoomWays.way_of(catalogue, overlay, "130", "up")
	check(hand["kind"] == "rope" and hand["origin"] == "hand" and hand["said"] == "stairs",
		"A hand makes the parlour's stairs a rope, and the words' stairs are still known: %s" % hand)
	check(RoomWays.way_of(catalogue, overlay, "131", "down")["kind"] == "rope", "and the room above comes down the same rope")
	var places: Dictionary = RoomLayout.resolve(catalogue, overlay, "130", ["up"])
	check(places["exit:up"]["way"] == "rope" and places["exit:up"]["way_origin"] == "hand", "The room's place for its way carries the kind and its origin")
	await process_frame


func geometry_checks() -> void:
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var index: int = 0
	var ids: Array[String] = []
	for terrain: String in ["INDOORS", "TUNNEL"]:
		for kind: String in WayShape.kinds():
			var x: int = index * 3
			var middle: String = str(1000 + index * 3)
			var over: String = str(1001 + index * 3)
			var under: String = str(1002 + index * 3)
			catalogue.index_room(room(middle, terrain, "Middle Room", "A plain chamber.", [x, 0, 0], {"up": over, "down": under}))
			catalogue.index_room(room(over, terrain, "Upper Room", "A plain chamber.", [x, 0, 1], {"down": middle}))
			catalogue.index_room(room(under, terrain, "Lower Room", "A plain chamber.", [x, 0, -1], {"up": middle}))
			overlay.set_room_entry(middle, {"ways": {"up": kind, "down": kind}})
			ids.append(middle)
			index += 1
	var alone := "1999"
	catalogue.index_room(room(alone, "TUNNEL", "Alone", "A plain chamber.", [-6, 0, 0]))
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up rooms' layout is baked")
	check_eq(BakedFixture.ways(catalogue, overlay), "", "the made-up rooms' edges and ways are baked")
	var window := MapWindow.new()
	window.radius = 1
	root.add_child(window)
	window.configure(catalogue, overlay, ids[0])
	for id: String in ids:
		if not window.views.has(id):
			window.create_room(id)
	window.update_boundaries()
	window.roofing.set_ceilings(true)
	var worst: Dictionary = {}
	var wells: Dictionary = {}
	for id: String in ids:
		var view: MapRoomView = window.views[id]
		var joined: String = str(view.anchors["exit:up"].get("joined", "")) if bool(view.anchors["exit:up"].get("well", false)) \
			else str(view.anchors["exit:down"].get("joined", "")) if bool(view.anchors["exit:down"].get("well", false)) else "apart"
		wells[str(view.anchors["exit:up"]["way"]) + " " + view.terrain] = joined
		for direction: String in ["up", "down"]:
			var found: Dictionary = measure_way(view, direction, catalogue)
			var kind: String = str(view.anchors["exit:" + direction]["way"])
			check(bool(found["fits"]), "%s %s in %s: %s" % [kind, direction, view.terrain, found])
			worst[kind + " " + direction + " " + view.terrain] = found["summary"]
	window.create_room(alone)
	var fills: Dictionary = {"dark": 0, "dark ways": 0, "lit": 0, "lit ways": 0}
	var bare: Array[String] = []
	for id: String in ids:
		var view: MapRoomView = window.views[id]
		var found: Array = view.find_children(MapRoomView.WAY_FILL + "*", "SpotLight3D", false, false)
		var dark: bool = view.sky == SkyRule.UNDERGROUND
		fills["dark" if dark else "lit"] += found.size()
		for direction: String in view.vertical_exits:
			var frame: Node3D = view.stair_frames.get(direction)
			if frame != null and frame.find_children("*", "MeshInstance3D", true, false).any(func(piece: Node) -> bool: return (piece as MeshInstance3D).mesh != null):
				fills["dark ways" if dark else "lit ways"] += 1
			elif dark:
				bare.append("%s %s" % [view.anchors["exit:" + direction].get("way", ""), direction])
		for light: Node in found:
			check(bool(light.get_meta("carried", false)) and light.is_in_group(RenderLayers.LAMP_GROUP) and (light as Light3D).light_energy == 0.0
				and not (light as Light3D).shadow_enabled and float(light.get_meta("energy", 0.0)) > 0.0,
				"%s's %s is the carried light's, out until it is given its share, with no shadow" % [id, light.name])
	print("Way fills: ", fills, "; ways under rock with nothing built: ", bare)
	check(int(fills["dark"]) == int(fills["dark ways"]) and int(fills["dark ways"]) > 0,
		"Every built way in a room under rock has its fill from above: %s" % [fills])
	check(int(fills["lit"]) == 0 and int(fills["lit ways"]) > 0, "No way in a room with a lamp of its own has one: %s" % [fills])
	check(window.views.has(alone) and window.views[alone].find_children(MapRoomView.WAY_FILL + "*", "SpotLight3D", false, false).is_empty(),
		"A room under rock with no way has none")
	print("Fixture ways: ", worst)
	print("Fixture rooms' two ways, one well or apart: ", wells)
	check(str(wells.get("stairs INDOORS", "")) in ["beside", "turned", "end for end"],
		"A room's flight up and flight down share one stairwell: %s" % wells.get("stairs INDOORS", ""))
	window.queue_free()
	await process_frame

func stair_model_checks() -> void:
	var spirals: Array[String] = []
	for piece: String in NatureKit.way_pieces("winding", "stone"):
		if RoomWaysBuilder.way_allowed(NatureKit.entry_of(piece).get("way", {}) as Dictionary, "", false):
			spirals.append(piece)
		else:
			hand_spiral_checks(piece)
	var flights: Array[String] = NatureKit.way_pieces("stairs", "stone")
	check(spirals.size() == 1 and NatureKit.way_pieces("winding", "wood").is_empty(),
		"One winding stair is chosen without a hand line in stone, none in wood: %s" % str(spirals))
	check(flights.size() >= 4 and NatureKit.way_pieces("stairs", "wood").size() >= 2,
		"Stone flights have several models, wooden ones two or more: %s, %s" % [str(flights), str(NatureKit.way_pieces("stairs", "wood"))])
	var h: float = Grid.LEVEL_HEIGHT
	var size: Vector2 = WayShape.size("stairs")
	var plain_seen: Dictionary = {}
	var moss_seen: Dictionary = {}
	for i: int in range(60):
		plain_seen[RoomWaysBuilder.pick_model(flights, "stairs", h, size, "a dusty hall.", "room%d|up" % i)] = true
		moss_seen[RoomWaysBuilder.pick_model(flights, "stairs", h, size, "moss-covered steps climb.", "room%d|up" % i)] = true
	check(plain_seen.size() >= 2 and not plain_seen.has(""), "Plain rooms vary among the plain flights: %s" % str(plain_seen.keys()))
	var mossy: bool = true
	for piece: String in moss_seen:
		mossy = mossy and "moss" in str((NatureKit.entry_of(piece).get("way", {}) as Dictionary).get("tags", []))
	check(moss_seen.size() >= 2 and mossy, "Mossy rooms take the mossy flights: %s" % str(moss_seen.keys()))
	check(not moss_seen.has("stair_flight_overgrown")
		and RoomWaysBuilder.pick_model(["stair_flight_overgrown"], "stairs", h * 0.4, size, "overgrown", "a|up") == "stair_flight_overgrown",
		"and the gentle overgrown flight only where the way climbs less")
	check(RoomWaysBuilder.pick_model(flights, "stairs", h, size, "a dusty hall.", "room7|up")
		== RoomWaysBuilder.pick_model(flights, "stairs", h, size, "a dusty hall.", "room7|up"), "The same room keeps its stair")
	for kind: String in ["winding", "stairs"]:
		var piece: String = spirals[0] if kind == "winding" else flights[0]
		var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(mesher, kind, "up", WayShape.size(kind), "stone", "stone", false, {"way": kind, "way_model": piece, WayShape.REACH: WayShape.reach("up")})
		check(mesher.model == piece and mesher.steps >= 8, "A %s with a model is the model, not built steps: %s, %d" % [kind, mesher.model, mesher.steps])
	for direction: String in ["up", "down"]:
		var up: bool = direction == "up"
		var node: MeshInstance3D = RoomWaysBuilder.way_model(spirals[0], up, h, WayShape.size("winding"))
		var box: AABB = node.transform * node.mesh.get_aabb()
		check(absf(box.size.y - h) < 0.05 and absf(box.position.y - (0.0 if up else -h)) < 0.05,
			"The spiral stands the way's reach, %s from the floor: %s" % [direction, str(box)])
		check(node.transform.basis.determinant() > 0.0, "The spiral %s is not drawn through a mirroring transform" % direction)
		check(faces_agree_with_normals(node), "and its faces wind with its normals, %s" % direction)
		check(box.size.x > 2.6 and box.size.x < 3.4 and box.size.z > 2.6 and box.size.z < 3.4,
			"and about the built steps' width across: %s" % str(box.size))
		check(towards(node, box, up, 0.75).normalized().dot(Vector2(0.0, -1.0)) > 0.9,
			"its %s end towards -Z" % ["lowest" if up else "highest"])
		for piece: String in flights:
			var flight: MeshInstance3D = RoomWaysBuilder.way_model(piece, up, h, size)
			var fbox: AABB = flight.transform * flight.mesh.get_aabb()
			check(absf(fbox.size.y - h) < 0.05 and absf(fbox.size.x - (size.x - 0.2)) < 0.05 and absf(fbox.size.z - size.y) < 0.05,
				"The flight %s %s fills the built footprint and the reach: %s" % [piece, direction, str(fbox.size)])
			var high: Vector2 = towards(flight, fbox, false, 0.0)
			check(high.y > 0.3 if up else high.y < -0.3, "and %s to the back: its high end at %s" % ["rises" if up else "falls", str(high)])
			flight.free()
		node.free()

func hand_spiral_checks(piece: String) -> void:
	check(not RoomWaysBuilder.cut_from_rock(piece), "A wooden spiral chosen by hand keeps its wood in a room under rock: %s" % piece)
	var h: float = Grid.LEVEL_HEIGHT
	for direction: String in ["up", "down"]:
		var up: bool = direction == "up"
		var node: MeshInstance3D = RoomWaysBuilder.way_model(piece, up, h, WayShape.size("winding"))
		var box: AABB = node.transform * node.mesh.get_aabb()
		check(absf(box.size.y - h) < 0.01 and absf(box.position.y - (0.0 if up else -h)) < 0.01 and maxf(box.size.x, box.size.z) < WayShape.size("winding").x,
			"It fills the reach %s inside the opening: %s" % [direction, str(box)])
		check(faces_agree_with_normals(node), "and its faces wind with its normals, %s" % direction)
		var steps: TriangleMesh = node.mesh.generate_triangle_mesh()
		var path: PackedVector3Array = WayShape.route({"way": "winding", WayShape.REACH: h}, direction)
		for at: Vector3 in path.slice(0, path.size() - 1):
			var hit: Dictionary = steps.intersect_ray(node.transform.affine_inverse() * (at + Vector3.UP * 0.5), Vector3.DOWN)
			check(not hit.is_empty() and (node.transform * (hit["position"] as Vector3)).distance_to(at) < 0.02,
				"and a tread lies where the way %s is walked, at %s: %s" % [direction, str(at), str(hit)])
		node.free()

func spiral_turn_checks() -> void:
	var source: Mesh = NatureMeshes.mesh(NatureKit.way_pieces("winding", "stone")[0])
	for mirror: bool in [false, true]:
		var node := MeshInstance3D.new()
		node.mesh = RoomWaysBuilder.spiral_mesh(source, 0.7, mirror)
		check(faces_agree_with_normals(node), "A spiral turning %s has its faces wound with its normals" % ["left" if mirror else "right"])
		node.free()

func flight_mirror_checks() -> void:
	var pieces: Array[String] = []
	for pair: Array in [["stairs", "stone"], ["stairs", "wood"], ["slope", "rock"]]:
		pieces.append_array(NatureKit.way_pieces(str(pair[0]), str(pair[1])))
	check(pieces.size() >= 8, "Flights and slopes have models: %s" % str(pieces))
	var h: float = Grid.LEVEL_HEIGHT
	for piece: String in pieces:
		var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
		var size: Vector2 = WayShape.size(str(way.get("kind", "")))
		var source: Mesh = NatureMeshes.mesh(piece)
		for up: bool in [true, false]:
			var node: MeshInstance3D = RoomWaysBuilder.way_model(piece, up, h, size)
			var label: String = "%s %s" % [piece, "up" if up else "down"]
			check(node.transform.basis.determinant() > 0.0, "%s is not drawn through a mirroring transform" % label)
			check(faces_agree_with_normals(node), "%s has its faces wound with its normals" % label)
			var placed: Transform3D = Transform3D(laid_out(way, piece, up, h, size), node.position)
			var apart: float = 0.0
			check(node.mesh.get_surface_count() == source.get_surface_count(), "%s keeps the model's surfaces" % label)
			for surface: int in range(mini(node.mesh.get_surface_count(), source.get_surface_count())):
				var drawn: PackedVector3Array = node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				var whole: PackedVector3Array = source.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				check(drawn.size() == whole.size(), "%s keeps the model's vertices" % label)
				for i: int in range(mini(drawn.size(), whole.size())):
					apart = maxf(apart, (node.transform * drawn[i]).distance_to(placed * whole[i]))
			check(apart < 0.0001, "%s stands where the mirroring scale put it: %.5f apart" % [label, apart])
			node.free()

func laid_out(way: Dictionary, piece: String, up: bool, h: float, size: Vector2) -> Basis:
	var along_x: bool = str(way.get("run_axis", "z")) == "x"
	var toward: float = float(way.get("rise_toward", 1.0))
	var turn: float = (-90.0 if toward > 0.0 else 90.0) if along_x else (0.0 if toward > 0.0 else 180.0)
	var stretch := Vector3((size.x - 0.2) / float(way.get("across", 1.0)), h / NatureKit.height_of(piece),
		size.y / float(way.get("run", 1.0)) * (1.0 if up else -1.0))
	return Basis.from_scale(stretch) * Basis(Vector3.UP, deg_to_rad(turn))

func faces_agree_with_normals(node: MeshInstance3D) -> bool:
	var lit: int = 0
	var total: int = 0
	for surface: int in range(node.mesh.get_surface_count()):
		var arrays: Array = node.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i: int in range(0, index.size() - 2, 3):
			var a: Vector3 = node.transform * vertices[index[i]]
			var b: Vector3 = node.transform * vertices[index[i + 1]]
			var c: Vector3 = node.transform * vertices[index[i + 2]]
			var face: Vector3 = (b - a).cross(c - a)
			if face.length_squared() < 0.000001:
				continue
			var normal: Vector3 = node.transform.basis * (normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]])
			total += 1
			if face.dot(normal) < 0.0:
				lit += 1
	return total > 0 and float(lit) / float(total) > 0.99

func way_pick_parity() -> void:
	var fixture: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/way_pick.json")))
	var probe: Dictionary = TypedRead.dict_of(fixture.get("probe", {}))
	var rows: Array = TypedRead.arr(fixture, "rows")
	check(not rows.is_empty(), "the way pick mirror's rows are read")
	var wrong: Array[String] = []
	for each: Variant in rows:
		var row: Dictionary = TypedRead.dict_of(each)
		var way: Dictionary = TypedRead.dict_of(row.get("way", {}))
		var picked: Array[String] = []
		for kind: Variant in TypedRead.arr(probe, "kinds"):
			if may_pick(way, str(kind), probe):
				picked.append(str(kind))
		var want: Array[String] = []
		want.assign(TypedRead.arr(row, "picked"))
		if picked != want:
			wrong.append("%s: %s, not %s" % [row.get("name", ""), picked, want])
	check(wrong.is_empty(), "The game's way pickers may return the mirror's %d rows for the kinds tools/asset_list.py picked_by() says: %s" % [rows.size(), wrong])

func may_pick(way: Dictionary, kind: String, probe: Dictionary) -> bool:
	for material: Variant in TypedRead.arr(probe, "materials"):
		for terrain: Variant in TypedRead.arr(probe, "terrains"):
			for climb: Variant in TypedRead.arr(probe, "climbs"):
				if NatureKit.way_serves(way, kind, str(material)) and RoomWaysBuilder.way_allowed(way, str(terrain), false) \
						and RoomWaysBuilder.climb_fits(way, kind, float(climb), Vector2.ONE):
					return true
	return false

func towards(node: MeshInstance3D, box: AABB, low: bool, reach: float) -> Vector2:
	var sum := Vector2.ZERO
	var count: int = 0
	for surface: int in range(node.mesh.get_surface_count()):
		for vertex: Vector3 in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var at: Vector3 = node.transform * vertex
			var share: float = (at.y - box.position.y) / box.size.y
			if (share < 1.0 / 12.0 if low else share > 11.0 / 12.0) and Vector2(at.x, at.z).length() > reach:
				sum += Vector2(at.x, at.z)
				count += 1
	return sum / maxf(count, 1)

func stepped_checks() -> void:
	var cases: Array = [["stairs", "stone"], ["stairs", "wood"], ["winding", "stone"], ["winding", "wood"],
		["slope", "stone"], ["hole", "stone"]]
	for case: Array in cases:
		var kind: String = case[0]
		var material: String = case[1]
		for direction: String in ["up", "down"]:
			var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
			RoomWaysBuilder.shape(mesher, kind, direction, WayShape.size(kind), material, "stone", false, {"way": kind, WayShape.REACH: WayShape.reach(direction)})
			check(mesher.steps >= 8 and mesher.ramps == 0, "A %s %s of %s is built as steps, not a bare wedge: %d steps, %d ramps"
				% [kind, direction, material, mesher.steps, mesher.ramps])
			if direction == "down" and kind != "winding":
				check(mesher.edges > 0, "The opening of a %s down of %s has an edge round it" % [kind, material])
	stair_model_checks()
	spiral_turn_checks()
	flight_mirror_checks()
	var catalogue := MapCatalogue.new()
	var plain: Array[String] = ["Plain rock and a floor."]
	var carved: Array[String] = ["Steps are carved into the rock here, leading up."]
	for spec: Array in [["1", "TUNNEL", [0, 0, 0], {"up": "2"}, plain], ["2", "TUNNEL", [0, 0, 1], {"down": "1"}, plain],
			["3", "TUNNEL", [5, 0, 0], {"up": "4"}, carved], ["4", "TUNNEL", [5, 0, 1], {"down": "3"}, plain],
			["5", "TUNNEL", [9, 0, 0], {"up": "6"}, plain], ["6", "CITY", [9, 0, 1], {"down": "5"}, plain],
			["7", "ROAD", [14, 0, 0], {"up": "8"}, plain], ["8", "FIELD", [14, 0, 1], {"down": "7"}, plain],
			["9", "FIELD", [19, 0, 0], {"up": "10"}, plain], ["10", "FIELD", [19, 0, 1], {"down": "9"}, plain],
			["11", "FIELD", [24, 0, 0], {"up": "12"}, plain], ["12", "FIELD", [24, 0, 1], {"down": "11"}, plain]]:
		var exits: Dictionary = {}
		for direction: String in spec[3]:
			var flags: Array = ["EXIT", "ROAD"] if spec[0] == "11" else ["EXIT"]
			exits[direction] = {"flags": flags, "outgoing": [str(spec[3][direction])], "door_name": "", "door_flags": [], "fields": {}}
		catalogue.index_room({"room_id": spec[0], "server_id": "", "name": "Room " + str(spec[0]), "attributes": {},
			"map_position_enu": spec[2], "fields": {"terrain": [spec[1]], "description": spec[4], "sundeath": ["NO_SUNDEATH"]},
			"exits": exits})
	check(not RoomWays.worked(catalogue, "1", "up"), "a slope in a bare tunnel is not worked: it stays a ramp")
	check(RoomWays.worked(catalogue, "3", "up"), "a slope whose words say carved steps is worked")
	check(RoomWays.worked(catalogue, "5", "up"), "a slope up into a city is worked")
	check(RoomWays.worked(catalogue, "7", "up"), "a slope up from a road room is worked")
	check(RoomWays.worked(catalogue, "11", "up"), "a slope along an exit marked ROAD is worked")
	check(not RoomWays.worked(catalogue, "9", "up"), "a slope over open fields is not worked")
	check(RoomWaysBuilder.model_kind("slope", "stone") == "stairs" and RoomWaysBuilder.model_kind("slope", "earth") == "slope",
		"a worked slope takes the stair models, a natural one the ramps")
	check(RoomWaysBuilder.model_material("slope", "earth") == "rock" and RoomWaysBuilder.model_material("slope", "rock") == "rock",
		"a natural slope of earth or rock takes the kit's ramp of rock")
	var ramps: Array[String] = NatureKit.way_pieces("slope", "rock")
	if not ramps.is_empty():
		check(not RoomWaysBuilder.pick_model(ramps, "slope", 4.6, WayShape.size("slope"), "a field of grass", "x|up").is_empty(),
			"a natural slope whose words name no loose rock still gets the kit's ramp (no bare wedge)")
	var worked_slope := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(worked_slope, "slope", "up", WayShape.size("slope"), "stone", "rock", false, {"way": "slope", WayShape.REACH: WayShape.reach("up")})
	check(worked_slope.steps >= 8 and worked_slope.ramps == 0, "and a worked slope, stone, is built as steps")
	var tunnel_city: Array[String] = ["TUNNEL", "CITY"]
	var tunnel_only: Array[String] = ["TUNNEL"]
	check(RoomWays.material_for("slope", "", tunnel_city) == "stone" and RoomWays.material_for("slope", "", tunnel_only) == "rock",
		"a slope between a tunnel and a city is worked stone, one in a bare tunnel rock: %s, %s"
		% [RoomWays.material_for("slope", "", tunnel_city), RoomWays.material_for("slope", "", tunnel_only)])
	for material: String in ["rock", "earth"]:
		var natural := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(natural, "slope", "up", WayShape.size("slope"), material, "rock", false, {"way": "slope", WayShape.REACH: WayShape.reach("up")})
		check(natural.ramps == 1 and natural.steps == 0, "A slope of %s stays a ramp" % material)

func stretched_room_checks() -> void:
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var stretches: Dictionary = {}
	var index: int = 0
	for stretch: Vector2 in [Vector2(2, 1), Vector2(1, 2), Vector2(0.5, 1)]:
		for kind: String in ["stairs", "ladder", "winding"]:
			var x: int = index * 4
			var middle: String = str(3000 + index * 3)
			var over: String = str(3001 + index * 3)
			var under: String = str(3002 + index * 3)
			catalogue.index_room(room(middle, "INDOORS", "Middle Room", "A plain chamber.", [x, 0, 0], {"up": over, "down": under}))
			catalogue.index_room(room(over, "INDOORS", "Upper Room", "A plain chamber.", [x, 0, 1], {"down": middle}))
			catalogue.index_room(room(under, "INDOORS", "Lower Room", "A plain chamber.", [x, 0, -1], {"up": middle}))
			overlay.set_room_entry(middle, {"ways": {"up": kind, "down": kind}})
			stretches[middle] = stretch
			index += 1
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up stretched rooms' layout is baked")
	check_eq(BakedFixture.ways(catalogue, overlay), "", "the made-up stretched rooms' ways are baked")
	for id: String in stretches:
		catalogue.layout.rects.sizes[id] = stretches[id]
	var window := MapWindow.new()
	window.radius = 1
	root.add_child(window)
	window.configure(catalogue, overlay, str(stretches.keys()[0]))
	for id: String in stretches:
		if not window.views.has(id):
			window.create_room(id)
	for id: String in stretches:
		var view: MapRoomView = window.views[id]
		var scale: float = clampf(catalogue.layout.scale_of(id), 0.01, 1.0)
		for direction: String in ["up", "down"]:
			var anchor: Dictionary = view.anchors["exit:" + direction]
			var said: String = "%s %s in a %s room" % [anchor["way"], direction, stretches[id]]
			var well: Node3D = view.stair_frames[direction].get_parent() as Node3D
			check_true_size(well.global_basis, scale, said + " is built at its true size")
			var out: Vector3 = view.global_basis * (WayShape.in_room(direction, anchor, WayShape.mouth(anchor)) - WayShape.point(anchor))
			check(is_equal_approx(Vector2(out.x, out.z).length(), scale * WayShape.mouth(anchor).length()),
				said + " keeps its arrow as far off as it was recorded: %s" % out)
			var building := MapRoomView.new()
			root.add_child(building)
			building.transform = view.global_transform
			building.begin_build(catalogue, overlay, id)
			ground_way_checks(building, direction, anchor, said)
			building.free()
	window.queue_free()

func check_true_size(basis: Basis, scale: float, said: String) -> void:
	check(is_equal_approx(basis.x.length(), scale) and is_equal_approx(basis.z.length(), scale) and is_zero_approx(basis.x.dot(basis.z)),
		said + ": %s" % basis)

func ground_way_checks(view: MapRoomView, direction: String, room_end: Dictionary, said: String) -> void:
	var rise: float = 2.0 if direction == "up" else -2.0
	var profile := PackedVector3Array([Vector3(0, 0, 0), Vector3(1, rise * 0.5, -2), Vector3(2, rise, -4)])
	var anchor: Dictionary = {"way": "stairs", "at": [1.0, 2.0, 0.0], "facing": 90.0, "drawn_here": true, "ground_route": profile,
		"ground_way": {"piece": "steps", "lo": view.id, "profile": profile}, WayShape.BACK: room_end[WayShape.BACK]}
	var well := Node3D.new()
	well.transform = WayShape.frame(direction, anchor)
	RoomGroundFrame.ground_node(view).add_child(well)
	var stairs := Node3D.new()
	well.add_child(stairs)
	WayBuilder.finish(view, WayBuilder.begin(view, well, stairs, direction, anchor))
	var land: Node3D = well.get_node(NodePath(String(RoomGroundFrame.LAND_FRAME))) as Node3D
	check(land.global_basis.is_equal_approx(Basis.IDENTITY), said + ": a way over the ground is laid on the land as planned: %s" % land.global_basis)
	var walked: PackedVector3Array = WayShape.route(anchor, direction)
	for i: int in range(profile.size()):
		check(WayShape.in_room(direction, anchor, walked[i]).is_equal_approx(profile[i]), said + ": the walked way over the ground keeps its points")
	well.free()

func measure_way(view: MapRoomView, direction: String, catalogue: MapCatalogue) -> Dictionary:
	var result: Dictionary = {"fits": true}
	var problems: PackedStringArray = []
	var anchor: Dictionary = view.anchors["exit:" + direction]
	var node: Node3D = view.get_node_or_null("Ground/" + ("Ascent" if direction == "up" else "Descent") + "/Pieces/Way")
	var descent: Node3D = view.get_node_or_null("Ground/Descent")
	if direction == "down" and descent != null and not descent.visible:
		descent.visible = true
	if anchor.has("ground_way"):
		var drawn: bool = bool(anchor.get("drawn_here", false))
		var built: bool = view.find_child("GroundWay", true, false) != null
		var ok: bool = built if drawn else true
		return {"fits": ok, "summary": ("a way over the ground, drawn here" if built else "a way over the ground, drawn here but not built") if drawn
			else "a way over the ground, drawn by %s" % anchor.get("to", "?"), "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	if not WayShape.drawn_room_end(anchor):
		if direction == "down" and WayShape.has_down_opening(anchor):
			if str(anchor.get("way", "")) == "water":
				var bare_water: bool = not RoomExits.stair_hole(view).has_area() and (node == null or boxes_under(view, node).is_empty())
				return {"fits": bare_water, "summary": "open water arrow, nothing cut" if bare_water else "open water arrow, something cut",
					"wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
			var opened: bool = RoomExits.stair_hole(view).has_area() and node != null
			return {"fits": opened, "summary": "down arrow opening, facing %s" % anchor.get("facing_to", "?") if opened
				else "down arrow missing its floor opening", "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
		var bare_arrow: bool = WayShape.arrow_only(anchor) and node == null and not RoomExits.stair_hole(view).has_area()
		return {"fits": bare_arrow, "summary": "the arrow alone, facing %s" % anchor.get("facing_to", "?") if bare_arrow
			else "the arrow alone, but something is built or cut", "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	if node == null:
		return {"fits": false, "summary": "no way built", "problems": ["no way built"], "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	if str(anchor.get("way", "")) == "water":
		var bare: bool = boxes_under(view, node).is_empty() and not RoomExits.stair_hole(view).has_area()
		return {"fits": bare, "summary": "open water, nothing built" if bare else "open water, but something is built or cut",
			"wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	var kind: String = str(anchor.get("way", ""))
	if not WayMouth.lays_piece(kind, anchor, RoomWaysBuilder.hewn(kind, str(anchor.get("way_material", "")))):
		var shell_drawn: bool = boxes_under(view, node).is_empty()
		return {"fits": shell_drawn, "summary": "the cave shell's passage, nothing built here" if shell_drawn
			else "the cave shell's passage, but something is built here", "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	var box: AABB = boxed(view, node)
	var rect: Rect2 = WayShape.stairwell_rect(direction, anchor)
	var foot: float = WayShape.foot_of(anchor)
	var far_foot: float = WayShape.top_of(anchor, direction)
	var ruin: bool = node.find_child("WayHead", true, false) != null
	var well: Rect2 = rect
	var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if ruin:
		rect = flat
	var drawn: Rect2 = rect
	if not ruin:
		if direction == "down":
			drawn = drawn.merge(RoomSpots.hole_rect(anchor).grow(WayShape.opening_margin() + WayMouth.reach()))
	var laid := node.find_child("StairModel", true, false) as MeshInstance3D
	var heap: String = str(laid.get_meta(WayModel.PIECE, "")) if laid != null and direction == "up" else ""
	var broad: bool = RoomWaysBuilder.climbs_rock(heap)
	if broad:
		problems.append_array(broad_climb_problems(view, catalogue, heap, direction, anchor, faces_of(view, node)))
	if not broad and not drawn.grow(0.15).encloses(flat):
		problems.append("outside its footprint %s by %s" % [rect, flat])
	if not broad and not ROOM_BOX.grow(WayMouth.reach() if direction == "down" and not ruin else 0.0).encloses(flat):
		problems.append("outside the room %s" % flat)
	var top: float = box.end.y
	if direction == "up" and not ruin and leaf_railed(catalogue, view, node, kind, anchor):
		var place: Transform3D = view.global_transform.affine_inverse() * node.global_transform
		place.origin.y = foot
		var size := WayShape.size_of(anchor)
		var reach := WayShape.reach_of(anchor, direction)
		var count := tread_count(kind, str(anchor.get("way_material", "")), size, reach)
		var treads := tread_tops(place.affine_inverse() * faces_of(view, node), kind, size, reach, count)
		problems.append_array(tread_problems(treads, reach, count))
		problems.append_array(rail_problems(box.end.y - far_foot))
		top = far_foot
	if not ruin and direction == "up" and ((not broad and absf(box.position.y - foot) > 0.1 and not str(anchor.get("way", "")) in WayRules.HANGING) or top < far_foot - 0.25 or top > far_foot + 0.05):
		problems.append("stands %.2f to %.2f, not from its foot %.2f to its far end's %.2f (%s)" % [box.position.y, box.end.y, foot, far_foot,
			anchor.get(WayHeights.REACH_BY, "")])
	if not ruin and direction == "down" and absf(box.position.y - far_foot) > 0.1:
		problems.append("goes down to %.2f, not its far end's foot %.2f from its foot %.2f (%s)" % [box.position.y, far_foot, foot,
			anchor.get(WayHeights.REACH_BY, "")])
	var nearest_wall: float = INF
	for side: int in range(view.wall_groups.size()):
		for wall: AABB in boxes_under(view, view.wall_groups[side]):
			var wall_flat := Rect2(wall.position.x, wall.position.z, wall.size.x, wall.size.z)
			var overlap: Rect2 = wall_flat.intersection(rect)
			if overlap.has_area() and minf(overlap.size.x, overlap.size.y) > 0.05 and wall.end.y > 0.1:
				problems.append("into a wall piece on the %s by %.2f (%s)" % [Grid.SIDES[side], minf(overlap.size.x, overlap.size.y), wall_flat])
			nearest_wall = minf(nearest_wall, rect_gap(rect, wall_flat))
		for frame: AABB in boxes_under(view, view.wall_shells[side].get_node_or_null("DoorFrame")):
			if Rect2(frame.position.x, frame.position.z, frame.size.x, frame.size.z).intersection(rect).has_area():
				problems.append("into the doorway on the %s" % Grid.SIDES[side])
	result["wall_gap"] = snappedf(nearest_wall, 0.01)
	var props: Node = view.get_node_or_null("Props")
	var nearest_prop: float = INF
	if props != null:
		for prop: Node in props.get_children():
			var item: String = str(prop.get_meta("item", ""))
			if not item.is_empty() and MapOverlay.is_span(PropNames.kind_of(OverlaySchema.item_name(item))):
				continue
			if prop is Node3D:
				var prop_flat: Rect2 = solid_flat(view, prop as Node3D)
				if stands_in(prop_flat, well):
					problems.append("into the prop %s" % prop.name)
				nearest_prop = minf(nearest_prop, rect_gap(well, prop_flat))
	result["prop_gap"] = snappedf(nearest_prop, 0.01) if nearest_prop != INF else -1.0
	var nearest_spot: float = INF
	var spots: Array[Vector2] = [Vector2.ZERO]
	for offset: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
		spots.append(offset)
	for spot: String in RoomSpots.SPOTS:
		if view.anchors.has("spot:" + spot):
			var at: Vector3 = WayShape.point(view.anchors["spot:" + spot])
			spots.append(Vector2(at.x, at.z))
	for other: String in ["up", "down"]:
		if other != direction and view.anchors.has("exit:" + other):
			var off: Vector3 = WayShape.in_room(other, view.anchors["exit:" + other], WayShape.mouth(view.anchors["exit:" + other]))
			var inward: Vector3 = -off
			inward.y = 0.0
			var stand: Vector3 = off + inward.normalized() * minf(3.5, inward.length())
			spots.append(Vector2(stand.x, stand.z))
			var other_anchor: Dictionary = view.anchors["exit:" + other]
			var one_well: bool = bool(anchor.get("well", false)) and bool(other_anchor.get("well", false)) \
				and (OverlayIO.same(anchor["at"], other_anchor["at"]) and is_zero_approx(wrapf(WayShape.exit_turn(direction, anchor)
					- WayShape.exit_turn(other, other_anchor), -PI, PI)) or "post" in [str(anchor.get("joined", "")), str(other_anchor.get("joined", ""))])
			if not one_well and rect.intersects(WayShape.stairwell_rect(other, other_anchor)):
				problems.append("into the way %s" % other)
	var stood_on: Array[Vector2] = []
	for spot: Vector2 in spots:
		var gap: float = rect_gap(rect, Rect2(spot - Vector2(0.45, 0.45), Vector2(0.9, 0.9)))
		nearest_spot = minf(nearest_spot, gap)
		if gap <= 0.0:
			stood_on.append(spot)
	if nearest_spot <= 0.0:
		problems.append("where people stand %s, in %s" % [stood_on, rect])
	result["spot_gap"] = snappedf(nearest_spot, 0.01)
	var faces: PackedVector3Array = faces_of(view, node)
	if ruin:
		pass
	elif direction == "down":
		var cut: Rect2 = RoomSpots.hole_rect(anchor)
		var middle: Vector2 = cut.get_center()
		if not WayShape.shell_cut(anchor):
			var open: int = 0
			for dir: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				if not hits(faces, Vector3(middle.x, foot - (foot - far_foot) * 0.6, middle.y), dir, 8.0):
					open += 1
			for u: float in [0.2, 0.5, 0.8]:
				for v: float in [0.2, 0.5, 0.8]:
					var at := Vector2(cut.position.x + cut.size.x * u, cut.position.y + cut.size.y * v)
					if not hits(faces, Vector3(at.x, foot - 0.05, at.y), Vector3.DOWN, foot - far_foot + 1.0):
						open += 1
			if open > 0:
				problems.append("%d looks into the void from the hole" % open)
		for piece: Node in view.find_children("*", "MeshInstance3D", true, false):
			if not str(piece.name) in ["TerrainSurface", "Terrace", "Deck"] or not (piece as MeshInstance3D).is_visible_in_tree():
				continue
			var into: Transform3D = view.global_transform.affine_inverse() * (piece as MeshInstance3D).global_transform
			var floor_faces := PackedVector3Array()
			for point: Vector3 in (piece as MeshInstance3D).mesh.get_faces():
				floor_faces.append(into * point)
			if hits(floor_faces, Vector3(middle.x, 1.0, middle.y), Vector3.DOWN, 1.5):
				problems.append("the floor's %s lies over the opening" % piece.name)
		result["hole"] = cut
	elif view.ceiling != null and view.ceiling.visible:
		var opening: Rect2 = RoomCeiling.opening_for(rect, anchor)
		if not opening.grow(0.05).encloses(flat):
			problems.append("goes up through the ceiling, not its opening %s" % opening)
	result["problems"] = problems
	result["fits"] = problems.is_empty()
	result["summary"] = "walls %.2f props %.2f spots %.2f top %.2f bottom %.2f%s" % [nearest_wall, nearest_prop if nearest_prop != INF else -1.0,
		nearest_spot, box.end.y, box.position.y, "" if problems.is_empty() else " " + ", ".join(problems)]
	return result

static func stands_in(prop: Rect2, well: Rect2) -> bool:
	var shared: Rect2 = prop.intersection(well)
	return shared.has_area() and minf(shared.size.x, shared.size.y) > 0.05

static func solid_flat(view: Node3D, prop: Node3D) -> Rect2:
	var into: Transform3D = view.global_transform.affine_inverse()
	var result := Rect2()
	var first: bool = true
	for mesh: MeshInstance3D in meshes_under(prop):
		var solid: AABB = into * TreeStand.solid_of(mesh, mesh.global_transform * mesh.get_aabb())
		var flat := Rect2(solid.position.x, solid.position.z, solid.size.x, solid.size.z)
		result = flat if first else result.merge(flat)
		first = false
	return result

func tree_checks() -> void:
	var view := Node3D.new()
	root.add_child(view)
	var tree := Node3D.new()
	view.add_child(tree)
	var crown := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(15.0, 13.0, 15.0)
	crown.mesh = shape
	tree.add_child(crown)
	var well := Rect2(6.5, -7.6, 1.2, 1.4)
	check(stands_in(solid_flat(view, tree), well), "A thing that is no tree is in the way with all of its width")
	tree.set_meta(TreeStand.TRUNK, 1.2)
	check(not stands_in(solid_flat(view, tree), well), "A way up under a tree's crown is not in the tree: %s" % solid_flat(view, tree))
	tree.position = Vector3(6.4, 0.0, -6.4)
	check(stands_in(solid_flat(view, tree), well), "and one in its trunk is: %s" % solid_flat(view, tree))
	view.free()

static func leaf_railed(catalogue: MapCatalogue, view: MapRoomView, node: Node3D, kind: String, anchor: Dictionary) -> bool:
	var size := WayShape.size_of(anchor)
	var ledge: bool = kind == "stairs" and str(anchor.get("way_material", "")) == "stone" \
		and not KitStair.ledge_kit(catalogue, view.id, "up", view.wall_kit, size).is_empty()
	return kind in ["stairs", "winding"] and node.has_node("StairParts") and KitStair.has_tracery(view.stair_kit(), size, true) \
		and not KitStair.broken_at(view.id, "up") and not ledge

static func tread_count(kind: String, material: String, size: Vector2, reach: float) -> int:
	if kind == "winding":
		return WayShape.winding_steps()
	return RoomWaysBuilder.FLIGHT_STEPS if material == "wood" else KitStair.steps(reach, KitStair.run_of(size, true))

static func tread_middle(kind: String, size: Vector2, t: float, across: float) -> Vector3:
	if kind == "winding":
		return Vector3(sin(t * TAU), 0.0, -cos(t * TAU)) * across
	return Vector3(across, 0.0, KitStair.start_of(size, true) + t * KitStair.run_of(size, true))

static func tread_tops(faces: PackedVector3Array, kind: String, size: Vector2, reach: float, count: int) -> PackedVector2Array:
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	var places: Array[float] = SPIRAL_ACROSS if kind == "winding" else TREAD_ACROSS
	var found := PackedVector2Array()
	for i: int in count:
		for across: float in places:
			var at := tread_middle(kind, size, (i + 0.5) / count, across)
			var hit := solid.intersect_segment(at + Vector3.UP * (reach + 3.0), at + Vector3.DOWN)
			var height: float = -INF if hit.is_empty() else (hit["position"] as Vector3).y
			found.append(Vector2(reach * (i + 1) / count, height))
	return found

static func tread_problems(treads: PackedVector2Array, reach: float, count: int) -> PackedStringArray:
	var found := PackedStringArray()
	var highest: float = -INF
	var off: int = 0
	for tread: Vector2 in treads:
		highest = maxf(highest, tread.y)
		if absf(tread.y - tread.x) > TREAD_OFF:
			off += 1
	if count < 1:
		found.append("it has no treads")
	if highest < reach - 0.25 or highest > reach + 0.05:
		found.append("its treads climb %.2f, not the %.2f to its far end" % [highest, reach])
	if off > 0:
		found.append("%d of %d places on its treads stand off their step" % [off, treads.size()])
	return found

static func rail_problems(over: float) -> PackedStringArray:
	return PackedStringArray() if over <= RAIL_MOST else PackedStringArray(["its rail stands %.2f over its far end" % over])

func flight_faces(reach: float, size: Vector2) -> PackedVector3Array:
	return GpuReadback.faces(KitStair.laid("rivendell_house", true, reach, size))

func spiral_faces(reach: float) -> PackedVector3Array:
	var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(mesher, "winding", "up", WayShape.size("winding"), "stone", "stone", false, {"way": "winding", WayShape.REACH: reach})
	var faces := GpuReadback.faces(KitStair.spiral_balustrade(true, reach))
	for mesh: ArrayMesh in [mesher.solid_mesh(), mesher.plain_mesh(), mesher.rough_mesh(), mesher.timber_mesh()]:
		if mesh != null:
			faces.append_array(GpuReadback.faces(mesh))
	return faces

func railed_checks() -> void:
	var size := Vector2(1.8, 4.15)
	for kind: String in ["stairs", "winding"]:
		var reach: float = 2.3 if kind == "stairs" else Grid.LEVEL_HEIGHT
		var built: Callable = flight_faces.bind(size) if kind == "stairs" else spiral_faces
		var faces: PackedVector3Array = built.call(reach)
		var highest: float = -INF
		for point: Vector3 in faces:
			highest = maxf(highest, point.y)
		check(highest > reach + 0.9, "The railed %s has a rail over its last tread: %.2f over %.2f" % [kind, highest, reach])
		var count := tread_count(kind, "stone", size, reach)
		var good := tread_problems(tread_tops(faces, kind, size, reach, count), reach, count)
		good.append_array(rail_problems(highest - reach))
		check(good.is_empty(), "The railed %s climbs to its far end: %s" % [kind, ", ".join(good)])
		for wrong: float in [-0.3, 0.1, 0.3]:
			var other: PackedVector3Array = built.call(reach + wrong)
			check(not tread_problems(tread_tops(other, kind, size, reach, count), reach, count).is_empty(),
				"A railed %s %.1f off its climb is told by its treads" % [kind, wrong])
		var step := floori(count * 0.5)
		var middle := tread_middle(kind, size, (step + 0.5) / count, 0.9 if kind == "winding" else 0.06)
		for raised: float in [0.02, 0.1, 0.25]:
			var block := BoxMesh.new()
			block.size = Vector3(0.2, 0.2, 0.2)
			var on := middle + Vector3(0.03, reach * (step + 1) / count + raised - 0.1, 0.0)
			var blocked := faces.duplicate()
			blocked.append_array(Transform3D(Basis.IDENTITY, on) * block.get_faces())
			var told := not tread_problems(tread_tops(blocked, kind, size, reach, count), reach, count).is_empty()
			check_eq(told, raised > TREAD_OFF, "One step %.2f too high on a railed %s" % [raised, kind])
	check(rail_problems(RAIL_MOST).is_empty() and not rail_problems(RAIL_MOST + 0.05).is_empty(), "A rail higher than a rail is told")

## climb_problems() on made blocks: each fault is told, and a heap in its place has none.
func climb_checks() -> void:
	var heap: PackedVector3Array = Transform3D(Basis.IDENTITY, Vector3(4.0, 2.2, -4.0)) * moulded(Vector3(6.0, 5.0, 4.0))
	var ground := Rect2(1.0, -6.0, 6.0, 4.0)
	var places: Array[Vector2] = [Vector2.ZERO, Vector2(0.0, -4.0)]
	var walled: Callable = func(x: float, _z: float) -> float: return 6.0 - x
	var open: Callable = func(_x: float, _z: float) -> float: return 3.0
	check_eq(climb_problems(heap, 0.0, ground, places, walled, 0.3), PackedStringArray(), "a heap in its place against the wall has no fault")
	var ahead := Vector3(-2.0, 0.0, 0.0)
	check(names_fault(climb_problems(shifted(heap, ahead), 0.0, ground, places, walled, 0.3), "footprint"), "a heap pushed out of its place into the room is told")
	var over := Vector3(-1.5, 0.0, 2.5)
	check(names_fault(climb_problems(shifted(heap, over), 0.0, Rect2(ground.position + Vector2(over.x, over.z), ground.size), places, walled, 0.3), "people stand"),
		"a heap laid over the standing place is told")
	var past := Vector3(3.0, 0.0, 0.0)
	var past_ground := Rect2(ground.position + Vector2(past.x, past.z), ground.size)
	check(names_fault(climb_problems(shifted(heap, past), 0.0, past_ground, places, open, 0.3), "outside the room"), "a heap standing in the open past its room is told")
	check(names_fault(climb_problems(shifted(heap, past), 0.0, past_ground, places, walled, 0.3), "outside the room"), "running into the rock there does not excuse it")
	check_eq(climb_problems(heap, 0.0, Rect2(ground.position, Vector2(4.0, ground.size.y)), places, walled, 0.3), PackedStringArray(),
		"inside its room a heap may run past its footprint into the rock")
	check(names_fault(climb_problems(heap, 0.0, ground, places, walled), "floor"), "a foot sunk deeper than its row says is told")
	check(names_fault(climb_problems(shifted(heap, Vector3.UP * 0.5), 0.0, ground, places, walled, 0.3), "floor"), "a heap lifted off the floor is told")
	check(names_fault(climb_problems(shifted(heap, Vector3.DOWN * 0.5), 0.0, ground, places, walled, 0.3), "floor"), "a heap sunk in the floor is told")
	var corner := Vector3(1.0, -0.3, 0.0)
	var tilted: PackedVector3Array = Transform3D(Basis.IDENTITY, corner) * (Transform3D(Basis(Vector3.BACK, 0.1), Vector3.ZERO) * shifted(heap, -corner))
	check(names_fault(climb_problems(tilted, 0.0, ground, places, open, 0.3), "floats"), "a heap with one side off the floor is told")

## The faces of a plain block of this size.
static func moulded(size: Vector3) -> PackedVector3Array:
	var block := BoxMesh.new()
	block.size = size
	return block.get_faces()

## The faces moved by `by`.
static func shifted(faces: PackedVector3Array, by: Vector3) -> PackedVector3Array:
	return Transform3D(Basis.IDENTITY, by) * faces

## Whether any problem holds `word`.
static func names_fault(problems: PackedStringArray, word: String) -> bool:
	for problem: String in problems:
		if problem.contains(word):
			return true
	return false

## climb_problems() of a climbed piece as it is seated in `view`: its room's standing places, the mouths of its other ways and the
## open sides, and how deep the piece's row says its foot is sunk.
static func broad_climb_problems(view: MapRoomView, catalogue: MapCatalogue, piece: String, direction: String, anchor: Dictionary,
		faces: PackedVector3Array) -> PackedStringArray:
	var chosen: Vector2 = RoomWaysBuilder.climb_choice(view, catalogue, piece, direction, anchor)
	if chosen.x <= 0.0:
		return PackedStringArray(["lies over where people stand, another way or an open side, or has no rock behind it"])
	var way: Dictionary = TypedRead.dict(NatureKit.entry_of(piece), "way")
	var high: float = WayShape.reach_of(anchor, direction) / NatureKit.height_of(piece)
	var seat: Transform3D = WayShape.frame(direction, anchor) * RoomWaysBuilder.climb_place(piece, direction, anchor, chosen.x, high, int(chosen.y))
	var laid: Rect2 = WayShape.rect(TypedRead.arr(way, "ground"))
	var near: Vector3 = seat * Vector3(laid.position.x, 0.0, laid.position.y)
	var far: Vector3 = seat * Vector3(laid.end.x, 0.0, laid.end.y)
	var at: Vector3 = WayShape.point(anchor)
	var mouth: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor))
	var before := Vector2(mouth.x - at.x, mouth.z - at.z)
	var places: Array[Vector2] = [Vector2(mouth.x, mouth.z)]
	for spot: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
		if (spot - Vector2(at.x, at.z)).dot(before) > 0.0:
			places.append(spot)
	for key: String in view.anchors:
		if key.begins_with("spot:"):
			var stand: Vector3 = WayShape.point(view.anchors[key])
			places.append(Vector2(stand.x, stand.z))
		elif key.begins_with("exit:") and key != "exit:" + direction and TypedRead.dict(view.anchors, key).has("way"):
			var other: Dictionary = view.anchors[key]
			var out: Vector3 = WayShape.in_room(key.trim_prefix("exit:"), other, WayShape.mouth(other))
			places.append(Vector2(out.x, out.z))
	for side: int in Grid.SIDES.size():
		if KnownExits.drawn(catalogue, view.id, Grid.SIDES[side]):
			var gate: Vector3 = FaceInput.NORMALS[side] * Grid.SIZE * 0.5
			places.append(Vector2(gate.x, gate.z))
	var field: CaveRoomField = CaveRoomField.of(view)
	var sunk: float = TypedRead.num(way, "sunk", 0.0) * high
	return climb_problems(faces, WayShape.foot_of(anchor), Rect2(Vector2(near.x, near.z), Vector2.ZERO).expand(Vector2(far.x, far.z)), places, field.depth_at,
		sunk)

## What is wrong with a climbed piece's faces. No point may lie outside the room's own box; inside it a point outside the piece's
## ground may only run into the rock. Its lowest point lies `sunk` under the floor, and it hangs over no place people stand.
static func climb_problems(faces: PackedVector3Array, foot: float, ground: Rect2, places: Array[Vector2], depth: Callable,
		sunk: float = 0.0) -> PackedStringArray:
	var problems: PackedStringArray = []
	var own: Rect2 = ground.grow(CLIMB_EDGE)
	var box: Rect2 = ROOM_BOX.grow(0.001)
	var astray: int = 0
	var past: int = 0
	var lowest: float = INF
	var rooted: Array[Vector2] = []
	var low: Array[Vector2] = []
	for point: Vector3 in faces:
		var at := Vector2(point.x, point.z)
		lowest = minf(lowest, point.y)
		if point.y <= foot:
			rooted.append(at)
		if point.y < foot + ROCK_LOW:
			low.append(at)
		past += 0 if box.has_point(at) else 1
		if point.y > foot + 0.1 and not own.has_point(at) and float(depth.call(at.x, at.y)) >= RoomWaysBuilder.CLIMB_BACK_GAP:
			astray += 1
	if astray > 0:
		problems.append("%d points outside its footprint %s in the open" % [astray, own])
	if past > 0:
		problems.append("%d points outside the room" % past)
	if absf(lowest - (foot - sunk)) > ROOT_SLACK:
		problems.append("its root at %.2f is not %.2f under the floor %.2f" % [lowest, sunk, foot])
	elif not span_of(rooted).grow(CLIMB_FOOTING).encloses(span_of(low)):
		problems.append("floats beside what stands on the ground: %s, rooted %s" % [span_of(low), span_of(rooted)])
	for place: Vector2 in places:
		if float(depth.call(place.x, place.y)) >= STAND_HALF and rock_over(faces, foot + CLIMB_KNEE, Rect2(place, Vector2.ZERO).grow(STAND_HALF)):
			problems.append("over %s, where people stand" % place)
	return problems

## The rectangle holding every point.
static func span_of(points: Array[Vector2]) -> Rect2:
	var span := Rect2(points[0], Vector2.ZERO) if not points.is_empty() else Rect2()
	for point: Vector2 in points:
		span = span.expand(point)
	return span

## Whether any face at or above `height` lies over `square`.
static func rock_over(faces: PackedVector3Array, height: float, square: Rect2) -> bool:
	for i: int in range(0, faces.size(), 3):
		if maxf(faces[i].y, maxf(faces[i + 1].y, faces[i + 2].y)) <= height:
			continue
		var flat := Rect2(Vector2(faces[i].x, faces[i].z), Vector2.ZERO).expand(Vector2(faces[i + 1].x, faces[i + 1].z)) \
			.expand(Vector2(faces[i + 2].x, faces[i + 2].z))
		if flat.intersects(square):
			return true
	return false

static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dz: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dz).length()

static func boxed(view: MapRoomView, node: Node3D) -> AABB:
	var result := AABB()
	var first: bool = true
	for piece: AABB in boxes_under(view, node):
		result = piece if first else result.merge(piece)
		first = false
	return result

static func boxes_under(view: MapRoomView, node: Node) -> Array[AABB]:
	var result: Array[AABB] = []
	for mesh: MeshInstance3D in meshes_under(node):
		result.append(view.global_transform.affine_inverse() * (mesh.global_transform * mesh.get_aabb()))
	return result

static func meshes_under(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node == null:
		return result
	var found: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		found.append(node)
	for child: Node in found:
		var mesh: MeshInstance3D = child
		if mesh.is_visible_in_tree() and mesh.mesh != null:
			result.append(mesh)
	return result

static func faces_of(view: MapRoomView, node: Node3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child
		var into: Transform3D = view.global_transform.affine_inverse() * mesh.global_transform
		for point: Vector3 in mesh.mesh.get_faces():
			result.append(into * point)
	return result

static func hits(faces: PackedVector3Array, from: Vector3, direction: Vector3, reach: float) -> bool:
	for i: int in range(0, faces.size(), 3):
		var at: Variant = Geometry3D.ray_intersects_triangle(from, direction, faces[i], faces[i + 1], faces[i + 2])
		if at != null and from.distance_to(at) <= reach:
			return true
	return false


static func names_tree(visuals: MapOverlay, id: String) -> bool:
	return TypedRead.arr(TypedRead.dict(TypedRead.dict(visuals.data, "rooms"), id), "baked_props").any(func(item: Dictionary) -> bool: return TreeWords.is_one(item))


func map_checks(map_path: String) -> void:
	var opts := BakedMapLoad.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	var loader := Thread.new()
	loader.start(func() -> BakedMapLoad.Loaded: return BakedMapLoad.open_map(map_path, opts))
	var laid: BakedMapLoad.Loaded = loader.wait_to_finish()
	check(laid.error.is_empty(), "the baked map is opened as the game opens it %s" % laid.error)
	if not laid.error.is_empty():
		return
	var world: MapCatalogue = laid.catalogue
	var visuals: MapOverlay = laid.overlay
	var counts: Dictionary = {}
	var origins: Dictionary = {}
	var samples: Dictionary = {}
	var in_trees: Array[Array] = []
	var total: int = 0
	var disagree: int = 0
	var ids: Array = world.room_table.ids()
	ids.sort()
	for id: String in ids:
		for direction: String in ["up", "down"]:
			if not MapPresentation.visible_exit(world.room_table.exit_of(id, direction)):
				continue
			total += 1
			var way: Dictionary = RoomWays.way_of(world, visuals, id, direction)
			var kind: String = way["kind"]
			counts[kind] = int(counts.get(kind, 0)) + 1
			origins[str(way["origin"])] = int(origins.get(str(way["origin"]), 0)) + 1
			var key: String = kind + " " + direction
			if not samples.has(key):
				samples[key] = []
			if direction == "up" and kind in WayRules.HANGING and names_tree(visuals, id):
				in_trees.append([key, id])
			elif ((samples[key] as Array).size() < SAMPLED and int(id) % 5 == 0) or KEPT.get(id, "") == direction:
				if id not in (samples[key] as Array):
					samples[key].append(id)
			var other: String = RoomWays.far_end(world, id, direction)
			var back: String = MapPresentation.opposite(direction)
			if not other.is_empty() and MapPresentation.visible_exit(world.room_table.exit_of(other, back)) \
					and id in world.room_table.outgoing(other, back):
				if RoomWays.way_of(world, visuals, other, back)["kind"] != kind:
					disagree += 1
	check(not in_trees.is_empty(), "Some rope or rope ladder on the map goes up in a room that names a tree")
	for hung: Array in in_trees:
		samples[hung[0]].append(hung[1])
	print("Hanging ways up in rooms that name a tree: %s" % [in_trees])
	print("Ways up and down on the map: %d; by kind %s; by origin %s; ends disagreeing %d" % [total, counts, origins, disagree])
	for kind: String in WayShape.kinds():
		if RoomWays.OWN_KIND.has(kind):
			continue
		check(int(counts.get(kind, 0)) > 0, "Some way on the map is a %s" % kind)
	check(disagree * 100 < total, "The two ends of a way agree nearly always: %d of %d do not" % [disagree, total])
	var measured: int = 0
	var sampled: int = 0
	var worst: Dictionary = {"wall_gap": INF, "prop_gap": INF, "spot_gap": INF}
	var keys: Array = samples.keys()
	keys.sort()
	for key: String in keys:
		for id: String in samples[key]:
			var direction: String = key.get_slice(" ", 1)
			var window := MapWindow.new()
			window.radius = 1
			root.add_child(window)
			window.configure(world, visuals, id)
			window.build_all_pending()
			window.update_boundaries()
			if world.room_table.exits(id).has("up") or world.room_table.exits(id).has("down"):
				window.roofing.set_ceilings(true)
			var view: MapRoomView = window.views[id]
			sampled += 1
			check(view.anchors.has("exit:" + direction), "Room %s (%s) %s has its way's anchor" % [id, world.room_table.name_of(id), key])
			if view.anchors.has("exit:" + direction):
				var found: Dictionary = measure_way(view, direction, world)
				measured += 1
				check(bool(found["fits"]), "Room %s (%s) %s %s: %s" % [id, world.room_table.name_of(id), key, view.terrain, found["summary"]])
				for gap: String in ["wall_gap", "prop_gap", "spot_gap"]:
					if float(found[gap]) >= 0.0:
						worst[gap] = minf(float(worst[gap]), float(found[gap]))
			window.queue_free()
			await process_frame
	check(measured == sampled and measured > 0, "Every sampled way was measured: %d of %d" % [measured, sampled])
	print("Measured %d real ways; the nearest any came to a wall %.2f, a prop %.2f, a person's spot %.2f" % [
		measured, worst["wall_gap"], worst["prop_gap"], worst["spot_gap"]])
	var shared: String = ""
	var flights: int = 0
	var facing: int = 0
	for id: String in ids:
		var exits: Dictionary = world.room_table.exits(id)
		if not (MapPresentation.visible_exit(exits.get("up", {})) and MapPresentation.visible_exit(exits.get("down", {}))):
			continue
		var two: Dictionary = RoomLayout.resolve(world, visuals, id, ["up", "down"])
		if not (str(two["exit:up"]["way"]) == "stairs" and str(two["exit:down"]["way"]) == "stairs"):
			continue
		flights += 1
		if str(two["exit:up"]["placed_by"]) == "facing" and str(two["exit:down"]["placed_by"]) == "facing":
			facing += 1
		if shared.is_empty() and bool(two["exit:up"].get("well", false)) \
				and str(two["exit:up"].get("joined", two["exit:down"].get("joined", ""))) != "post":
			shared = id
	print("Real rooms with two flights: %d, facing both partners %d; the first sharing one well: %s" % [flights, facing,
		shared if not shared.is_empty() else "none"])
	check(flights > 0 and (not shared.is_empty() or facing > 0), "Some real room's two flights share one well or face their partners (%d rooms, %d facing)" % [
		flights, facing])
	for id: String in ["37199", shared]:
		if id.is_empty() or not world.room_table.has(id):
			continue
		var window := MapWindow.new()
		window.radius = 1
		root.add_child(window)
		window.configure(world, visuals, id)
		window.build_all_pending()
		window.update_boundaries()
		window.roofing.set_ceilings(true)
		var view: MapRoomView = window.views[id]
		for direction: String in ["up", "down"]:
			var found: Dictionary = measure_way(view, direction, world)
			var anchor: Dictionary = view.anchors["exit:" + direction]
			print("Room %s %s: %s %s at %s%s: %s" % [id, direction, anchor["way"], anchor["placed_by"], anchor["at"],
				" (%s)" % anchor["joined"] if anchor.has("joined") else "", found["summary"]])
			check(bool(found["fits"]), "Room %s (%s), both ways, %s: %s" % [id, world.room_table.name_of(id), direction, found["summary"]])
		window.queue_free()
		await process_frame


func figure_checks(map_path: String) -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var wanted: Dictionary = {"ladder": "", "stairs": ""}
	var ids: Array = app.catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		var entry: Dictionary = app.catalogue.room_table.exit_of(id, "up")
		if not MapPresentation.visible_exit(entry):
			continue
		var above: String = RoomWays.far_end(app.catalogue, id, "up")
		if above.is_empty() or app.walker.step_way(id, above) != "up":
			continue
		if WayShape.arrow_only(RoomLayout.placed_ways(app.catalogue, app.overlay, above, ["down"]).get("down", {})):
			continue
		var kind: String = RoomWays.way_of(app.catalogue, app.overlay, id, "up")["kind"]
		if wanted.has(kind) and str(wanted[kind]).is_empty():
			wanted[kind] = id
	for kind: String in wanted:
		var below: String = wanted[kind]
		check(not below.is_empty(), "The map has a %s up to walk" % kind)
		if below.is_empty():
			continue
		var above: String = RoomWays.far_end(app.catalogue, below, "up")
		app.navigator.confirm_room(below, true)
		for i: int in range(5):
			await process_frame
		var actor: EntityView = app.actor
		app.navigator.confirm_room(above)
		var floor_y: float = app.window.center(above).y
		var start: Vector3 = actor.position
		var mouth: Vector3 = app.walker.stair_point(above, "down")
		check(actor.target_position.distance_to(app.walker.player_spot(above, "down")) < 0.01, "%s: the figure makes for its spot off the way" % kind)
		var playing: String = str(actor.animator.current_animation) if actor.animator != null else ""
		await process_frame
		var size: float = app.window.drawn_scale(above)
		if kind == "ladder":
			check(start.y < floor_y - 1.0 * size, "%s: the climber comes up from under the floor: %.2f under" % [kind, floor_y - start.y])
			check(playing.to_lower().contains("climb"), "%s: climbing out plays the climbing clip, not %s" % [kind, playing])
		else:
			check(start.y < floor_y - 0.5 * size, "%s: the walker comes up the flight: %.2f under" % [kind, floor_y - start.y])
			check(not playing.to_lower().contains("climb"), "%s: stairs are walked, not climbed: %s" % [kind, playing])
		for frame: int in range(240):
			if actor.motion == null or not actor.motion.is_running():
				break
			await process_frame
		check(actor.position.distance_to(app.walker.player_spot(above, "down")) < 0.05, "%s: and it ends on its spot" % kind)
		check(absf(actor.position.y - floor_y) < 0.05, "%s: on the floor" % kind)
		check(Vector2(mouth.x - start.x, mouth.z - start.z).length() < 6.0, "%s: out of this room's own way" % kind)
		var after: String = str(actor.animator.current_animation) if actor.animator != null else ""
		print("Figure out of a %s: rooms %s up to %s, first seen %.2f under the floor playing %s, then %s" % [
			kind, below, above, floor_y - start.y, playing, after])
		check(not after.to_lower().contains("climb"), "%s: and stands, not climbs, once off: %s" % [kind, after])
	app.queue_free()
	await process_frame
