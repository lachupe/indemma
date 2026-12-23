# tier: fast
extends "res://tests/joined_walls_smoke.gd"

const PAIR: Array[String] = ["1", "2"]
const INNER: String = "1:east|2:west"
const OUTER: String = "1:north|"
const SAID: String = "%s: %s"

class EdgeSides extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [EDGE]
		edge_index = {EDGE: 0}
		closed = PackedByteArray([1])
		_walls = PackedInt32Array([-1])
		room_a = PackedStringArray(["5"])
		room_b = PackedStringArray(["7"])
		_lit.resize(1)
		entrances = {EDGE: [0.0, 4.0, "doorway", GATE, {}]}
		for room: String in BESIDE:
			add_room_tile(room, HOME_TILE)

class PairSides extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [INNER, OUTER]
		edge_index = {INNER: 0, OUTER: 1}
		closed = PackedByteArray([1, 1])
		_walls = PackedInt32Array([-1, -1])
		room_a = PackedStringArray(["1", "1"])
		room_b = PackedStringArray(["2", ""])
		_lit.resize(2)
		entrances = {INNER: [0.0, 4.0, "doorway", GATE, {}]}
		for room: String in PAIR:
			add_room_tile(room, HOME_TILE)

const BESIDE: Array[String] = ["5", "7"]
const EDGE: String = "5:east|7:west"
const LOW: float = 5.0

var app: Node3D
var beside := SideDraw.new()
var beside_sides := EdgeSides.new()
var sides := PairSides.new()
var walls := SideDraw.new()

func lane_and_houses() -> MapCatalogue:
	var map := MapCatalogue.new()
	var spots: Dictionary[String, Array] = {"1": [0, 0, 0], "2": [1, 0, 0], "3": [0, -1, 0], "4": [1, -1, 0], "5": [3, 0, 0], "6": [3, -1, 0], "7": [4, 0, 0], "8": [4, -1, 0], "9": [2, -1, 0]}
	var ways: Dictionary[String, Dictionary] = {"1": {"south": "3", "east": "2"}, "2": {"south": "4", "west": "1"}, "3": {"north": "1", "east": "4"}, "4": {"north": "2", "west": "3", "east": "9"},
		"5": {"south": "6", "east": "7"}, "6": {"north": "5", "west": "9", "east": "8"}, "7": {"south": "8", "west": "5"}, "8": {"north": "7", "west": "6"}, "9": {"west": "4", "east": "6"}}
	for id: String in spots:
		var housed := PAIR.has(id) or BESIDE.has(id)
		var exits: Dictionary = {}
		for direction: String in ways[id]:
			var hidden := housed and direction in ["east", "west"]
			exits[direction] = {"flags": ["EXIT", "DOOR"] if hidden else ["EXIT"], "door_flags": ["HIDDEN"] if hidden else [], "door_name": "panel" if hidden else "",
				"outgoing": [ways[id][direction]], "fields": {}}
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "House" if housed else "Street", "attributes": {}, "map_position_enu": spots[id],
			"fields": {"terrain": ["INDOORS" if housed else "CITY"], "description": ["Plain walls and a floor."], "sundeath": ["NO_SUNDEATH" if housed else "SUNDEATH"]}, "exits": exits})
	return map

func join_pair(map: MapCatalogue) -> void:
	own_plans()
	for room: String in PAIR:
		roofed(map, room)
		(roofs()[room] as Dictionary).merge({"block": room, "joined": {"block": "one ridge"}})
		houses()[room] = {"family": "elven", "rooms": PAIR, "joined": PAIR, "runs_on": [["1", "north", "east"]]}

func slab(key: String, east: float, wide: float) -> Dictionary:
	return {"key": key, "part": "roof_plane", "shape": "box", "role": "cutaway", "layer": "roof", "material": "slate", "origin": [east, LOW, 0.0], "size": [wide, 0.2, 16.0], "yaw": 0.0, "pitch": 0.0}

