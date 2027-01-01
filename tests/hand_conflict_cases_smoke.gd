# tier: fast
extends "res://tests/test_support.gd"

const GeoTool = preload("res://tools/geo_tool.gd")
const CASES: String = "res://tests/hand_conflict_cases.json"

var failed: bool = false
var scratch: Array[String] = []

func run() -> void:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASES))
	var rooms: Dictionary = made_up_rooms(file["rooms"])
	var cases: Dictionary = file["cases"]
	check(cases.size() > 10, "the cases tests/test_hand_conflicts.py answers too are read: %d" % cases.size())
	for title: String in cases:
		the_game_finds(title, cases[title], rooms)
	geo_refuses_an_end_with_a_conflict(rooms)
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Hand conflict cases smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func made_up_rooms(given: Dictionary) -> Dictionary:
	var rooms: Dictionary = {}
	for id: String in given:
		var room: Dictionary = (given[id] as Dictionary).duplicate(true)
		var cell: Array = room["cell"]
		room["cell"] = Vector3i(int(str(cell[0])), int(str(cell[1])), int(str(cell[2])))
		rooms[id] = room
	return rooms

func laid(rooms: Dictionary, given: Dictionary) -> Dictionary:
	var map: MapCatalogue = made_up_catalogue(rooms)
	BakedFixture.bake_input(map)
	var edited: String = "user://hand-conflicts-%d-%d.json" % [OS.get_process_id(), scratch.size()]
	scratch.append(edited)
	AtomicFile.write_text(edited, JSON.stringify({"schema": 4, "world": "mume", "rooms": given.get("rooms", {}), "spaces": given.get("spaces", {})}))
	var overlay := MapOverlay.new()
	var files: Array[String] = [edited]
	check(OverlayMerge.load_files(overlay, files, map), overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), null, OverlayPositions.room_positions(overlay))
	var said: Dictionary = given.get("rooms", {})
	for key: String in said:
		var room: String = map.room_of_key(key)
		if (said[key] as Dictionary).has("elevation") and map.layout.space_of(room) != MapLayout.WORLD:
			map.layout.land.elevation[room] = float(str(said[key]["elevation"]))
	return {"map": map, "overlay": overlay, "edited": edited, "ops": GeometryOps.new(map, overlay, map.layout, Callable())}

func the_game_finds(title: String, given: Dictionary, rooms: Dictionary) -> void:
	var ops: GeometryOps = laid(rooms, given)["ops"]
	var clashes: Array[String] = []
	for clash: Dictionary in OpsClashes.find(ops):
		var pair: Array[String] = []
		pair.assign(clash["rooms"] as Array)
		pair.sort()
		clashes.append(" ".join(PackedStringArray(pair)))
	clashes.sort()
	var lost: Array[String] = []
	for item: Dictionary in OpsWhere.lost(ops):
		lost.append(str(item["room"]))
	lost.sort()
	check(clashes == strings(given["clashes"]), "%s: the clashes %s are those of the case %s" % [title, clashes, given["clashes"]])
	check(lost == strings(given["lost"]), "%s: the lost places %s are those of the case %s" % [title, lost, given["lost"]])

func strings(given: Array) -> Array[String]:
	var found: Array[String] = []
	found.assign(given)
	return found

func geo_refuses_an_end_with_a_conflict(rooms: Dictionary) -> void:
	var world: Dictionary = laid(rooms, {
		"rooms": {"mume:1031": {"position": {"at": [2, 1, 0], "was": [1, -1, 0], "origin": "hand", "evidence": "the spec west"}}},
		"spaces": {"space:tunnel": {"rooms": ["mume:1010", "mume:1011", "mume:1012"], "front": "mume:1002 north", "display": "instance", "origin": "hand"}},
	})
	check(OpsClashes.find(world["ops"]).is_empty(), "a room of the world stands clear of the tunnel's own frame")
	var edited: String = world["edited"]
	var before: String = FileAccess.get_file_as_string(edited)
	var tool := GeoTool.new()
	tool.journal.dir = "user://hand-conflicts-journal-%d" % OS.get_process_id()
	tool.use_world(world["map"], world["overlay"], edited)
	var dissolved: Dictionary = tool.plan_script("space space:tunnel\nsreject\n")
	check(bool(dissolved["ok"]) and ((dissolved["after"] as Dictionary).get("conflicts", []) as Array).is_empty(),
		"a dissolved tunnel the rules find again keeps a frame of its own, clear of the world's rooms: %s" % [dissolved["after"]])
	var back_to_the_world: String = "space space:tunnel\nsreject\nspace space:room-10\nsreject\n"
	var planned: Dictionary = tool.plan_script(back_to_the_world)
	var conflicts: Array = (planned["after"] as Dictionary).get("conflicts", [])
	check(bool(planned["ok"]) and conflicts.size() == 1, "a plan that puts the tunnel back on the world's cells says what it ends in: %s" % [planned])
	var refused: Dictionary = tool.apply_script(back_to_the_world)
	var why: String = str(refused.get("error", ""))
	check(not bool(refused["ok"]) and not bool(refused["written"]) and "(11)" in why and "(31)" in why and "the spec west" in why,
		"an apply that ends with a room on another is refused, both rooms and who placed them named: %s" % why)
	check(FileAccess.get_file_as_string(edited) == before and tool.journal.entries_for(ProjectSettings.globalize_path(edited)).is_empty(),
		"and nothing is written")
	var clean: Dictionary = tool.apply_script("select mume:1030\nmincy -3\n")
	check(bool(clean["ok"]) and bool(clean["written"]), "a script that ends with none is written: %s" % [clean])
	for entry: Dictionary in [clean]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(str(entry.get("journal", ""))))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tool.journal.dir))
