# tier: fast
extends "res://tests/joined_walls_smoke.gd"

const PAIR: Array[String] = ["1", "2"]
const INNER: String = "1:east|2:west"
const OUTER: String = "1:north|"
const SAID: String = "%s: %s"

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

var app: Node3D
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

func part_houses(map: MapCatalogue) -> void:
	var keys := TypedRead.dict(map.layout.buildings, "keys")
	var clusters := TypedRead.dict(map.layout.buildings, "clusters")
	var whole := TypedRead.dict(clusters, TypedRead.text(keys, "5"))
	for room: String in BESIDE:
		clusters[room] = BuildingIndex.footprint_part(whole, [TypedRead.arr(whole, "rooms").find(room)])
		keys[room] = room

func an_unknown_house_stands(map: MapCatalogue) -> void:
	come_to(map, "5")
	await settle(4)
	var window: MapWindow = app.window
	window.settle_now()
	check(not map.drawn("7") and map.side_concealed(WayRecords.side_row(map, "7", "west")), "nobody has been in the house beyond, the door between them is hidden")
	check(window.roofing.roofs.has(window.buildings.key_of("7")), "its roof stands")
	var before: int = window.roofing.roofs[window.buildings.key_of("5")].get_instance_id()
	come_to(map, "7")
	await settle(4)
	window.settle_now()
	check_eq(window.roofing.roofs[window.buildings.key_of("5")].get_instance_id(), before, "the visit changes nothing on the known house beside it")

func pier_name() -> String:
	return ClosedBays.KIT + WallKits.kit_file(TypedRead.text(TypedRead.dict(WallKits.row("rivendell_house"), "files"), "corner"))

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
	check_eq(walls.outdated_tiles.has(HOME_TILE), changed, SAID % [said, "whether its walls are built again"])
	if walls.outdated_tiles.has(HOME_TILE):
		walls.release(HOME_TILE)
		stand_walls(map)
	check_eq(HouseKitRoofs.known_plan(map, "1").get("block"), "one ridge" if whole else "1", SAID % [said, "the roof"])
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
	check(map.derived_get(HouseReach.PLACES, map.layout.version) is Dictionary, "and from where each house is seen")
	join_pair(map)
	part_houses(map)
	sides.kit_meshes = facts()
	sides.kit_meshes[pier_name()] = {"path": WallKits.kit_path(TypedRead.text(TypedRead.dict(WallKits.row("rivendell_house"), "files"), "corner")), "width": 1.2, "height": 4.15, "depth": 1.0}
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
	await an_unknown_house_stands(map)
	walls.free()
	app.queue_free()
	await settle(4)
	JsonFile.forget()
	print("known_house_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