func part_houses(map: MapCatalogue) -> void:
	var keys := TypedRead.dict(map.layout.buildings, "keys")
	var clusters := TypedRead.dict(map.layout.buildings, "clusters")
	var whole := TypedRead.dict(clusters, TypedRead.text(keys, "5"))
	for room: String in BESIDE:
		clusters[room] = BuildingIndex.footprint_part(whole, [TypedRead.arr(whole, "rooms").find(room)])
		keys[room] = room

func roof_beside(map: MapCatalogue) -> void:
	roofed(map, "5")
	(roofs()["5"] as Dictionary).merge({"family": "elven", "block": "5", "wall_top": 4.15, "placements": [slab("roof/west-0", 0.0, 16.0)], "tells": {"east": ["7"]},
		"untold": [{"sides": ["east"], "beside": {}, "gone": [], "placements": [slab("eave/east-0", 8.6, 1.2)]}]})
	part_houses(map)
	var cluster := TypedRead.dict(TypedRead.dict(map.layout.buildings, "clusters"), "5")
	check_eq(TypedRead.arr(cluster, "rooms"), ["5"], "the house beside an unknown one is a building of its own")
	cluster["culture"] = MapRoof.ELVEN_CULTURE

func stand_beside(map: MapCatalogue) -> void:
	var line := SideKitDraw.wall_line(beside_sides, EDGE, {"5": true}, map.layout, HOME_TILE)
	var normal := RectIndex.side_normal(Grid.SIDES.find("east"))
	var groups := groups_of(side_as_baked(line.w * 2.0, true).filter(func(piece: Array) -> bool: return piece[0] != POST), Vector3(line.x, line.y, line.z), Vector3.UP.cross(normal))
	for group: String in groups:
		var row: Array = groups[group]
		var outside := str(row[0]).ends_with(":lining")
		var plain := str(row[0]).replace(WHOLE, PLAIN_BAY)
		groups[group] = ClosedBays.laid(row, plain, SideKitDraw.poses_of(row[4]).map(func(pose: Transform3D) -> Transform3D:
			return Transform3D(Basis(-pose.basis.x, pose.basis.y, -pose.basis.z), pose.origin) if outside else pose))
	var tile := Node3D.new()
	SideKitDraw.new().build(beside_sides, tile, {"groups": {EDGE: groups}, "lines": {}, "locals": {}, "tile": HOME_TILE}, map)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	beside.add_child(tile)
	beside.built[HOME_TILE] = tile
	beside.masks[HOME_TILE] = PackedByteArray()

func eave_drawn(window: MapWindow, said: String) -> bool:
	window.settle_now()
	var roof: MapRoof = window.roofing.roofs.get(window.buildings.key_of("5"))
	check(roof != null and roof.covering == MapRoof.ELVEN_CULTURE and roof.labels.has("HouseKitCrown"), SAID % [said, "the house beside the unknown one has its elven roof"])
	return roof != null and roof.extent.end.x > Grid.SIZE * 0.5 + 0.5

func looks_open(map: MapCatalogue, open: bool, changed: bool, said: String) -> void:
	await settle(4)
	check_eq(eave_drawn(app.window, said), open, SAID % [said, "the eave over the side to the unknown room"])
	beside.follow_discovery()
	check_eq(beside.built.has(HOME_TILE), not changed, SAID % [said, "whether that wall is built again"])
	if not beside.built.has(HOME_TILE):
		stand_beside(map)
	var bays := beside.built[HOME_TILE].find_children("*", "MultiMeshInstance3D", true, false).map(func(piece: Node) -> String: return str(piece.name))
	check_eq(bays.any(func(named: String) -> bool: return named.contains(JoinedWalls.DETAIL)), open, SAID % [said, "front bays in that wall: %s" % [bays]])

