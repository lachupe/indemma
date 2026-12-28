extends RefCounted

const SeedMaps = preload("res://tests/seed_maps.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

const HOME: String = "user://cache/small-world"
const AREA: String = "Smallton"
const UNNUMBERED: String = "9"
const INSTANCE: String = "20"
const HALL: String = "6"
const UPPER_ROOM: String = "70"
const CHEST_LINE: String = "A wooden chest stands in the corner."


static func rooms_text() -> String:
	return SeedMaps.join([
		_room("1", "A Lane of Elms", Vector3i(0, 0, 0), "CITY",
			{"north": _secret("3"), "east": "5", "west": _door(HALL), "up": "69"}, [["light", "LIT"]]),
		_room("3", "A Lane under the Wall", Vector3i(0, 1, 0), "CITY", {"south": _secret("1"), "north": UNNUMBERED}),
		_room("5", "A Lane of Lanterns", Vector3i(1, 0, 0), "CITY", {"west": "1", "east": "7", "south": "8"}),
		_room(HALL, "The Weighing Hall", Vector3i(-1, 0, 0), "INDOORS", {"east": _door("1"), "up": UPPER_ROOM}, [["mobflag", "SHOP"], ["contents", CHEST_LINE]]),
		_room("7", "A Lane's End", Vector3i(2, 0, 0), "CITY", {"west": "5", "east": "10", "south": "11"}),
		_room("8", "A Small Garden", Vector3i(1, -1, 0), "FIELD", {"north": "5", "east": "11", "up": "12"}),
		_room(UNNUMBERED, "A Hay Meadow", Vector3i(0, 2, 0), "FIELD", {"south": "3"}),
		_room("10", "A Lane into the Fields", Vector3i(3, 0, 0), "CITY", {"west": "7", "east": INSTANCE}),
		_room("11", "A Kitchen Garden", Vector3i(2, -1, 0), "FIELD", {"north": "7", "west": "8"}),
		_room("12", "A Lookout", Vector3i(1, -2, 0), "CITY", {"down": "8"}),
		_room(INSTANCE, "A Tent", Vector3i(80, 80, 0), "INDOORS", {"west": "10"}),
		_room("69", "A Gallery", Vector3i(-1, 1, 0), "CITY", {"down": "1"}),
		_room(UPPER_ROOM, "The Weigher's Room", Vector3i(-2, 0, 0), "INDOORS", {"down": HALL}),
	])


static func layer() -> Dictionary:
	return SpaceFixture.file({"tent:test": {"rooms": [INSTANCE], "front": "10 east", "origin": "hand", "display": "instance"}},
		{RoomKey.SERVER_PREFIX + _server(HALL): {"props": [], "hand": [{"prop": "chest", "origin": "words",
			"evidence": "contents: " + RoomWords.normalize(CHEST_LINE), "at": [3.0, 3.0]}]}})


static func load_into(test: SceneTree, app: Node, held: Dictionary = {}) -> bool:
	if held.is_empty():
		held = await made()
	if held.has("error"):
		return _failed(test, held["error"])
	await BakedFixture.within(held["bake"], func() -> void:
		app.startup_watch.begin_load(held["map"], "")
		while app.loading:
			await app.get_tree().process_frame)
	if app.catalogue == null or app.catalogue.source_path != held["map"]:
		return _failed(test, app.contexts.ui.notice())
	return true


static func _failed(test: SceneTree, why: String) -> bool:
	test.check(false, "the small world loads: " + why)
	test.end_test(1)
	return false


static func made(text: String = rooms_text(), hand_layer: Dictionary = layer()) -> Dictionary:
	var hand: String = OverlayIO.layout(hand_layer)
	var folder: String = HOME.path_join("|".join([BakedFixture.code_key(), BakedFixture.ways_key(), text, hand]).sha256_text())
	var whole: Dictionary = {"map": folder.path_join("map"), "bake": folder.path_join("bake"),
		"hand": folder.path_join("hand.json")}
	var finished: Callable = func(at: String) -> bool:
		return FileAccess.file_exists(at.path_join("hand.json")) and BakedFixture.whole_world(at.path_join("bake"))
	if finished.call(folder):
		return whole
	var making: String = folder + "-%d" % OS.get_process_id()
	var map_path: String = SeedMaps.write(making.path_join("map"), text)
	var hand_path: String = making.path_join("hand.json")
	AtomicFile.write_text(hand_path, hand)
	var bake: String = making.path_join("bake")
	var rules: bool = WayRules.rules_on()
	var why: String = await BakedFixture.within(bake, func() -> String: return BakedFixture.bake(map_path, hand_path, bake, [hand_path]))
	WayRules.use_rules(rules)
	if not why.is_empty():
		BakedFixture._remove_tree(making)
		return {"error": why}
	var unsettled: String = BakedFixture.settle(making, folder, finished)
	return whole if unsettled.is_empty() else {"error": unsettled}


static func _room(id: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary = {}, fields: Array = []) -> String:
	return SeedMaps.room(id, _server(id), name, cell, terrain, exits, [["area", AREA],
		["description", "You stand in %s." % name.to_lower()]] + fields)


static func _server(id: String) -> String:
	return "" if id == UNNUMBERED else str(4200000000 + int(id))


static func _door(to: String) -> Dictionary:
	return {"to": to, "flags": ["DOOR"], "door_name": "oakdoor"}


static func _secret(to: String) -> Dictionary:
	return {"to": to, "flags": ["DOOR"], "door_flags": ["HIDDEN"]}