func beside_an_unknown_house(map: MapCatalogue, overlay: MapOverlay) -> void:
	beside.catalogue = map
	beside.pieces = beside_sides
	come_to(map, "5")
	await settle(4)
	beside.follow_discovery()
	stand_beside(map)
	await looks_open(map, true, false, "a house beside an unknown one")
	new_window_beside(map, overlay, true, "a new window beside it")
	switch_to("cartographer")
	await looks_open(map, false, true, "the same with Discovery off")
	switch_to("explorer")
	await looks_open(map, true, true, "and on again")
	app.discovery.learn_discovery_secret("5", "east", "searched")
	await looks_open(map, false, true, "the hidden door between them found")
	new_window_beside(map, overlay, false, "a new window after the find")
	(app.knowledge.data["exits"] as Dictionary).clear()
	switch_to("explorer")
	await looks_open(map, true, true, "a profile that never found it")
	come_to(map, "7")
	await looks_open(map, false, true, "the house beyond visited")
	new_window_beside(map, overlay, false, "a new window after the visit")
	beside.free()

func new_window_beside(map: MapCatalogue, overlay: MapOverlay, open: bool, said: String) -> void:
	var window := MapWindow.new()
	root.add_child(window)
	window.set_process(false)
	window.configure(map, overlay, "5")
	check_eq(eave_drawn(window, said), open, SAID % [said, "the eave"])
	root.remove_child(window)
	window.free()

func pier_name() -> String:
	return ClosedBays.KIT + WallKits.kit_file(TypedRead.text(TypedRead.dict(WallKits.row("elven_house"), "files"), "corner"))

func wall_groups(map: MapCatalogue) -> Dictionary:
	var line := SideKitDraw.wall_line(sides, INNER, {"1": true}, map.layout, HOME_TILE)
	var inner := side_as_baked(line.w * 2.0, true).filter(func(piece: Array) -> bool: return piece[0] != POST)
	var pier := Transform3D(Basis.IDENTITY, HouseKitRoofs.seams_of(map.layout, "1")[0])
	return {INNER: groups_of(inner, Vector3(line.x, line.y, line.z), Vector3.UP.cross(RectIndex.side_normal(Grid.SIDES.find("east")))),
		OUTER: {"pier": ClosedBays.laid([pier_name(), [], 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], pier_name(), [pier])}}

func stand_walls(map: MapCatalogue) -> void:
	var tile := Node3D.new()
	SideKitDraw.new().build(sides, tile, {"groups": wall_groups(map), "lines": {}, "locals": {}, "tile": HOME_TILE}, map)
	tile.set_meta(&"side_posed", {"edges": PackedInt32Array()})
	walls.add_child(tile)
	walls.built[HOME_TILE] = tile
	walls.masks[HOME_TILE] = PackedByteArray()

func wall_holds(part: String) -> bool:
	return walls.built[HOME_TILE].find_children("*", "MultiMeshInstance3D", true, false).any(func(piece: Node) -> bool: return str(piece.name).contains(part))

func roofs_follow(window: MapWindow, said: String) -> void:
	window.settle_now()
	for room: String in PAIR:
		var key := window.buildings.key_of(room)
		if key.is_empty():
			check(not window.catalogue.drawn(room), SAID % [said, "room %s is drawn and has a building" % room])
			continue
		var roof: MapRoof = window.roofing.roofs.get(key)
		check(roof != null, SAID % [said, "the roof over %s stands" % room])
		if roof != null:
			check_eq(roof.get_meta(WindowRoofs.SEEN_AS, []), HouseKitRoofs.seen_as(window.catalogue, TypedRead.arr(window.buildings.building(key), "rooms")), SAID % [said, "the roof over %s is of what the player knows now" % room])

func shows(map: MapCatalogue, whole: bool, changed: bool, said: String) -> void:
	await settle(4)
	roofs_follow(app.window, said)
	walls.follow_discovery()
	check_eq(walls.built.has(HOME_TILE), not changed, SAID % [said, "whether its walls are built again"])
	if not walls.built.has(HOME_TILE):
		stand_walls(map)
	check_eq(HouseKitRoofs.plan_in(map, "1").get("block"), "one ridge" if whole else "1", SAID % [said, "the roof"])
	check_eq(wall_holds(JoinedWalls.DETAIL), not whole, SAID % [said, "windows in the wall between the rooms"])
	check_eq(wall_holds("corner"), not whole, SAID % [said, "the pier where the outer wall runs on"])

func new_window(map: MapCatalogue, overlay: MapOverlay, said: String) -> void:
	var window := MapWindow.new()
	root.add_child(window)
	window.set_process(false)
	window.configure(map, overlay, "1")
	roofs_follow(window, said)
	root.remove_child(window)
	window.free()

func come_to(map: MapCatalogue, room: String) -> void:
	app.knowledge.record_visit(map, room, "live")
	if DiscoveryPolicy.of(map).visit(room):
		app.discovery.queue_discovery_refresh([room] as Array[String])

func switch_to(mode: String) -> void:
	app.profile["mode"] = mode
	app.discovery.refresh_discovery(true)

func run() -> void:
	var map := lane_and_houses()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	var link := OfflineLink.new()
	app.link = link
	root.add_child(app)
	await settle(4)
	app.profile = {"name": "Seeker", "slug": "known-house-test-%d" % OS.get_process_id(), "mode": "explorer"}
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	JsonFile.forget()
	StartupWatch.prepared(StartupWatch.load_result(map, overlay, "", ""), ZoneBook.load_from())
	check(JsonFile._kept.has("fixed:" + HouseKitRoofs.PATH), "what the loader's thread prepares holds the elven roofs, so the main thread never reads them")
	join_pair(map)
	roof_beside(map)
	beside_sides.kit_meshes = facts()
	sides.kit_meshes = facts()
	sides.kit_meshes[pier_name()] = {"path": WallKits.kit_path(TypedRead.text(TypedRead.dict(WallKits.row("elven_house"), "files"), "corner")), "width": 1.2, "height": 4.15, "depth": 1.0}
	app.startup_watch.finish_load(StartupWatch.load_result(map, overlay, "synthetic.xml", ""))
	await settle(4)
	app.vitals.character = "Seeker"
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	link.position_changed.emit({"serverId": 101})
	link.package_received.emit("Room.Info", {"id": 101, "exits": {"s": {"id": 103}}})
	await settle(4)
	var policy := DiscoveryPolicy.of(map)
	check(policy.enabled and map.drawn("1") and not map.drawn("2"), "the character stands in the first room, the second is unknown")
	walls.catalogue = map
	walls.pieces = sides
	walls.follow_discovery()
	stand_walls(map)
	await shows(map, false, false, "one room known")
	new_window(map, overlay, "one room known, a new window")
	come_to(map, "2")
	await shows(map, false, false, "both rooms known, the door between them not")
	switch_to("cartographer")
	await shows(map, true, true, "Discovery switched off")
	new_window(map, overlay, "Discovery off, a new window")
	switch_to("explorer")
	await shows(map, false, true, "switched on again")
	policy.learn("1", "east")
	app.discovery.refresh_discovery()
	await shows(map, true, true, "a find the refresh is told no room of")
	switch_to("explorer")
	await shows(map, false, true, "read again from a profile that never found it")
	app.discovery.learn_discovery_secret("1", "east", "searched")
	await shows(map, true, true, "the door found")
	new_window(map, overlay, "the door found, a new window")
	switch_to("cartographer")
	await shows(map, true, false, "found, and Discovery switched off")
	switch_to("explorer")
	await shows(map, true, false, "found, and switched on again")
	await beside_an_unknown_house(map, overlay)
	walls.free()
	app.queue_free()
	await settle(4)
	JsonFile.forget()
	print("known_house_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
